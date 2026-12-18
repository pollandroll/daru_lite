module DaruLite
  class Index # rubocop:disable Metrics/ClassLength
    include Enumerable

    # The label-to-position lookup of an Index. The Hash behind it is built on the first lookup, not with the
    # index, and copies of the index share this object, so they build it at most once between them. An index
    # whose labels are its positions (0...size) answers lookups without ever building it.
    # @api private
    class LabelPositions
      # @param keys [Array] the frozen, distinct labels
      # @param labels [Array, nil] the labels as given, when they repeat: the position of a repeated label is
      #   then its last one among them, which does not follow from +keys+, so the Hash is built at once
      # @param sequential [true, nil] true when +keys+ are known to be 0...size, nil to find out on first use
      def initialize(keys, labels: nil, sequential: nil)
        @keys = keys
        @repeated = !labels.nil?
        @to_h = labels.each_with_index.to_h.freeze if labels
        @sequential = labels ? false : sequential
      end

      # The position of +label+, or nil when it is not a label. Like a Hash lookup, 1.0 does not find label 1.
      def [](label)
        return to_h[label] unless sequential?

        label if label.is_a?(Integer) && label >= 0 && label < @keys.size
      end

      # A frozen Hash from label to position, built on the first call
      def to_h
        @to_h ||= @keys.each_with_index.to_h.freeze
      end

      def built?
        !@to_h.nil?
      end

      def repeated_labels?
        @repeated
      end

      private

      def sequential?
        return @sequential unless @sequential.nil?

        # The ends rule most indexes out at once; eql? keeps 1.0 from passing for 1
        size = @keys.size
        @sequential = @keys.first.equal?(0) && @keys.last.equal?(size - 1) && @keys.eql?((0...size).to_a)
      end
    end

    # It so happens that over riding the .new method in a super class also
    # tampers with the default .new method for class that inherit from the
    # super class (Index in this case). Thus we first alias the original
    # new method (from Object) to __new__ when the Index class is evaluated,
    # and then we use an inherited hook such that the old new method (from
    # Object) is once again the default .new for the subclass.
    # Refer http://blog.sidu.in/2007/12/rubys-new-as-factory.html
    class << self
      alias __new__ new

      def inherited(subclass)
        class << subclass
          alias_method :new, :__new__
        end
      end
    end

    # We over-ride the .new method so that any sort of Index can be generated
    # from DaruLite::Index based on the types of arguments supplied.
    def self.new(*args, &)
      # FIXME: I'm not sure this clever trick really deserves our attention.
      # Most of common ruby libraries just avoid it in favor of usual
      # factor method, like `Index.create`. When `Index.new(...).class != Index`
      # it just leads to confusion and surprises. - zverok, 2016-05-18
      source = args.first

      MultiIndex.try_from_tuples(source) ||
        allocate.tap { |i| i.send(:initialize, *args, &) }
    end

    # An index of this class holding +labels+, so that code rebuilding an index needs no check on its kind.
    # Like .new, it gives a MultiIndex when DaruLite::Index is given tuples.
    # @api private
    def self.from_labels(labels)
      new(labels)
    end

    # An index of +labels+, which may repeat: a CategoricalIndex then, as an Index keeps each label once
    # @api private
    def self.of_labels(labels)
      labels.uniq.size == labels.size ? coerce(labels) : CategoricalIndex.new(labels)
    end

    def self.coerce(maybe_index)
      maybe_index.is_a?(Index) ? maybe_index : DaruLite::Index.new(maybe_index)
    end

    def each(&block)
      return to_enum(:each) unless block

      @keys.each(&block)
      self
    end

    attr_reader :size
    attr_accessor :name

    # A frozen Hash from each label to its position. It is built on the first call and shared with copies of
    # the index; lookups through the index itself do not need it when the labels are 0...size.
    # @return [Hash, nil] nil for a subclass that keeps its labels another way
    def relation_hash
      @label_positions&.to_h
    end

    # @example
    #
    #   idx = DaruLite::Index.new [:one, 'one', 1, 2, :two]
    #   => #<DaruLite::Index(5): {one, one, 1, 2, two}>
    #
    #   # set the name
    #
    #   idx.name = "index_name"
    #   => "index_name"
    #
    #   idx
    #   => #<DaruLite::Index(5): index_name {one, one, 1, 2, two}>
    #
    #   # set the name during initialization
    #
    #   idx = DaruLite::Index.new [:one, 'one', 1, 2, :two], name: "index_name"
    #   => #<DaruLite::Index(5): index_name {one, one, 1, 2, two}>
    def initialize(index, opts = {})
      labels = guess_index index
      if index.is_a?(Integer)
        assign_keys(labels, opts[:name], sequential: true)
      else
        keys = distinct_labels(labels)
        assign_keys(keys, opts[:name], labels: (labels if keys.size < labels.size))
      end
    end

    def ==(other)
      return true if equal?(other)
      return false if self.class != other.class || other.size != @size
      return false unless @keys == other.keys
      # Positions follow from the labels, unless labels were repeated
      return true unless @label_positions.repeated_labels? || other.label_positions.repeated_labels?

      relation_hash.values == other.relation_hash.values
    end

    def [](key, *rest)
      if key.is_a?(Range)
        by_range key
      elsif !rest.empty?
        by_multi_key key, *rest
      else
        by_single_key key
      end
    end

    # Returns true if all arguments are either a valid category or position
    # @param indexes [Array<object>] categories or positions
    # @return [true, false]
    # @example
    #   idx.valid? :a, 2
    #   # => true
    #   idx.valid? 3
    #   # => false
    def valid?(*indexes)
      # The hash lookup misses a label that is == but not eql?, like 10 for 10.0: the scan catches it, and only
      # runs for a key that is neither a label nor a position.
      indexes.all? { |i| include?(i) || (i.is_a?(Numeric) && i.real? && i < size) || to_a.include?(i) }
    end

    # Returns positions given indexes or positions
    # @note If the arugent is both a valid index and a valid position,
    #   it will treated as valid index
    # @param indexes [Array<object>] indexes or positions
    # @example
    #   x = DaruLite::Index.new [:a, :b, :c]
    #   x.pos :a, 1
    #   # => [0, 1]
    def pos(*indexes)
      # A range gives an Array, even of a single position
      return preprocess_range(indexes.first).map { |index| @label_positions[index] } if indexes.first.is_a? Range

      if indexes.size == 1
        numeric_pos indexes.first
      else
        indexes.map { |index| numeric_pos index }
      end
    end

    def subset(*indexes)
      if indexes.first.is_a? Range
        start = indexes.first.begin
        en = indexes.first.end

        subset_slice start, en
      elsif include? indexes.first
        # Assume 'indexes' contain indexes not positions
        DaruLite::Index.new indexes
      else
        # Assume 'indexes' contain positions not indexes
        DaruLite::Index.new(indexes.map { |k| key k })
      end
    end

    # Takes positional values and returns subset of the self
    #   capturing the indexes at mentioned positions
    # @param positions [Array<Integer>] positional values
    # @return [object] index object
    # @example
    #   idx = DaruLite::Index.new [:a, :b, :c]
    #   idx.at 0, 1
    #   # => #<DaruLite::Index(2): {a, b}>
    def at(*positions)
      positions = normalize_positions(*positions)
      positions.is_a?(Integer) ? key(positions) : reorder(positions)
    end

    # Turns the arguments of a positional lookup (#at) into positions of this index and checks them
    # @param positions [Array<Integer>] one Integer, one Range, or several Integers. A negative one counts from the end
    # @return [Integer, Array<Integer>] the position when given one Integer, otherwise the Array of positions,
    #   each in 0...size. A range is cut at both ends of the index, so one outside it gives no positions
    # @raise [IndexError] when a position is not in -size...size
    # @raise [ArgumentError] when a position is not an Integer, or a range bound neither an Integer nor nil
    # @example
    #   idx = DaruLite::Index.new [:a, :b, :c]
    #   idx.normalize_positions 1..9
    #   # => [1, 2]
    #   idx.normalize_positions 0, -1
    #   # => [0, 2]
    def normalize_positions(*positions)
      return positions.map { |position| normalize_position(position) } unless positions.size == 1

      position = positions.first
      position.is_a?(Range) ? positions_in_range(position) : normalize_position(position)
    end

    # Like #normalize_positions, for setters that take their positions as one argument
    # @param positions [Array<Integer>, Range, Integer]
    # @return [Array<Integer>] the positions, each in 0...size
    # @example
    #   idx = DaruLite::Index.new [:a, :b, :c]
    #   idx.normalize_position_list 0..-2
    #   # => [0, 1]
    def normalize_position_list(positions)
      positions = [positions] if positions.is_a?(Range)
      Array(normalize_positions(*positions))
    end

    def inspect(threshold = 20)
      name_part = @name ? "#{@name} " : ''
      if size <= threshold
        "#<#{self.class}(#{size}): #{name_part}{#{to_a.join(', ')}}>"
      else
        "#<#{self.class}(#{size}): #{name_part}{#{to_a.first(threshold).join(', ')} ... #{to_a.last}}>"
      end
    end

    # Positions from label +start+ to label +en+, both included; a nil bound leaves that side open.
    # On a sorted index, a bound that is not a label falls where it would sort; on an unsorted one it gives nil.
    def slice(*args)
      Array(label_range_positions(args[0], args[1]))
    rescue IndexError
      nil
    end

    # Without +en+, slices from +start+ to the end of the index
    def subset_slice(start, en = nil)
      Index.new preprocess_range(start..en)
    end

    # Produce new index from the set union of two indexes.
    def |(other)
      Index.new(to_a | other.to_a)
    end

    # Produce a new index from the set intersection of two indexes
    def &(other)
      Index.new(to_a & other.to_a)
    end

    def to_a
      @keys.dup
    end

    def key(value)
      return nil unless value.is_a?(Numeric)

      @keys[value]
    end

    def include?(index)
      !@label_positions[index].nil?
    end

    # The position of +label+, or nil when it is not a label: a Range or a position is not read as positions
    # @api private
    def position_of(label)
      @label_positions[label]
    end

    # @note Do not use it to check for Float::NAN as
    #   Float::NAN == Float::NAN is false
    # Return vector of booleans with value at ith position is either
    # true or false depending upon whether index value at position i is equal to
    # any of the values passed in the argument or not
    # @param indexes [Array] values to equate with
    # @return [DaruLite::Vector] vector of boolean values
    # @example
    #   dv = DaruLite::Index.new [1, 2, 3, :one, 'one']
    #   dv.is_values 1, 'one'
    #   # => #<DaruLite::Vector(5)>
    #   #     0  true
    #   #     1  false
    #   #     2  false
    #   #     3  false
    #   #     4  true
    def is_values(*indexes) # rubocop:disable Naming/PredicatePrefix
      bool_array = map { |r| indexes.include?(r) }
      DaruLite::Vector.new(bool_array)
    end

    def empty?
      @size.zero?
    end

    # The index with +indexes+ added at the end, of the same class and with the same name. A tuple added to an
    # empty Index makes a MultiIndex, which takes no single name.
    def add(*indexes)
      self.class.from_labels(to_a + indexes).tap { |index| index.name = name if name && index.instance_of?(self.class) }
    end

    # Takes a positional value and returns a new Index without the element at given position
    # @param position [Integer] positional value
    # @return [object] index object
    # @example
    #   idx = DaruLite::Index.new [:a, :b, :c]
    #   idx.delete_at(0)
    #   # => #<DaruLite::Index(2): {b, c}>
    def delete_at(position)
      indexes = to_a
      indexes.delete_at(position)
      self.class.new(indexes)
    end

    def _dump(*)
      Marshal.dump(keys: @keys)
    end

    def self._load(data)
      h = Marshal.load data

      # Dumps made before the lookup became lazy hold the whole Hash
      DaruLite::Index.new(h[:keys] || h[:relation_hash].keys)
    end

    # Provide an Index for sub vector produced
    #
    # @option * [Array] the input by user to index the vector
    # @return [Object] the Index object for sub vector produced
    def conform(*)
      self
    end

    # @raise [ArgumentError] when a position is given more than once: an Index cannot repeat a label
    def reorder(new_order)
      # A Range or an Enumerator of positions works too
      new_order = new_order.to_a
      return reorder_distinct(new_order) if instance_of?(Index) && distinct_positions?(new_order)

      index = self.class.new(new_order.map { |i| key(i) })
      if index.size < new_order.size
        repeated = new_order.tally.find { |_, count| count > 1 }.first
        raise ArgumentError, "position #{repeated} is given more than once, but an Index cannot repeat a label"
      end

      index.tap { |idx| idx.name = name }
    end

    # Sorts a `Index`, according to its values. Defaults to ascending order
    # sorting.
    #
    # @param [Hash] opts the options for sort method.
    # @option opts [Boolean] :ascending False, to get descending order.
    #
    # @return [Index] sorted `Index` according to its values.
    #
    # @example
    #   di = DaruLite::Index.new [100, 99, 101, 1, 2]
    #   # Say you want to sort in descending order
    #   di.sort(ascending: false) #=> DaruLite::Index.new [101, 100, 99, 2, 1]
    #   # Say you want to sort in ascending order
    #   di.sort #=> DaruLite::Index.new [1, 2, 99, 100, 101]
    def sort(opts = {})
      opts = { ascending: true }.merge(opts)

      reorder(sort_order(opts[:ascending])).tap { |index| index.name = name if name }
    end

    def to_df
      DaruLite::DataFrame.new(name => to_a)
    end

    protected

    attr_reader :keys, :label_positions

    private

    # Frozen and never mutated, so #dup shares them between copies: only the name is per copy
    def assign_keys(keys, name, **lookup)
      @keys = keys.freeze
      @size = @keys.size
      @label_positions = LabelPositions.new(@keys, **lookup)
      @name = name
    end

    # Each label once, at its first place, each String a frozen copy (see #frozen_label)
    def distinct_labels(labels)
      distinct = labels.uniq
      return distinct if distinct.none?(String)

      distinct.map! { |label| frozen_label(label) }
    end

    # As a Hash key would be, a String label is a frozen copy, so changing the caller's string leaves the
    # index alone
    def frozen_label(label)
      label.is_a?(String) && !label.frozen? ? label.dup.freeze : label
    end

    # True when +positions+ are Integers in 0...size, none repeated: the labels they pick are then distinct
    def distinct_positions?(positions)
      return true if positions.empty?

      positions.all?(Integer) && positions.min >= 0 && positions.max < size && positions.uniq.size == positions.size
    end

    # #reorder for positions that pick distinct labels, which are already frozen and need no new check
    def reorder_distinct(positions)
      Index.allocate.tap { |index| index.send(:assign_keys, @keys.values_at(*positions), name) }
    end

    # The positions of the values in sorted order
    def sort_order(ascending)
      values = to_a
      order = (0...size).sort_by { |i| values[i] }
      ascending ? order : order.reverse
    end

    def guess_index(index)
      case index
      when nil
        []
      when Integer
        index.times.to_a
      when Enumerable
        index.to_a
      else
        raise ArgumentError,
              "Cannot create index from #{index.class} #{index.inspect}"
      end
    end

    # The labels a range covers. Integer bounds that are not both labels are read as positions, as #pos reads
    # an integer that is not a label; any other bound is a label.
    def preprocess_range(rng)
      start = rng.begin
      en = rng.end
      bounds = [start, en].compact

      if bounds.all?(Integer) && !bounds.all? { |bound| include?(bound) }
        @keys[start..en] || []
      else
        positions = label_range_positions(start, en)
        # By length, since an end before the start would otherwise count from the end of the index
        @keys[positions.begin, positions.size]
      end
    end

    # @raise [IndexError] when a bound is not a label and the index is not sorted
    def label_range_positions(start, en)
      start_pos = start.nil? ? 0 : label_bound_position(start, :start)
      en_pos = en.nil? ? size - 1 : label_bound_position(en, :end)

      start_pos..en_pos
    end

    # The position of a label, or where it would sort among the labels of a sorted index: the first position
    # at or after it for a start bound, the last one at or before it for an end bound
    def label_bound_position(label, side)
      position = @label_positions[label]
      return position if position

      order = label_sort_direction || raise(unknown_label_error(label))
      # The first position whose label sorts after +label+, or level with it for a start bound
      after = @keys.bsearch_index do |key|
        comparison = (key <=> label) || raise(unknown_label_error(label))
        side == :start ? comparison * order >= 0 : (comparison * order).positive?
      end || size

      side == :start ? after : after - 1
    end

    # 1 when the labels are in ascending order, -1 when descending, nil otherwise
    def label_sort_direction
      return @label_sort_direction if defined?(@label_sort_direction)

      @label_sort_direction = [1, -1].find do |order|
        @keys.each_cons(2).all? { |a, b| (a <=> b) == -order }
      end
    end

    def unknown_label_error(label)
      IndexError.new("Specified index #{label.inspect} does not exist")
    end

    def by_range(rng)
      slice rng.begin, rng.end
    end

    def by_multi_key(*key)
      key.map { |k| by_single_key k }
    end

    def by_single_key(key)
      @label_positions[key]
    end

    # The position in 0...size of +position+, which counts from the end when negative
    def normalize_position(position)
      raise ArgumentError, 'Unknown position type.' unless position.is_a?(Integer)
      raise IndexError, "#{position} is not a valid position." unless position.between?(-size, size - 1)

      position.negative? ? position + size : position
    end

    # The positions +range+ spans, cut at both ends of the index. Negative bounds count from the end
    def positions_in_range(range)
      first = range.begin || 0
      last = range.end || -1
      raise ArgumentError, 'Unknown position type.' unless first.is_a?(Integer) && last.is_a?(Integer)

      first += size if first.negative?
      last += size if last.negative?
      last -= 1 if range.end && range.exclude_end?
      (first.clamp(0, size)..[last, size - 1].min).to_a
    end

    def numeric_pos(key)
      position = @label_positions[key]
      return position if position
      raise unknown_label_error(key) unless key.is_a?(Numeric) && key < size && key >= -size

      key
    end
  end
end
