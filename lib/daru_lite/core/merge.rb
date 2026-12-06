module DaruLite
  module Core
    # Joins two DataFrames on the values of the +on+ vectors.
    #
    # Each side's rows are grouped by key in a Hash (key => row positions), the distinct keys of each
    # side are sorted once, and the two sorted key lists are merged. That yields a list of
    # (left position, right position) pairs, and each output column is then built with one
    # +values_at+. Rows come out in key order, nil keys first; rows that share a key keep their
    # order in their DataFrame, and matching rows come out left-major.
    #
    # Keys match when they are equal with ==, except that a key holding nil never matches, and NaN
    # only matches the very same NaN object.
    class MergeFrame # rubocop:disable Metrics/ClassLength
      LEFT_RIGHT_COMBINATIONS = {
        #       left   right
        inner: [false, false],
        left: [true, false],
        right: [false, true],
        outer: [true, true]
      }.freeze

      # Stands for nil when the keys of both sides are compared: it sorts before any value and
      # equals nothing, not even another nil.
      class NilSorter
        include Comparable

        def nil?
          true
        end

        def ==(_other)
          false
        end

        def <=>(other)
          other.nil? ? 0 : -1
        end
      end

      def initialize(left_df, right_df, opts = {})
        init_opts(opts)
        validate_on!(left_df, right_df)

        @left_columns = left_df.to_h.transform_values(&:to_a)
        @left_size = left_df.nrows
        @right_columns = right_df.to_h.transform_values(&:to_a)
        @right_size = right_df.nrows

        @left_keys, @right_keys = merge_keys(left_df, right_df, on)
        @column_sources = column_sources(left_df, right_df)
      end

      def join
        left_groups = group_rows(@left_columns, @left_size)
        right_groups = group_rows(@right_columns, @right_size)
        pairs = pair_rows(left_groups, right_groups)

        build_frame(*pairs).restore_categories!(@column_sources)
      end

      private

      attr_reader :on, :indicator, :keep_left, :left_keys, :keep_right, :right_keys

      def init_opts(opts)
        @on = opts[:on]
        @keep_left, @keep_right = extract_left_right(opts[:how])
        @indicator = opts[:indicator]
      end

      # The vectors each column of the result takes its values from, so that a category vector stays one
      def column_sources(left_df, right_df)
        left_keys.to_h { |from, to| [to, [left_df[from]]] }
                 .merge(on.to_h { |col| [col, [left_df[col], right_df[col]]] })
                 .merge(right_keys.to_h { |from, to| [to, [right_df[from]]] })
      end

      def dataframe_vector_names
        left_keys.values + on + right_keys.values + Array(indicator)
      end

      def extract_left_right(how)
        LEFT_RIGHT_COMBINATIONS[how] or
          raise ArgumentError, "Unrecognized join option: #{how}"
      end

      def merge_keys(df1, df2, on)
        duplicates =
          (df1.vectors.to_a + df2.vectors.to_a - on)
          .group_by(&:itself)
          .select { |_, g| g.count == 2 }.map(&:first)

        [
          guard_keys(df1.vectors.to_a - on, duplicates, 1),
          guard_keys(df2.vectors.to_a - on, duplicates, 2)
        ]
      end

      def guard_keys(keys, duplicates, num)
        keys.to_h { |v| [v, guard_duplicate(v, duplicates, num)] }
      end

      def guard_duplicate(val, duplicates, num)
        duplicates.include?(val) ? :"#{val}_#{num}" : val
      end

      def single_key?
        on.size == 1
      end

      # Key => positions of the rows with that key, in row order. A key is the value of the +on+
      # vector, or the Array of the values of the +on+ vectors when there are several.
      def group_rows(columns, size)
        groups = {}

        if single_key?
          columns[on.first].each_with_index { |value, position| (groups[hash_key(value)] ||= []) << position }
        else
          key_columns = columns.values_at(*on)
          size.times do |position|
            (groups[key_columns.map { |column| hash_key(column[position]) }] ||= []) << position
          end
        end

        groups
      end

      # Keys match with ==, but Hash lookups use eql?: give numbers that are == the same Hash key,
      # so that 1 matches 1.0.
      def hash_key(value)
        return value if value.is_a?(Integer) || !value.is_a?(Numeric) || !value.real?

        float = value.to_f
        float.finite? && value.to_i == value ? value.to_i : float
      end

      # Merges the sorted keys of both sides into [left positions, right positions, indicators],
      # one entry per output row. A missing side gets a position past its last row, which
      # values_at reads as nil.
      def pair_rows(left_groups, right_groups)
        lkeys = sort_keys(left_groups.keys)
        rkeys = sort_keys(right_groups.keys)
        @left_positions = []
        @right_positions = []
        @indicators = indicator ? [] : nil
        li = ri = 0

        while li < lkeys.size || ri < rkeys.size
          side = next_side(lkeys, li, rkeys, ri)
          add_rows(side, left_groups[lkeys[li]], right_groups[rkeys[ri]])
          li += 1 unless side == :right
          ri += 1 unless side == :left
        end

        [@left_positions, @right_positions, @indicators]
      end

      # Which side the next key comes from: :both when the two next keys match
      def next_side(lkeys, li, rkeys, ri)
        return :left if ri == rkeys.size
        return :right if li == lkeys.size
        return :both if matching?(lkeys[li], rkeys[ri])

        lt?(lkeys[li], rkeys[ri]) ? :left : :right
      end

      def add_rows(side, lrows, rrows)
        case side
        when :both then add_matches(lrows, rrows)
        when :left then add_left_only(lrows) if keep_left
        else add_right_only(rrows) if keep_right
        end
      end

      def add_matches(lrows, rrows)
        lrows.each do |lrow|
          @left_positions.concat(Array.new(rrows.size, lrow))
          @right_positions.concat(rrows)
        end
        @indicators&.concat(Array.new(lrows.size * rrows.size, :both))
      end

      def add_left_only(rows)
        @left_positions.concat(rows)
        @right_positions.concat(Array.new(rows.size, @right_size))
        @indicators&.concat(Array.new(rows.size, :left_only))
      end

      def add_right_only(rows)
        @left_positions.concat(Array.new(rows.size, @left_size))
        @right_positions.concat(rows)
        @indicators&.concat(Array.new(rows.size, :right_only))
      end

      # Nil sorts first. The sort compares distinct keys, not rows.
      def sort_keys(keys)
        if single_key?
          nils, values = keys.partition(&:nil?)
          nils + sort_values(values)
        elsif keys.any? { |key| key.include?(nil) }
          keys.sort { |a, b| safe_compare(a, b) }
        else
          sort_values(keys)
        end
      end

      def sort_values(values)
        values.sort
      rescue ArgumentError
        # Raises the same error as comparing these keys always has
        values.sort { |a, b| safe_compare(as_tuple(a), as_tuple(b)) }
      end

      def as_tuple(key)
        single_key? ? [key] : key
      end

      def matching?(lkey, rkey)
        tuple = as_tuple(lkey)
        return false if tuple.include?(nil)

        # Array#eql? compares identity first, as Hash lookups do: the same NaN object matches itself
        tuple.eql?(as_tuple(rkey))
      end

      def lt?(lkey, rkey)
        (sanitize(lkey) <=> sanitize(rkey)) == -1
      end

      def sanitize(key)
        as_tuple(key).map { |v| v.nil? ? NilSorter.new : v }
      end

      def build_frame(left_positions, right_positions, indicators)
        names = dataframe_vector_names
        return DaruLite::DataFrame.new([], order: names) if left_positions.empty?

        data = {}
        left_keys.each { |from, to| data[to] = @left_columns[from].values_at(*left_positions) }
        on_positions = key_positions(left_positions, right_positions)
        on.each { |col| data[col] = (@left_columns[col] + @right_columns[col]).values_at(*on_positions) }
        right_keys.each { |from, to| data[to] = @right_columns[from].values_at(*right_positions) }
        data[indicator] = indicators if indicator

        DaruLite::DataFrame.new(data, order: names)
      end

      # Positions in the left key column followed by the right one: a row takes its key from the
      # left side, or from the right side when it has no left row.
      def key_positions(left_positions, right_positions)
        left_positions.each_with_index.map do |lpos, i|
          lpos < @left_size ? lpos : @left_size + right_positions[i]
        end
      end

      def validate_on!(left_df, right_df)
        @on.each do |on|
          (left_df.has_vector?(on) && right_df.has_vector?(on)) or
            raise ArgumentError, "Both dataframes expected to have #{on.inspect} field"
        end
      end

      def safe_compare(left_array, right_array)
        left_array.zip(right_array).map do |l, r|
          next 0 if l.nil? && r.nil?
          next 1 if r.nil?
          next -1 if l.nil?

          l <=> r
        end.reject(&:zero?).first || 0
      end
    end

    module Merge
      class << self
        def join(df1, df2, opts = {})
          MergeFrame.new(df1, df2, opts).join
        end
      end
    end
  end
end
