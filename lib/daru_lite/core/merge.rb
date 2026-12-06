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
    # Keys match when they are eql? once their numbers are normalised, so that numbers that are ==
    # match across classes (1, 1.0, Rational(1) and Complex(1, 0)), inside Array keys too. A
    # Rational or BigDecimal matches a Float only when the Float is exactly that number. A key
    # holding nil never matches, and NaN only matches the very same NaN object.
    class MergeFrame
      LEFT_RIGHT_COMBINATIONS = {
        #       left   right
        inner: [false, false],
        left: [true, false],
        right: [false, true],
        outer: [true, true]
      }.freeze

      # Stands for nil when the keys of both sides are compared: it sorts before any value
      class NilSorter
        def nil?
          true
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
        pair_rows(group_rows(@left_columns, @left_size), group_rows(@right_columns, @right_size))
        build_frame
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

      # Hash lookups use eql?: give numbers that are == the same Hash key, so that 1 matches 1.0
      def hash_key(value)
        return value if value.is_a?(Integer)
        return numeric_key(value) if value.is_a?(Numeric)
        return value.map { |v| hash_key(v) } if value.is_a?(Array)

        value
      end

      # An integral number becomes an Integer, any other one a Float when that is exactly the same
      # number: a Float key that only approximates a Rational or BigDecimal would match its neighbours
      def numeric_key(value)
        return value.imaginary.zero? ? hash_key(value.real) : value unless value.real?

        float = value.to_f
        return float unless float.finite?
        return value.to_i if value.to_i == value
        return float if value.is_a?(Float) || float.to_r == value.to_r

        value
      end

      # Merges the sorted keys of both sides into @left_positions and @right_positions, one entry
      # per output row. A missing side gets a position past its last row, which values_at reads
      # as nil.
      def pair_rows(left_groups, right_groups)
        lkeys = sort_keys(left_groups.keys)
        rkeys = sort_keys(right_groups.keys)
        @left_positions = []
        @right_positions = []
        li = ri = 0

        while li < lkeys.size || ri < rkeys.size
          side = next_side(lkeys, li, rkeys, ri)
          add_rows(side, left_groups[lkeys[li]], right_groups[rkeys[ri]])
          li += 1 unless side == :right
          ri += 1 unless side == :left
        end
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
        when :left then append(lrows, Array.new(lrows.size, @right_size)) if keep_left
        else append(Array.new(rrows.size, @left_size), rrows) if keep_right
        end
      end

      # Left-major: each left row with every right row
      def add_matches(lrows, rrows)
        return append(lrows, Array.new(lrows.size, rrows.first)) if rrows.size == 1

        lrows.each { |lrow| append(Array.new(rrows.size, lrow), rrows) }
      end

      def append(left_positions, right_positions)
        @left_positions.concat(left_positions)
        @right_positions.concat(right_positions)
      end

      # Nil sorts first. The sort compares distinct keys, not rows. Nil keys are set apart so that
      # one nil does not send every key to the slow comparator.
      def sort_keys(keys)
        return sort_values(keys) unless single_key?

        nils, values = keys.partition(&:nil?)
        nils + sort_values(values)
      end

      # Native sort, or the nil-aware comparator when the native one cannot compare the keys
      # (nils in a key tuple); that raises the same error as comparing these keys always has.
      def sort_values(values)
        values.sort
      rescue ArgumentError
        values.sort { |a, b| safe_compare(as_tuple(a), as_tuple(b)) }
      end

      def as_tuple(key)
        single_key? ? [key] : key
      end

      # Identity first, as Hash lookups do: the same NaN object matches itself
      def matching?(lkey, rkey)
        return !lkey.nil? && (lkey.equal?(rkey) || lkey.eql?(rkey)) if single_key?

        !lkey.include?(nil) && lkey.eql?(rkey)
      end

      def lt?(lkey, rkey)
        return lkey.nil? ? !rkey.nil? : !rkey.nil? && (lkey <=> rkey) == -1 if single_key?

        (sanitize(lkey) <=> sanitize(rkey)) == -1
      end

      def sanitize(tuple)
        tuple.map { |v| v.nil? ? NilSorter.new : v }
      end

      def build_frame
        data = {}
        left_keys.each { |from, to| data[to] = @left_columns[from].values_at(*@left_positions) }
        on.each { |col| data[col] = key_values(col) }
        right_keys.each { |from, to| data[to] = @right_columns[from].values_at(*@right_positions) }
        data[indicator] = indicators if indicator

        DaruLite::DataFrame.new(data, order: dataframe_vector_names).restore_categories!(@column_sources)
      end

      # A row takes its key from its left row, or from its right row when it has no left row
      def key_values(col)
        return @left_columns[col].values_at(*@left_positions) unless keep_right

        positions = Array.new(@left_positions.size) do |i|
          lpos = @left_positions[i]
          lpos < @left_size ? lpos : @left_size + @right_positions[i]
        end
        (@left_columns[col] + @right_columns[col]).values_at(*positions)
      end

      def indicators
        Array.new(@left_positions.size) do |i|
          if @left_positions[i] == @left_size then :right_only
          elsif @right_positions[i] == @right_size then :left_only
          else :both
          end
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
