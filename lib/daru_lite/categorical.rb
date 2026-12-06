module DaruLite
  # Storage shared by DaruLite::CategoryVector and DaruLite::CategoricalIndex:
  # each value is stored as the integer code of its category in @array, and @cat_hash maps
  # every category, in code order, to the positions where it occurs. A category vector also keeps its
  # missing values (nil and NaN) in @cat_hash, though they are no categories.
  module Categorical
    # Returns an enumerator over the values, in the order they occur
    # @return [Enumerator] when no block is given
    # @example
    #   idx = DaruLite::CategoricalIndex.new [:a, :a, :b]
    #   idx.each.to_a
    #   # => [:a, :a, :b]
    def each
      return enum_for(:each) unless block_given?

      list = category_list
      @array.each { |code| yield list[code] }
      self
    end

    # Returns all the values, in the order they occur
    # @return [Array] the values
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.to_a
    #   # => [:a, 1, :a, 1, :c]
    def to_a
      each.to_a
    end

    # Returns the number of values
    # @return [Integer] the number of values
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.size
    #   # => 5
    def size
      @array.size
    end

    # Returns the categories, in their order
    # @return [Array] a new Array of the categories
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c],
    #     type: :category,
    #     categories: [:a, :b, :c, 1]
    #   dv.categories
    #   # => [:a, :b, :c, 1]
    def categories
      @cat_hash.keys
    end

    private

    def initialize_core_attributes(data)
      # As an Array: a Vector's #each_with_index yields its labels, not positions
      data = data.to_a
      # Map each category to the positions where it occurs
      categories = data.each_with_index.group_by(&:first)
      # One NaN object for every NaN, so that they share one key: NaN is not eql? to another NaN
      if categories.keys.any? { |value| DaruLite.nan?(value) }
        data = data.map { |value| canonical_value(value) }
        categories = data.each_with_index.group_by(&:first)
      end
      @cat_hash = categories.transform_values { |group| group.map(&:last) }

      # Store every value as the integer code of its category
      map_cat_int = categories.keys.each_with_index.to_h
      @array = map_cat_int.values_at(*data)
    end

    # Float::NAN for any NaN, the value itself otherwise: the form values are stored and looked up in
    def canonical_value(value)
      DaruLite.nan?(value) ? Float::NAN : value
    end

    # The positions where +value+ occurs, none when it is not stored
    def positions_of(value)
      @cat_hash.fetch(canonical_value(value), [])
    end

    # The values in code order, for decoding: the value coded n is category_list[n]
    def category_list
      @cat_hash.keys
    end

    def cat_from_int(code)
      category_list[code]
    end

    def int_from_cat(category)
      category_list.index canonical_value(category)
    end

    def category_from_position(position)
      cat_from_int @array[position]
    end
  end
end
