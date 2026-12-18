module DaruLite
  class MultiIndex < Index # rubocop:disable Metrics/ClassLength
    def each(&)
      to_a.each(&)
    end

    def map(&)
      to_a.map(&)
    end

    attr_reader :labels, :name

    def levels
      @levels.map(&:keys)
    end

    # names and levels should be of same size. If size of Array `name` is less
    # or greater than size of array `levels` then it raises `SizeError`.
    # If user don't want to put name for particular level then user must put
    # empty string in that index of Array `name`.
    # For example there is multi_index of 3 levels and user don't want to name
    # level 0, then do multi_index.name = ['', 'level1_name1', 'level2_name']
    #
    # @example
    #
    #   # set the name during initialization
    #
    #   mi = DaruLite::MultiIndex.new(
    #       levels: [[:a,:b,:c], [:one, :two]],
    #       labels: [[0,0,1,1,2,2], [0,1,0,1,0,1]], name: ['s1', 's2'])
    #
    #   # =>
    #   # <DaruLite::MultiIndex(6x2)>
    #   #   s1  s2
    #   #    a one
    #   #      two
    #   #    b one
    #   #      two
    #   #    c one
    #   #      two
    #
    #   # set new name
    #
    #   mi.name = ['k1', 'k2']
    #   => ["k1", "k2"]
    #
    #   mi
    #   =>
    #   #   #<DaruLite::MultiIndex(6x2)>
    #   #   k1  k2
    #   #    a one
    #   #      two
    #   #    b one
    #   #      two
    #   #    c one
    #   #      two
    #
    #   # access the name
    #
    #   mi.name
    #   => ["k1", "k2"]
    #
    #   # If you don't want to name level 0
    #
    #   mi.name = ['', 'k2']
    #   => ["", "k2"]
    #
    #   mi
    #   =>
    #   #<DaruLite::MultiIndex(6x2)>
    #   #       k2
    #   #    a one
    #   #      two
    #   #    b one
    #   #      two
    #   #    c one
    #   #      two
    #
    def initialize(opts = {})
      labels = opts[:labels]
      levels = opts[:levels]

      raise ArgumentError, 'Must specify both labels and levels' unless labels && levels
      raise ArgumentError, 'Labels and levels should be same size' if labels.size != levels.size
      raise ArgumentError, 'Must specify at least one level' if levels.empty?
      raise ArgumentError, 'Incorrect labels and levels' if incorrect_fields?(labels, levels)

      assign_fields(labels, levels.map { |e| e.map.with_index.to_h.freeze })
      self.name = opts[:name] unless opts[:name].nil?
    end

    # +levels+ maps the values of each level to their position in it
    def assign_fields(labels, levels)
      @labels = labels
      @levels = levels
      @tuple_positions = {}
    end

    def name=(names)
      validate_name names, @labels
      @name = names
    end

    def incorrect_fields?(labels, levels)
      return true if levels.any? { |e| e.uniq.size != e.size }

      labels.each_with_index.any? { |label, depth| label_outside_level?(label, levels[depth].size) }
    end

    # A label is a position in its level: the lookup tables read the labels of a tuple as the digits of one number
    def label_outside_level?(label, level_size)
      return false if label.empty?
      return true unless label.all?(Integer)

      lowest, highest = label.minmax
      lowest.negative? || highest >= level_size
    end

    private :assign_fields, :incorrect_fields?, :label_outside_level?

    def self.from_arrays(arrays)
      raise ArgumentError, 'Must specify at least one level' if arrays.empty?

      levels = arrays.map { |e| e.uniq.sort_by(&:to_s).each_with_index.to_h.freeze }
      labels = arrays.zip(levels).map { |arry, level| arry.map { |value| level[value] } }

      # The labels are positions in the levels just built from them: there is nothing for .new to verify
      allocate.tap { |index| index.send(:assign_fields, labels, levels) }
    end

    def self.from_tuples(tuples)
      from_arrays tuples.to_a.transpose
    end

    # A MultiIndex of the +labels+ tuples, as Index.from_labels gives an index of its own class
    # @raise [ArgumentError] when there are no labels, as they give no levels
    # @api private
    def self.from_labels(labels)
      from_tuples(labels)
    end

    def self.try_from_tuples(tuples)
      from_tuples(tuples) if tuples.respond_to?(:first) && tuples.first.is_a?(Array)
    end

    def [](*key)
      if key.all? { |subkey| tuple_as_given?(subkey) }
        retrieve_from_tuples(*key)
      else
        key.flatten!
        key[0].is_a?(Range) ? retrieve_from_range(key[0]) : retrieve_from_tuple(key)
      end
    end

    def valid?(*indexes)
      # FIXME: This is perhaps not a good method
      pos(*indexes)
      true
    rescue IndexError
      false
    end

    # Returns positions given indexes or positions
    # @note If the arugent is both a valid index and a valid position,
    #   it will treated as valid index
    # @param indexes [Array<object>] indexes or positions
    # @example
    #   idx = DaruLite::MultiIndex.from_tuples [[:a, :one], [:a, :two], [:b, :one], [:b, :two]]
    #   idx.pos :a
    #   # => [0, 1]
    def pos(*indexes)
      first = indexes.first
      # Values come before positions: the tuples a key that starts with an Integer names, when it names some
      return matches(indexes.flatten) || given_positions(indexes) if first.is_a?(Integer)
      return positions_in_range(first) if first.is_a?(Range)
      # Several tuples: the positions of each in turn, a duplicated one giving several
      return indexes.flat_map { |tuple| Array(pos(tuple)) } if indexes.size > 1 && indexes.all?(Array)

      key_positions(indexes)
    end

    # Positions given as such, one alone or several. Each Integer among them must be one the index holds
    def given_positions(indexes)
      indexes.each { |index| checked_position(index) if index.is_a?(Integer) }
      indexes.size == 1 ? indexes.first : indexes
    end

    # Whether a key that starts with an Integer names tuples the index holds: values come before positions
    def integer_labels?(indexes)
      tuple_held?(indexes.flatten)
    end

    # A position the index holds, counted from the end when negative. Raises IndexError for any other.
    def checked_position(position)
      raise unknown_label_error(position) unless position.between?(-size, size - 1)

      position
    end

    # The position or positions of one key, given as a tuple or as its values one by one
    def key_positions(indexes)
      return [] if indexes.empty?

      first = indexes.first
      locate(indexes.size == 1 && tuple_as_given?(first) ? first : indexes.flatten)
    end

    # Whether a key is a tuple to read as it stands. Any other is flattened, which takes apart an Array
    # that is the value of a level
    def tuple_as_given?(key)
      key.is_a?(Array) && key.length > 1
    end

    def subset(*indexes)
      first_index = indexes.first
      if first_index.is_a?(Integer) && !integer_labels?(indexes)
        subset_at_positions(indexes)
      elsif first_index.is_a?(Array) && include?(first_index)
        # Same logic as in DaruLite::Index#subset
        MultiIndex.from_tuples indexes
      else
        subset_under_key(indexes)
      end
    end

    # The tuples at +positions+, decoded in one go when the index holds every position. #key reads any other
    # as nil, which is no tuple
    def subset_at_positions(positions)
      return MultiIndex.from_arrays(level_values_at(positions)) if positions.all? { |position| position?(position) }

      MultiIndex.from_tuples(positions.map { |position| key(position) })
    end

    # The levels left of the tuples that start with the values of +indexes+, read from their positions:
    # #[] would build an index of the whole tuples first
    def subset_under_key(indexes)
      values = tuple_as_given?(indexes) ? indexes : indexes.flatten
      found = locate(values) unless values[0].is_a?(Range)
      # A Range, which keeps every level, and a key that names a single tuple in full go the long way
      return self[indexes].conform(indexes) unless found.is_a?(Array)

      MultiIndex.from_arrays(level_values_at(found, indexes.size))
    end

    def add(*indexes)
      MultiIndex.from_tuples(to_a + [indexes]).tap { |index| index.name = name if name }
    end

    # Takes a positional value and returns a new Index without the element at given position
    # @param position [Integer] positional value
    # @return [object] index object
    # Goes through #reorder, which keeps the levels when the last element is deleted
    def delete_at(position)
      positions = (0...size).to_a
      positions.delete_at(position)
      reorder(positions)
    end

    # The new index gets its own name array, which #remove_layer deletes from
    def reorder(new_order)
      # MultiIndex.from_tuples cannot build an empty index: keep the levels, with no labels
      return MultiIndex.new(levels: levels, labels: Array.new(width) { [] }, name: name&.dup) if new_order.empty?

      MultiIndex.from_tuples(tuples_at(new_order)).tap { |index| index.name = name.dup if name }
    end

    def try_retrieve_from_integer(int)
      @levels[0].key?(int) ? retrieve_from_tuple([int]) : int
    end

    def retrieve_from_range(range)
      multi_index_from_multiple_selections(positions_in_range(range))
    end

    def retrieve_from_tuples(*keys)
      collection = keys.map { |key| retrieve_from_tuple(key) }
      collection.one? ? collection.first : collection
    end

    # Return every integer position whose tuple matches the (possibly partial) key.
    # Unlike #pos, the return type is always an Array of positions, even for a full tuple
    # held once, and it is empty when no tuple matches.
    #
    # @param key [Array] a full or left-anchored partial tuple
    # @return [Array<Integer>] matching positions, in ascending order
    # @raise [IndexError] when a value of the key is in no level, or the key is longer than the levels
    def positions_for(key)
      code = tuple_code(key)
      raise IndexError, "Specified index #{key.inspect} do not exist" if code.nil?

      # The table holds nothing, one position or an Array of them: the splat makes a new Array of each
      [*tuple_positions(key.size)[code]]
    end

    def retrieve_from_tuple(key)
      found = locate(key)
      found.is_a?(Integer) ? found : multi_index_from_multiple_selections(found)
    end

    # An Integer for a full tuple the index holds once, otherwise an Array of positions: those of the
    # tuples a partial key starts, or of a tuple the index repeats. Raises IndexError when no tuple matches.
    def locate(key)
      # A lone Integer that is no value of the first level is a position
      return checked_position(key[0]) if key.size == 1 && key[0].is_a?(Integer) && !@levels[0].key?(key[0])

      # No tuple matches: a value is in no level, the key is longer than the levels, or every value is in
      # its level but they never go together (e.g. [:a, :two, :foo] when no tuple holds the three)
      matches(key) || raise(IndexError, "Specified index #{key.inspect} do not exist")
    end

    # #locate for a key read as values only: an Integer for a full tuple the index holds once, otherwise a
    # new Array of positions, and nil when no tuple matches
    def matches(key)
      code = tuple_code(key)
      found = tuple_positions(key.size)[code] unless code.nil?
      return found if found.nil? || (found.is_a?(Integer) && key.size == width)

      [*found]
    end

    # What #pos gives for +tuple+, or nil where #include? is false: one lookup, for a caller that would
    # ask #include? then #pos for every row
    # @api private
    def position_of(tuple)
      # A tuple that holds an Array as a value, which #include? and #pos each read their own way, is asked to both
      return (pos(tuple) if include?(tuple)) unless tuple.is_a?(Array) && tuple.none?(Array)

      matches(tuple)
    end

    def multi_index_from_multiple_selections(chosen)
      MultiIndex.from_tuples(tuples_at(chosen))
    end

    def remove_layer(layer_index)
      @levels.delete_at(layer_index)
      @labels.delete_at(layer_index)
      @name&.delete_at(layer_index)
      reset_caches

      coerce_index
    end

    def level_keys
      @level_keys ||= @levels.map(&:keys)
    end

    # The first +length+ components of every tuple, keyed by #tuple_code, with the position holding
    # them, or the positions in ascending order when several do. Integer keys and values avoid a tuple
    # and a positions array per row.
    #
    # One table per key length, built on the first lookup of that length. They are memoized because
    # the index never changes after construction, except through #remove_layer, which resets them.
    def tuple_positions(length)
      @tuple_positions[length] ||= begin
        table = {}
        position = 0
        tuple_codes(length).each do |code|
          case (found = table[code])
          when nil then table[code] = position
          when Integer then table[code] = [found, position]
          else found << position
          end
          position += 1
        end
        table.freeze
      end
    end

    # The code of the first +length+ components of every row's tuple: their level codes read as the
    # digits of one Integer. No tuple starts with an empty key, so there is no code for a length of 0
    def tuple_codes(length)
      return [] if length.zero?

      codes = @labels.first.dup
      (1...length).each do |depth|
        label = @labels[depth]
        radix = @levels[depth].size
        codes.map!.with_index { |code, position| (code * radix) + label[position] }
      end
      codes
    end

    # The code of a full or partial tuple, as #tuple_codes gives it for its length, or nil when a
    # component is no level value or the tuple is longer than the levels
    def tuple_code(tuple)
      code = 0
      depth = 0
      tuple.each do |component|
        level = @levels[depth]
        digit = level && level[component]
        return nil if digit.nil?

        code = (code * level.size) + digit
        depth += 1
      end
      code
    end

    # Whether the index holds a tuple that starts with the values of +tuple+
    def tuple_held?(tuple)
      code = tuple_code(tuple)
      !code.nil? && tuple_positions(tuple.size).key?(code)
    end

    def reset_caches
      @level_keys = nil
      @tuple_positions = {}
    end

    def coerce_index
      if @levels.size == 1
        elements = to_a.flatten

        if elements.uniq.length == elements.length
          DaruLite::Index.new(elements)
        else
          DaruLite::CategoricalIndex.new(elements)
        end
      else
        self
      end
    end

    # Array `name` must have same length as levels and labels.
    def validate_name(names, levels)
      error_msg = "'names' and 'levels' should be of same size. Size of the " \
                  "'name' array is #{names.size} and size of the MultiIndex 'levels' and " \
                  "'labels' is #{labels.size}."
      suggestion_msg = 'If you do not want to set name for particular level ' \
                       "(say level 'i') then put empty string on index 'i' of the 'name' Array."

      raise SizeError, error_msg if names.size > levels.size
      raise SizeError, [error_msg, suggestion_msg].join("\n") if names.size < levels.size
    end

    private :multi_index_from_multiple_selections, :retrieve_from_range,
            :retrieve_from_tuples, :retrieve_from_tuple, :locate, :matches, :key_positions, :validate_name,
            :given_positions, :checked_position, :integer_labels?, :tuple_as_given?,
            :subset_at_positions, :subset_under_key,
            :level_keys, :tuple_positions, :reset_caches, :tuple_codes, :tuple_code, :tuple_held?

    # The tuple at a position, which counts from the end when negative, or nil when there is none, like Index#key
    def key(index)
      return nil unless position?(index)

      keys = level_keys
      Array.new(width) { |depth| keys[depth][@labels[depth][index]] }
    end

    # A copy shares the level tables, the label arrays and the lookup tables, built by whichever of the two
    # first needs one: none changes once built. It gets its own outer arrays and name, which #remove_layer
    # deletes from.
    def initialize_copy(source)
      super
      @levels = @levels.dup
      @labels = @labels.dup
      @name = @name&.dup
    end

    def drop_left_level(by = 1)
      MultiIndex.from_arrays to_a.transpose[by..]
    end

    def |(other)
      MultiIndex.from_tuples(to_a | other.to_a)
    end

    def &(other)
      MultiIndex.from_tuples(to_a & other.to_a)
    end

    # An index emptied by #reorder or #delete_at keeps its levels, so emptiness is about the labels only
    def empty?
      size.zero?
    end

    def include?(tuple)
      return false unless tuple.respond_to?(:flatten)

      # A tuple holding an Array as the value of a level is tried as it stands too, as #pos and #[] read it
      tuple_held?(tuple.flatten) || (tuple_as_given?(tuple) && tuple.any?(Array) && tuple_held?(tuple))
    end

    def size
      @labels[0].size
    end

    def width
      @levels.size
    end

    def _dump(*)
      Marshal.dump(labels: @labels, levels: levels, name: @name)
    end

    def self._load(data)
      new(**Marshal.load(data)) # rubocop:disable Security/MarshalLoad
    end

    def ==(other)
      self.class == other.class  &&
        labels   == other.labels &&
        levels   == other.levels
    end

    def to_a
      tuples_at
    end

    # The tuples at +positions+ (all of them by default), decoded one level at a time
    def tuples_at(positions = nil)
      columns = level_values_at(positions)
      columns.first.zip(*columns.drop(1))
    end

    # The values of each level, from the one at +depth+ on, at +positions+ (all of them by default)
    def level_values_at(positions = nil, depth = 0)
      (depth...width).map do |level|
        label = @labels[level]
        values = level_keys[level]
        positions ? positions.map { |position| values[label[position]] } : label.map { |code| values[code] }
      end
    end

    # Whether #key has a tuple at +position+
    def position?(position)
      position.is_a?(Numeric) && position.between?(-size, size - 1)
    end
    private :tuples_at, :level_values_at, :position?

    def values
      Array.new(size) { |i| i }
    end

    def inspect(threshold = 20)
      "#<DaruLite::MultiIndex(#{size}x#{width})>\n" +
        Formatters::Table.format([], headers: @name, row_headers: sparse_tuples, threshold: threshold)
    end

    # Provide a MultiIndex for sub vector produced
    #
    # @param input_indexes [Array] the input by user to index the vector
    # @return [Object] the MultiIndex object for sub vector produced
    def conform(input_indexes)
      return self if input_indexes[0].is_a? Range

      drop_left_level input_indexes.size
    end

    # Return tuples with nils in place of repeating values, like this:
    #
    # [:a , :bar, :one]
    # [nil, nil , :two]
    # [nil, :foo, :one]
    #
    def sparse_tuples
      return [] if empty?

      tuples = to_a
      [tuples.first] + tuples.each_cons(2).map do |prev, cur|
        left = cur.zip(prev).drop_while { |c, p| c == p }
        Array.new(cur.size - left.size) + left.map(&:first)
      end
    end

    # Without a name, the vectors are named by level position
    def to_df
      names = @name || (0...width).to_a
      # One vector per level, decoded from its labels: unlike transposing the tuples, this also works with no tuple
      DaruLite::DataFrame.new(names.zip(labels.zip(levels).map { |codes, level| level.values_at(*codes) }).to_h)
    end
  end
end
