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

      @labels = labels
      @levels = levels.map { |e| e.map.with_index.to_h.freeze }
      self.name = opts[:name] unless opts[:name].nil?
    end

    def name=(names)
      validate_name names, @labels
      @name = names
    end

    def incorrect_fields?(_labels, levels)
      levels.any? { |e| e.uniq.size != e.size }
    end

    private :incorrect_fields?

    def self.from_arrays(arrays)
      levels = arrays.map { |e| e.uniq.sort_by(&:to_s) }

      labels = arrays.each_with_index.map do |arry, level_index|
        positions = levels[level_index].each_with_index.to_h
        arry.map { |lvl| positions[lvl] }
      end

      MultiIndex.new labels: labels, levels: levels
    end

    def self.from_tuples(tuples)
      from_arrays tuples.transpose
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
      if key.all? { |subkey| subkey.is_a?(Array) && subkey.length > 1 }
        retrieve_from_tuples(*key)
      else
        key.flatten!
        if key[0].is_a?(Range)
          retrieve_from_range(key[0])
        elsif key[0].is_a?(Integer) && key.size == 1
          try_retrieve_from_integer(key[0])
        else
          retrieve_from_tuple(key)
        end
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
      if first.is_a? Integer
        return first if indexes.size == 1

        return indexes
      end
      return positions_in_range(first) if first.is_a?(Range)
      # Several tuples: the positions of each in turn, a duplicated one giving several
      return indexes.flat_map { |tuple| Array(pos(tuple)) } if indexes.size > 1 && indexes.all?(Array)

      res = self[*indexes]
      return res if res.is_a? Integer

      # A partial key or a duplicated tuple: re-looking its tuples up would return them again, not positions
      positions_for(indexes.flatten)
    end

    def subset(*indexes)
      first_index = indexes.first
      if first_index.is_a? Integer
        MultiIndex.from_tuples(indexes.map { |index| key(index) })
      elsif first_index.is_a?(Array) && include?(first_index)
        # Same logic as in DaruLite::Index#subset
        MultiIndex.from_tuples indexes
      else
        self[indexes].conform indexes
      end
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
      MultiIndex.from_tuples(range.map { |index| key(index) })
    end

    def retrieve_from_tuples(*keys)
      collection = keys.map { |key| retrieve_from_tuple(key) }
      collection.one? ? collection.first : collection
    end

    # Return every integer position whose tuple matches the (possibly partial) key.
    # Unlike #retrieve_from_tuple, the return type is always an Array of positions,
    # even when a full tuple is duplicated across several positions.
    #
    # @param key [Array] a full or left-anchored partial tuple
    # @return [Array<Integer>] matching positions, in ascending order
    def positions_for(key)
      # A full tuple is one hash lookup; a missing one goes on, so that an unknown component still raises
      found = tuple_positions[tuple_code(key)] if key.size == width
      return found.is_a?(Integer) ? [found] : found.dup if found

      cached = positions_cache[key]
      return cached.dup if cached

      positions = compute_positions_for(key)
      positions_cache[cache_key_for(key)] = positions.dup.freeze
      positions
    end

    def compute_positions_for(key)
      chosen = []

      key.each_with_index do |k, depth|
        # An over-long key runs past the defined levels; guard explicitly rather than letting
        # nil[k] raise NoMethodError.
        level = @levels[depth]
        raise IndexError, "Specified index #{key.inspect} do not exist" if level.nil?

        level_index = level[k]
        raise IndexError, "Specified index #{key.inspect} do not exist" if level_index.nil?

        chosen = find_all_indexes(@labels[depth], level_index, chosen)
      end

      chosen
    end

    def retrieve_from_tuple(key)
      chosen = positions_for(key)

      # Every level component existed individually but no tuple matches the full combination
      # (e.g. [:a, :two, :foo] when that triple was never indexed together).
      raise IndexError, "Specified index #{key.inspect} do not exist" if chosen.empty?

      return chosen[0] if chosen.size == 1 && key.size == @levels.size

      multi_index_from_multiple_selections(chosen)
    end

    def multi_index_from_multiple_selections(chosen)
      MultiIndex.from_tuples(chosen.map { |e| key(e) })
    end

    def find_all_indexes(label, level_index, chosen)
      if chosen.empty?
        label.each_with_index
             .select { |lbl, _| lbl == level_index }.map(&:last)
      else
        chosen.keep_if { |c| label[c] == level_index }
      end
    end

    def remove_layer(layer_index)
      @levels.delete_at(layer_index)
      @labels.delete_at(layer_index)
      @name&.delete_at(layer_index)
      reset_caches

      coerce_index
    end

    # Lookups are memoized because the index never changes after construction, except through
    # #remove_layer, which resets them.
    def positions_cache
      @positions_cache ||= {}
    end

    def level_keys
      @level_keys ||= @levels.map(&:keys)
    end

    # Every full tuple, keyed by #tuple_code, with its position, or its positions in ascending order
    # when it repeats. Integer keys and values avoid a tuple and a positions array per row.
    def tuple_positions
      @tuple_positions ||= tuple_codes.each_with_index.with_object({}) do |(code, position), table|
        case (found = table[code])
        when nil then table[code] = position
        when Integer then table[code] = [found, position]
        else found << position
        end
      end.freeze
    end

    # The code of every row's tuple: its level codes read as the digits of one Integer
    def tuple_codes
      codes = @labels.first.dup
      @labels.drop(1).each_with_index do |label, i|
        radix = @levels[i + 1].size
        codes.map!.with_index { |code, position| (code * radix) + label[position] }
      end
      codes
    end

    # The code of a full tuple, as #tuple_codes gives it, or nil when a component is no level value
    def tuple_code(tuple)
      code = 0
      tuple.each_with_index do |component, depth|
        level = @levels[depth]
        digit = level[component]
        return nil if digit.nil?

        code = (code * level.size) + digit
      end
      code
    end

    def reset_caches
      @positions_cache = nil
      @level_keys = nil
      @tuple_positions = nil
    end

    # Freeze the stored key and its strings so a caller mutating its own key cannot corrupt the cache.
    def cache_key_for(key)
      key.map { |k| k.is_a?(String) && !k.frozen? ? k.dup.freeze : k }.freeze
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

    private :find_all_indexes, :multi_index_from_multiple_selections, :retrieve_from_range,
            :retrieve_from_tuples, :retrieve_from_tuple, :validate_name, :compute_positions_for,
            :positions_cache, :level_keys, :tuple_positions, :reset_caches, :cache_key_for,
            :tuple_codes, :tuple_code

    # The tuple at a position, which counts from the end when negative, or nil when there is none, like Index#key
    def key(index)
      return nil unless index.is_a?(Numeric) && index.between?(-size, size - 1)

      tuples_at([index]).first
    end

    # A copy shares the level tables, the label arrays and the lookup caches, which never change once
    # built. It gets its own outer arrays and name, which #remove_layer deletes from.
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
      return false unless tuple.is_a? Enumerable

      flat = tuple.flatten
      return tuple_positions.key?(tuple_code(flat)) if flat.size == width

      @labels[0...flat.size]
        .transpose
        .include?(flat.each_with_index.map { |e, i| @levels[i][e] })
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
      keys = level_keys
      columns = @labels.each_with_index.map do |label, i|
        codes = positions ? positions.map { |position| label[position] } : label
        codes.map { |code| keys[i][code] }
      end
      columns.first.zip(*columns.drop(1))
    end
    private :tuples_at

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
