module DaruLite
  module Category # rubocop:disable Metrics/ModuleLength
    UNDEFINED = Object.new.freeze

    attr_reader :base_category, :coding_scheme

    # Initializes a vector to store categorical data.
    # @note Base category is set to the first category encountered in the vector.
    # @param [Array] data the categorical data
    # @param [Hash] opts the options
    # @option opts [Boolean] :ordered true if data is ordered, false otherwise
    # @option opts [Array] :categories categories to associate with the vector.
    #   It add extra categories if specified and provides order of categories also.
    # @option opts [object] :index gives index to vector. By default its from 0 to size-1
    # @return the categorical data created
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c],
    #     type: :category,
    #     ordered: true,
    #     categories: [:a, :b, :c, 1]
    #   # => #<DaruLite::Vector(5)>
    #   #   0   a
    #   #   1   1
    #   #   2   a
    #   #   3   1
    #   #   4   c
    def initialize_category(data, opts = {})
      @type = :category
      initialize_core_attributes data

      self.categories = opts[:categories] if opts[:categories]

      # Specify if the categories are ordered or not.
      # By default its unordered
      @ordered = opts[:ordered] || false

      # The coding scheme to code with. Default is dummy coding.
      @coding_scheme = :dummy

      # Base category which won't be present in the coding
      @base_category = categories.first

      # Stores the name of the vector
      @name = opts[:name]

      # Index of the vector
      @index = coerce_index opts[:index]

      self
    end

    # Returns an enumerator that enumerates on categorical data
    # @return [Enumerator] an enumerator that enumerates over data stored in vector
    def each
      return enum_for(:each) unless block_given?

      keys = @cat_hash.keys
      @array.each { |pos| yield keys[pos] }
      self
    end

    # Returns all categorical data
    # @return [Array] array of all categorical data which vector is storing
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.to_a
    #   # => [:a, 1, :a, 1, :c]
    def to_a
      each.to_a
    end

    # Duplicated a vector
    # @return [DaruLite::Vector] duplicated vector
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.dup
    #   # => #<DaruLite::Vector(5)>
    #   #   0   a
    #   #   1   1
    #   #   2   a
    #   #   3   1
    #   #   4   c
    def dup
      copy = DaruLite::Vector.new to_a.dup,
                                  name: @name,
                                  index: @index.dup,
                                  type: :category,
                                  categories: categories,
                                  ordered: ordered?
      copy.base_category = base_category unless base_category.nil?
      copy.coding_scheme = coding_scheme
      copy
    end

    # Returns the index label of the first value equal to +element+
    # @param [object] element the value to look for
    # @return [object, nil] the label, or nil when no value equals +element+
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a], type: :category, index: [:x, :y, :z]
    #   dv.index_of :a
    #   # => :x
    def index_of(element)
      @index.key(@cat_hash.fetch(element, []).first)
    end

    # Returns the first occurrence of each value, with its label, keeping the categories
    # @return [DaruLite::Vector] category vector of the unique values, in order of appearance
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a], type: :category
    #   dv.uniq.to_a
    #   # => [:a, 1]
    def uniq
      positions = @cat_hash.values.filter_map(&:first).sort
      keys = categories
      DaruLite::Vector.new positions.map { |pos| keys[@array[pos]] },
                           index: @index.reorder(positions),
                           name: @name,
                           type: :category,
                           ordered: @ordered,
                           categories: categories
    end

    # Appends a value with a new index label. A value that is not a category yet becomes the last one.
    # @param [object] element value to append
    # @param [object] index label of the new value
    # @return [DaruLite::Vector] the vector itself
    # @example
    #   dv = DaruLite::Vector.new [:a, 1], type: :category
    #   dv.concat :b, 2
    #   dv.categories
    #   # => [:a, 1, :b]
    def concat(element, index)
      raise IndexError, 'Expected new unique index' if @index.include? index

      @index |= [index]
      append_value element
      self
    end
    alias push concat
    alias << concat

    # Deletes every value with the given index label. The categories stay as they are.
    # @param [object] index label of the values to delete
    # @return [DaruLite::Vector] the vector itself
    # @raise [IndexError] when no value has that label
    def delete_at(index)
      kept = (0...size).to_a - Array(@index.pos(index))
      reorder_values! kept
      @index = DaruLite::Index.new(@index.to_a.values_at(*kept))
      self
    end

    # Deletes the value at the given position, counted from the end when negative. The categories stay as
    # they are.
    # @param [Integer] position position of the value to delete
    # @return [DaruLite::Vector] the vector itself
    # @raise [IndexError] when the position is out of range
    def delete_at_position(position)
      raise IndexError, "Position #{position} does not exist." unless position.between?(-size, size - 1)

      position += size if position.negative?
      reorder_values!((0...size).to_a - [position])
      @index = @index.delete_at(position)
      self
    end

    # Associates a category to the vector.
    # @param [Array] new_categories new categories to be associated
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.add_category :b
    #   dv.categories
    #   # => [:a, :b, :c, 1]
    def add_category(*new_categories)
      assert_no_missing_category! new_categories
      new_categories -= categories
      add_extra_categories new_categories
    end

    # Returns frequency of given category
    # @param [object] category given category whose count has to be founded
    # @return count/frequency of given category
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.count :a
    #   # => 2
    #   dv.count
    #   # => 5
    def count(category = UNDEFINED)
      return @cat_hash.values.sum(&:size) if category == UNDEFINED # count all
      # A missing value is no category, but counting it still works, as #count_values does
      raise ArgumentError, "Invalid category #{category}" unless
        categories.include?(category) || DaruLite.missing?(category)

      @cat_hash.fetch(category, []).size
    end

    # Returns a vector storing count/frequency of each category
    # @note Missing values (nil and NaN) are not categories: they are not counted, nor in the total
    #   that :fraction and :percentage divide by
    # @return [DaruLite::Vector] Return a vector whose indexes are categories
    #   and corresponding values are its count
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.frequencies
    #   # => #<DaruLite::Vector(4)>
    #   #   a   2
    #   #   b   0
    #   #   c   1
    #   #   1   2
    def frequencies(type = :count)
      counts = category_counts
      total = counts.sum.to_f
      values =
        case type
        when :count
          counts
        when :fraction
          counts.map { |c| c / total }
        when :percentage
          counts.map { |c| c / total * 100 }
        else
          raise ArgumentError, 'Type should be either :count, :fraction or ' \
                               ":percentage. #{type} not supported."
        end
      DaruLite::Vector.new values, index: categories, name: name
    end

    # Returns vector for indexes/positions specified
    # @param [Array] indexes for which values has to be retrived
    # @note Since it accepts both indexes and postions. In case of collision,
    #   argument will be treated as index
    # @return vector containing values specified at specified indexes/positions
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c],
    #     type: :category,
    #     index: 'a'..'e'
    #   dv[:a, 1]
    #   # => #<DaruLite::Vector(2)>
    #   #   a   a
    #   #   b   1
    #   dv[0, 1]
    #   # => #<DaruLite::Vector(2)>
    #   #   a   a
    #   #   b   1
    def [](*indexes)
      positions = @index.pos(*indexes)
      return category_from_position(positions) if positions.is_a? Integer

      DaruLite::Vector.new positions.map { |pos| category_from_position pos },
                           index: @index.subset(*indexes),
                           name: @name,
                           type: :category,
                           ordered: @ordered,
                           categories: categories
    end

    # Returns vector for positions specified.
    # @param [Array] positions at which values to be retrived.
    # @return vector containing values specified at specified positions
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.at 0..-2
    #   # => #<DaruLite::Vector(4)>
    #   #   0   a
    #   #   1   1
    #   #   2   a
    #   #   3   1
    def at(*positions)
      original_positions = positions
      positions = coerce_positions(*positions)
      validate_positions(*positions)

      return category_from_position(positions) if positions.is_a? Integer

      DaruLite::Vector.new positions.map { |pos| category_from_position(pos) },
                           index: @index.at(*original_positions),
                           name: @name,
                           type: :category,
                           ordered: @ordered,
                           categories: categories
    end

    # Modifies values at specified indexes/positions.
    # @note In order to add a new category you need to associate it via #add_category.
    #   A missing value (nil or NaN) is accepted and stored, but is never one of #contrast_code's categories
    # @param [Array] indexes at which to modify value
    # @param [object] val value to assign at specific indexes/positions
    # @return modified vector
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.add_category :b
    #   dv[0] = :b
    #   dv
    #   # => #<DaruLite::Vector(5)>
    #   #   0   b
    #   #   1   1
    #   #   2   a
    #   #   3   1
    #   #   4   c
    def []=(*indexes, val)
      positions = @index.pos(*indexes)

      if positions.is_a? Numeric
        modify_category_at positions, val
      else
        positions.each { |pos| modify_category_at pos, val }
      end
      self
    end

    # Modifies values at specified positions.
    # @param [Array] positions positions at which to modify value
    # @param [object] val value to assign at specific positions
    # @return modified vector
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.add_category :b
    #   dv.set_at [0, 1], :b
    #   # => #<DaruLite::Vector(5)>
    #   #   0   b
    #   #   1   b
    #   #   2   a
    #   #   3   1
    #   #   4   c
    def set_at(positions, val)
      validate_positions(*positions)
      positions.map { |pos| modify_category_at pos, val }
      self
    end

    # Size of categorical data.
    # @return total number of values in the vector
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.size
    #   # => 5
    def size
      @array.size
    end

    # Tells whether vector is ordered or not.
    # @return [Boolean] true if vector is ordered, false otherwise
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.ordered?
    #   # => false
    def ordered?
      @ordered
    end

    # Make categorical data ordered or unordered.
    # @param [Boolean] bool true if categorical data is to be to ordered, false otherwise
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.ordered = true
    #   dv.ordered?
    #   # => true
    def ordered=(bool)
      @ordered = bool
    end

    # Returns all the categories with the inherent order
    # @note A missing value (nil or NaN) is never a category, even when the vector holds one
    # @return [Array] categories of the vector with the order
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c],
    #     type: :category,
    #     categories: [:a, :b, :c, 1]
    #   dv.categories
    #   # => [:a, :b, :c, 1]
    def categories
      @cat_hash.keys.reject { |category| DaruLite.missing?(category) }
    end

    alias order categories

    # Sets order of the categories.
    # @note If extra categories are specified, they get added too. A missing value (nil or NaN) cannot be one.
    # @param [Array] cat_with_order categories specifying their order
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.categories = [:a, :b, :c, 1]
    #   dv.categories
    #   # => [:a, :b, :c, 1]
    def categories=(cat_with_order)
      assert_no_missing_category! cat_with_order
      validate_categories(cat_with_order)
      add_extra_categories(cat_with_order - categories)
      order_with cat_with_order
    end

    # Rename categories.
    # @note The order of categories after renaming is preserved but new categories
    #   are added at the end in the order. Also the base-category is reassigned
    #   to new value if it is renamed. A category cannot be renamed to a missing value (nil or NaN):
    #   use #replace_values to replace its values with one
    # @param [Hash] old_to_new a hash mapping categories whose name to be changed
    #   to their new names
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.rename_categories :a => :b
    #   dv
    #   # => #<DaruLite::Vector(5)>
    #   #   0   b
    #   #   1   1
    #   #   2   b
    #   #   3   1
    #   #   4   c
    def rename_categories(old_to_new)
      assert_no_missing_category! old_to_new.values
      recode_categories old_to_new
    end

    # Removes the unused categories
    # @note If base category is removed, then the first occuring category in the
    #   data is taken as base category. Order of the undeleted categories
    #   remains preserved.
    # @return [DaruLite::Vector] Makes changes in the vector itself i.e. deletes
    #   the unused categories and returns itself
    # @example
    #   dv = DaruLite::Vector.new [:one, :two, :one], type: :category,
    #     categories: [:three, :two, :one]
    #   dv.remove_unused_categories
    #   dv.categories
    #   # => [:two, :one]
    def remove_unused_categories
      old_categories = categories

      initialize_core_attributes to_a
      self.categories = old_categories & categories
      reset_base_category base_category
      self
    end

    # Sets the base category, which #contrast_code leaves out
    # @param [object] category the category, which cannot be a missing value (nil or NaN)
    def base_category=(category)
      raise ArgumentError, "A missing value (#{category.inspect}) cannot be the base category" if
        DaruLite.missing?(category)

      @base_category = category
    end

    # Returns the minimum category acording to the order specified.
    # @note This operation will only work if vector is ordered.
    #   To set the vector ordered do `vector.ordered = true`. Only the values present count, so missing
    #   values (nil and NaN) and the categories no value uses are skipped; nil when there is no value.
    # @return [object] the minimum category acording to the order
    # @example
    #   dv = DaruLite::Vector.new ['second', 'second', 'third', 'first'],
    #     categories: ['first', 'second', 'third']
    #   dv.min
    #   # => 'first'
    def min
      assert_ordered :min
      categories.find { |category| !@cat_hash[category].empty? }
    end

    # Returns the maximum category acording to the order specified.
    # @note This operation will only work if vector is ordered.
    #   To set the vector ordered do `vector.ordered = true`. Only the values present count, so missing
    #   values (nil and NaN) and the categories no value uses are skipped; nil when there is no value.
    # @return [object] the maximum category acording to the order
    # @example
    #   dv = DaruLite::Vector.new ['second', 'second', 'third', 'first'],
    #     categories: ['first', 'second', 'third']
    #   dv.max
    #   # => 'third'
    def max
      assert_ordered :max
      categories.reverse_each.find { |category| !@cat_hash[category].empty? }
    end

    # Sorts the vector in the order of its categories, whether it is ordered or not. The default categories
    # are in order of appearance: set them with #categories= to sort in another order.
    # @note Missing values (nil and NaN) come first, as they do in a non-category vector
    # @return [DaruLite::Vector] sorted vector
    # @example
    #   dv = DaruLite::Vector.new ['second', 'second', 'third', 'first'],
    #     categories: ['first', 'second', 'thrid'],
    #     type: :categories,
    #     ordered: true
    #   dv.sort!
    #   # => #<DaruLite::Vector(4)>
    #   #       3  first
    #   #       0 second
    #   #       1 second
    #   #       2  third
    def sort!
      missing, present = @cat_hash.partition { |category, _| DaruLite.missing?(category) }
      order = missing.flat_map(&:last).sort + present.flat_map(&:last)
      @index = @index.reorder(order)
      reorder_values!(order)
    end

    def sort
      dup.sort!
    end

    # Set coding scheme
    # @param [Symbol] scheme to set
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.coding_scheme = :deviation
    #   dv.coding_scheme
    #   # => :deviation
    def coding_scheme=(scheme)
      raise ArgumentError, "Unknown or unsupported coding scheme #{scheme}." unless
        CODING_SCHEMES.include? scheme

      @coding_scheme = scheme
    end

    CODING_SCHEMES = %i[dummy deviation helmert simple].freeze

    # Contrast code the vector acording to the coding scheme set.
    # @note To set the coding scheme use #coding_scheme=. A missing value (nil or NaN) is not a category
    #   of the coding: it has no variable, is never the base category, and its rows are coded 0.
    # @param [Hash] opts The options to pass for coding.
    # @option opts [TrueClass, FalseClass] :full (false) True if you want k variables
    #   for k categories, false if you want k-1 variables for k categories.
    # @return [DaruLite::DataFrame] dataframe containing all coded variables
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.contrast_code full: false
    #   # => #<DaruLite::DataFrame(5x2)>
    #   #         daru_1 daru_c
    #   #       0      0      0
    #   #       1      1      0
    #   #       2      0      0
    #   #       3      1      0
    #   #       4      0      1
    def contrast_code(opts = {})
      if opts[:user_defined]
        user_defined_coding(opts[:user_defined])
      else
        # TODO: Make various coding schemes code DRY
        send(:"#{coding_scheme}_coding", opts[:full] || false)
      end
    end

    # Two categorical vectors are equal if their index and corresponding values are same
    # return [true, false] true if two vectors are similar
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   other = DaruLite::Vector.new [:a, 1, :a, 1, :c],
    #     type: :category,
    #     index: 1..5
    #   dv == other
    #   # => false
    def ==(other)
      size == other.size &&
        to_a == other.to_a &&
        index == other.index
    end

    # Returns integer coding for categorical data in the order starting from 0.
    # For example if order is [:a, :b, :c], then :a, will be coded as 0, :b as 1 and :c as 2
    # @return [Array] integer coding of all values of vector
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c],
    #     type: :category,
    #     categories: [:a, :b, :c, 1]
    #   dv.to_ints
    #   # => [0, 1, 0, 1, 2]
    def to_ints
      @array
    end

    # Reorder the vector with given positions
    # @note Unlike #reindex! which takes index as input, it takes
    #   positions as an input to reorder the vector
    # @param [Array] order the order to reorder the vector with
    # @return reordered vector
    # @example
    #   dv = DaruLite::Vector.new [3, 2, 1], index: ['c', 'b', 'a'], type: :category
    #   dv.reorder! [2, 1, 0]
    #   # => #<DaruLite::Vector(3)>
    #   #   a   1
    #   #   b   2
    #   #   c   3
    def reorder!(order)
      raise ArgumentError, 'Invalid order specified' unless
        order.sort == size.times.to_a

      # TODO: Room for optimization
      old_data = to_a
      new_data = order.map { |i| old_data[i] }
      initialize_core_attributes new_data
      self
    end

    # Like #reorder!, which already leaves the index as is, but keeps the categories and their order,
    # which #reorder! rebuilds from the values: DataFrame#sort! must not change them. Moves the codes
    # and recomputes each category's positions instead of decoding and re-encoding every value.
    # @api private
    def reorder_values!(order)
      @array = @array.values_at(*order)
      keys = @cat_hash.keys
      @cat_hash = @cat_hash.transform_values { [] }
      @array.each_with_index { |code, position| @cat_hash[keys[code]] << position }
      self
    end

    # Sets new index for vector. Preserves index->value correspondence.
    # @note Unlike #reorder! which takes positions as input it takes
    #   index as an input to reorder the vector
    # @param [DaruLite::Index, DaruLite::MultiIndex, Array] idx new index to order with
    # @return [DaruLite::Vector] vector reindexed with new index
    # @example
    #   dv = DaruLite::Vector.new [3, 2, 1], index: ['c', 'b', 'a'], type: :category
    #   dv.reindex! ['a', 'b', 'c']
    #   # => #<DaruLite::Vector(3)>
    #   #   a   1
    #   #   b   2
    #   #   c   3
    def reindex!(idx)
      idx = DaruLite::Index.new idx unless idx.is_a? DaruLite::Index
      raise ArgumentError, 'Invalid index specified' unless
        idx.to_a.sort == index.to_a.sort

      old_categories = categories
      data = idx.map { |i| self[i] }
      initialize_core_attributes data
      self.categories = old_categories
      self.index = idx
      self
    end

    {
      eq: :==,
      not_eq: :!=
    }.each do |method, operator|
      define_method(method) do |other|
        mod = DaruLite::Core::Query
        if other.is_a?(DaruLite::Vector)
          mod.apply_vector_operator operator, to_ints, other.to_ints
        else
          mod.apply_scalar_operator operator, @array, int_from_cat(other)
        end
      end
    end

    # Order comparisons follow the order of the categories. A missing value (nil or NaN), on either side,
    # is neither less nor more than anything: its comparisons are false.
    {
      lt: :<,
      lteq: :<=,
      mt: :>,
      mteq: :>=
    }.each do |method, operator|
      define_method(method) do |other|
        others =
          if other.is_a?(DaruLite::Vector)
            raise SizeError, "Cannot compare vectors of sizes #{size} and #{other.size}" if other.size != size

            other.non_missing_codes
          else
            Array.new(size, comparable_code(other))
          end
        DaruLite::Core::Query::BoolArray.new(
          non_missing_codes.zip(others).map do |code, other_code|
            !code.nil? && !other_code.nil? && code.send(operator, other_code)
          end
        )
      end
    end
    alias gt mt
    alias gteq mteq

    # Gives the summary of data using following parameters
    # - size: size of the data
    # - categories: total number of categories
    # - max_freq: Max no of times a category occurs
    # - max_category: The category which occurs max no of times
    # - min_freq: Min no of times a category occurs
    # - min_category: The category which occurs min no of times
    # @return [DaruLite::Vector] Vector with index as following parameters
    #   and values as values to these parameters
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.describe
    #   # => #<DaruLite::Vector(6)>
    #   #         size            5
    #   #   categories            3
    #   #     max_freq            2
    #   # max_category            a
    #   #     min_freq            1
    #   # min_category            c
    def describe
      counts = categories.zip(category_counts)
      DaruLite::Vector.new(
        size: size,
        categories: counts.size,
        max_freq: counts.map(&:last).max,
        max_category: counts.max_by(&:last)&.first,
        min_freq: counts.map(&:last).min,
        min_category: counts.min_by(&:last)&.first
      )
    end

    # Does nothing since its already of type category.
    # @return [DaruLite::Vector] categorical vector
    def to_category
      self
    end

    # Converts a category type vector to non category type vector
    # @return [DaruLite::Vector] non category type vector
    def to_non_category
      DaruLite::Vector.new to_a, name: name, index: index
    end

    # Sets index of the vector
    # @param [DaruLite::Index, DaruLite::MultiIndex, DaruLite::CategoricalIndex, Array, Range]
    #   idx new index to assign to vector
    # @return [DaruLite::Index, DaruLite::CategoricalIndex, DaruLite::MultiIndex] the index assigned
    # @example
    #   dv = DaruLite::Vector.new [1, 2, 3], type: :category
    #   dv.index = 'a'..'c'
    #   dv
    #   # => #<DaruLite::Vector(3)>
    #   #   a   1
    #   #   b   2
    #   #   c   3
    def index=(idx)
      @index = coerce_index idx
    end

    # Check if any one of mentioned values occur in the vector
    # @param [Array] values to check for
    # @return [true, false] returns true if any one of specified values
    #   occur in the vector
    # @example
    #   dv = DaruLite::Vector.new [1, 2, 3, 4, nil]
    #   dv.include_values? nil, Float::NAN
    #   # => true
    def include_values?(*values)
      values.any? { |v| @cat_hash.include?(v) && !@cat_hash[v].empty? }
    end

    # Return a vector with specified values removed
    # @param [Array] values to reject from resultant vector
    # @return [DaruLite::Vector] vector with specified values removed
    # @example
    #   dv = DaruLite::Vector.new [1, 2, nil, Float::NAN], type: :category
    #   dv.reject_values nil, Float::NAN
    #   # => #<DaruLite::Vector(2)>
    #   #   0   1
    #   #   1   2
    def reject_values(*values)
      super.remove_unused_categories
    end

    # Count the number of values specified
    # @param [Array] values to count for
    # @return [Integer] the number of times the values mentioned occurs
    # @example
    #   dv = DaruLite::Vector.new [1, 2, 1, 2, 3, 4, nil, nil]
    #   dv.count_values nil
    #   # => 2
    def count_values(*values)
      values.filter_map { |v| @cat_hash[v].size if @cat_hash.include? v }
            .sum
    end

    # Replaces specified values with a new value
    # @param [Array] old_values array of values to replace
    # @param [object] new_value new value to replace with
    # @note It performs the replace in place.
    # @return [DaruLite::Vector] Same vector itself with values
    #   replaced with new value
    # @example
    #   dv = DaruLite::Vector.new [1, 2, :a, :b]
    #   dv.replace_values [:a, :b], nil
    #   dv
    #   # =>
    #   # #<DaruLite::Vector:19903200 @name = nil @metadata = {} @size = 4 >
    #   #     nil
    #   #   0   1
    #   #   1   2
    #   #   2 nil
    #   #   3 nil
    def replace_values(old_values, new_value)
      old_values = [old_values] unless old_values.is_a? Array
      rename_hash = old_values.to_h { |v| [v, new_value] }
      recode_categories rename_hash
    end

    def positions(*values)
      values &= @cat_hash.keys
      values.flat_map { |v| @cat_hash[v] }.sort
    end

    # Raises ArgumentError unless every value is a category or a missing value, the values that
    # #[]=, #set_at and #apply_where take
    # @api private
    def assert_categories!(values)
      unknown = values.uniq.reject { |value| DaruLite.missing?(value) } - categories
      return if unknown.empty?

      raise ArgumentError, "Cannot set a value that is not a category (#{unknown.map(&:inspect).join(', ')}): " \
                           'add it with #add_category first'
    end

    # Each value's position among the categories that are not missing, nil for a missing value: what
    # contrast coding and DataFrame#sort compare
    # @api private
    def non_missing_codes
      ranks = non_missing_ranks
      @array.map { |code| ranks[code] }
    end

    private

    # Works like #[]= for an existing label; appends the value, as a new category if needed, for a new one.
    # It is there only to be accessed by DaruLite::DataFrame and not meant for user.
    def set(indexes, val)
      if @index.valid?(*indexes)
        self[*indexes] = val
      else
        new_index = @index.add(*indexes)
        (new_index.size - @index.size).times { append_value val }
        @index = new_index
      end
    end

    def append_value(value)
      @cat_hash[value] ||= []
      @cat_hash[value] << size
      @array << int_from_cat(value)
    end

    # For each category code, its position among the categories that are not missing, nil for a missing one
    def non_missing_ranks
      rank = -1
      @cat_hash.keys.map { |category| DaruLite.missing?(category) ? nil : rank += 1 }
    end

    # The position of +category+ among the categories that are not missing, as #non_missing_codes gives it
    def comparable_code(category)
      code = int_from_cat(category)
      rank = non_missing_ranks[code] if code
      raise ArgumentError, "Cannot compare with a value that is not a category: #{category.inspect}" if rank.nil?

      rank
    end

    # Keeps +category+ as the base category, unless it is missing or no longer a category: then the first
    # category takes its place
    def reset_base_category(category)
      @base_category =
        if DaruLite.missing?(category) || !categories.include?(category)
          categories.first
        else
          category
        end
    end

    # Maps the values as +old_to_new+ says, keeping the order of the categories and adding the new ones after
    def recode_categories(old_to_new)
      old_categories = categories
      data = to_a.map do |cat|
        old_to_new.include?(cat) ? old_to_new[cat] : cat
      end

      initialize_core_attributes data
      self.categories = (old_categories - old_to_new.keys) | old_to_new.values.reject { |cat| DaruLite.missing?(cat) }
      reset_base_category old_to_new[base_category] if old_to_new.include? base_category
      self
    end

    # The number of values of each category, in the order of #categories
    def category_counts
      categories.map { |category| @cat_hash[category].size }
    end

    def assert_no_missing_category!(new_categories)
      missing = new_categories.select { |category| DaruLite.missing?(category) }
      return if missing.empty?

      raise ArgumentError, "A missing value (#{missing.first.inspect}) cannot be a category"
    end

    def validate_categories(input_categories)
      raise ArgumentError, 'Input categories and speculated categories mismatch' unless
        (categories - input_categories).empty?
    end

    def add_extra_categories(extra_categories)
      extra_categories.each { |cat| @cat_hash[cat] = [] }
    end

    def initialize_core_attributes(data)
      # Create a hash to map each category to positional indexes
      categories = data.each_with_index.group_by(&:first)
      @cat_hash = categories.transform_values { |group| group.map(&:last) }

      # Map each category to a unique integer for effective storage in @array
      map_cat_int = categories.keys.each_with_index.to_h

      # To link every instance to its category,
      # it stores integer for every instance representing its category
      @array = map_cat_int.values_at(*data)
    end

    def category_from_position(position)
      cat_from_int @array[position]
    end

    def assert_ordered(operation)
      # TODO: Change ArgumentError to something more expressive
      return if ordered?

      raise ArgumentError, "Can not apply #{operation} when vector is unordered. " \
                           'To make the categorical data ordered, use #ordered = true'
    end

    def dummy_coding(full)
      coded = categories
      coded.delete(base_category) unless full

      df = coded.map do |category|
        dummy_code @cat_hash[category]
      end

      DaruLite::DataFrame.new df,
                              index: @index,
                              order: create_names(coded)
    end

    def dummy_code(positions)
      code = Array.new(size, 0)
      positions.each { |pos| code[pos] = 1 }
      code
    end

    def simple_coding(full)
      coded = categories
      n = coded.size.to_f
      coded.delete(base_category) unless full
      # A missing value's rows are coded 0, the others -1/n but in their own category's column
      base_code = non_missing_codes.map { |code| code.nil? ? 0 : -1 / n }

      df = coded.map do |category|
        simple_code base_code, n, @cat_hash[category]
      end

      DaruLite::DataFrame.new df,
                              index: @index,
                              order: create_names(coded)
    end

    def simple_code(base_code, n, positions)
      code = base_code.dup
      positions.each { |pos| code[pos] = (n - 1) / n }
      code
    end

    def helmert_coding(*)
      coded = categories[0..-2]
      codes = non_missing_codes

      df = coded.each_index.map do |index|
        helmert_code codes, (coded.size + 1 - index).to_f, index
      end

      DaruLite::DataFrame.new df,
                              index: @index,
                              order: create_names(coded)
    end

    def helmert_code(codes, n, index)
      codes.map do |cat_index|
        next 0 if cat_index.nil? || cat_index < index

        cat_index == index ? (n - 1) / n : -1 / n
      end
    end

    def deviation_coding(*)
      coded = categories[0..-2]
      codes = non_missing_codes

      df = coded.each_index.map do |index|
        deviation_code codes, index, coded.size
      end

      DaruLite::DataFrame.new df,
                              index: @index,
                              order: create_names(coded)
    end

    def deviation_code(codes, index, last)
      codes.map do |cat_index|
        case cat_index
        when index then 1
        when last  then -1
        else 0
        end
      end
    end

    def user_defined_coding(df)
      DaruLite::DataFrame.rows Array.new(size) { |pos| df.row[at(pos)].to_a },
                               index: @index,
                               order: df.vectors.to_a
    end

    def create_names(categories)
      categories.map do |cat|
        name.is_a?(Symbol) ? :"#{name}_#{cat}" : "#{name}_#{cat}"
      end
    end

    def coerce_index(index)
      index =
        case index
        when DaruLite::MultiIndex, DaruLite::CategoricalIndex, DaruLite::Index
          index
        when nil
          DaruLite::Index.new size
        when Range
          DaruLite::Index.new index.to_a
        when Array
          DaruLite::Index.new index
        else
          raise ArgumentError, "Unregnized index type #{index.class}"
        end
      validate_index index
      index
    end

    def validate_index(index)
      # Change to SizeError
      return unless size != index.size

      raise ArgumentError, "Size of index (#{index.size}) does not matches" \
                           "size of vector (#{size})"
    end

    def modify_category_at(pos, category)
      unless @cat_hash.key?(category)
        assert_categories! [category]
        @cat_hash[category] = []
      end
      old_category = category_from_position pos
      @array[pos] = int_from_cat category
      @cat_hash[old_category].delete pos
      # Keep each category's positions in order: #index_of, #uniq and #sort! rely on it
      positions = @cat_hash[category]
      positions.insert(positions.bsearch_index { |other| other > pos } || positions.size, pos)
    end

    # Missing values, which are no categories, keep their positions after the categories
    def order_with(new)
      raise ArgumentError, 'The contents of new and old order must be the same.' if new.to_set != categories.to_set

      missing = @cat_hash.select { |cat, _| DaruLite.missing?(cat) }
      @cat_hash = new.to_h { |cat| [cat, @cat_hash[cat]] }.merge(missing)

      map_cat_int = @cat_hash.keys.each_with_index.to_a.to_h
      @array = Array.new(size)
      @cat_hash.map do |cat, positions|
        positions.each { |pos| @array[pos] = map_cat_int[cat] }
      end
    end

    def cat_from_int(int)
      @cat_hash.keys[int]
    end

    def int_from_cat(cat)
      @cat_hash.keys.index cat
    end
  end
end
