module DaruLite
  # A vector of categorical data: each value is stored as the integer code of its category. Build one with
  # DaruLite::Vector.new(data, type: :category) or Vector#to_category.
  class CategoryVector < Vector # rubocop:disable Metrics/ClassLength
    include Categorical

    UNDEFINED = Object.new.freeze

    attr_reader :base_category, :coding_scheme

    # Creates a vector of categorical data. DaruLite::Vector.new(data, type: :category, ...) calls it too.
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
    #   # => #<DaruLite::CategoryVector(5):category>
    #   #   0   a
    #   #   1   1
    #   #   2   a
    #   #   3   1
    #   #   4   c
    def initialize(data, opts = {}) # rubocop:disable Lint/MissingSuper
      deprecated_constructor_dtype!(opts[:dtype])
      index, data = parse_source(data, opts)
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
      @index = coerce_index index
    end

    # Returns the index label of the first value equal to +element+
    # @param [object] element the value to look for
    # @return [object, nil] the label, or nil when no value equals +element+
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a], type: :category, index: [:x, :y, :z]
    #   dv.index_of :a
    #   # => :x
    def index_of(element)
      @index.key(positions_of(element).first)
    end

    # Returns the first occurrence of each value, with its label, keeping the categories
    # @return [DaruLite::Vector] category vector of the unique values, in order of appearance
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a], type: :category
    #   dv.uniq.to_a
    #   # => [:a, 1]
    def uniq
      positions = @cat_hash.values.filter_map(&:first).sort
      at_positions positions, @index.reorder(positions)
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

      @index = index_with_label_appended(index)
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
      # #reorder keeps the index's class and name: a plain Index would merge the labels a CategoricalIndex repeats
      @index = @index.reorder(kept)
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

    # Returns frequency of given category, or with a block the number of values for which it is true
    # @param [object] category given category whose count has to be founded
    # @return count/frequency of given category
    # @example
    #   dv = DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category
    #   dv.count :a
    #   # => 2
    #   dv.count
    #   # => 5
    def count(category = UNDEFINED, &)
      return to_a.count(&) if block_given?
      return @cat_hash.values.sum(&:size) if category == UNDEFINED # count all
      # A missing value is no category, but counting it still works, as #count_values does
      raise ArgumentError, "Invalid category #{category}" unless
        categories.include?(category) || DaruLite.missing?(category)

      positions_of(category).size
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

      at_positions positions, @index.subset(*indexes)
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
      positions = @index.normalize_positions(*positions)
      return category_from_position(positions) if positions.is_a? Integer

      at_positions positions, @index.reorder(positions)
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
      set_located(@index.pos(*indexes), val)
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
      @index.normalize_position_list(positions).each { |pos| modify_category_at pos, val }
      self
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
    attr_writer :ordered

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

    # Reorder the vector with given positions, moving the index with the values. The categories stay as
    # they are.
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
      raise ArgumentError, 'Invalid order specified' unless order.sort == size.times.to_a

      super
    end

    # Like #reorder!, but leaves the index as is, for DataFrame#sort!. Moves the codes and recomputes
    # each category's positions instead of decoding and re-encoding every value. The order may leave
    # positions out, which drops their values and keeps every category, and a position past the end
    # gives a missing value, as Array#values_at does.
    # @api private
    def reorder_values!(order)
      @array = @array.values_at(*order)
      keys = @cat_hash.keys
      if @array.include?(nil)
        keys |= [nil]
        missing = keys.index(nil)
        @array.map! { |code| code || missing }
      end
      @cat_hash = keys.to_h { |key| [key, []] }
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
        if other.is_a?(DaruLite::Vector)
          raise SizeError, "Cannot compare vectors of sizes #{size} and #{other.size}" if other.size != size

          # By value: the codes of two vectors refer to their own category lists
          equal = to_a.zip(other.to_a).map do |value, other_value|
            !DaruLite.missing?(value) && !DaruLite.missing?(other_value) && value == other_value
          end
        else
          # No value equals a missing one, a missing value included
          code = int_from_cat(other) unless DaruLite.missing?(other)
          equal = @array.map { |value_code| !code.nil? && value_code == code }
        end
        DaruLite::Core::Query::BoolArray.new(operator == :== ? equal : equal.map(&:!))
      end
    end

    # Order comparisons follow the order of this vector's categories, against a value or every value of
    # another vector of the same size. A missing value (nil or NaN) held by either vector is neither less nor
    # more than anything: its comparisons are false. Comparing with a missing value or a value that is not
    # one of the categories raises ArgumentError.
    {
      lt: :<,
      lteq: :<=,
      mt: :>,
      mteq: :>=
    }.each do |method, operator|
      define_method(method) do |other|
        ranks = category_ranks
        others =
          if other.is_a?(DaruLite::Vector)
            raise SizeError, "Cannot compare vectors of sizes #{size} and #{other.size}" if other.size != size

            # Ranked by this vector's categories, not the other's
            other.to_a.map { |value| DaruLite.missing?(value) ? nil : comparable_code(value, ranks) }
          else
            Array.new(size, comparable_code(other, ranks))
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
    alias < lt
    alias <= lteq
    alias > mt
    alias >= mteq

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
      values.any? { |v| positions_of(v).any? }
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
      values.map { |v| canonical_value(v) }.uniq.sum { |v| positions_of(v).size }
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
      values.map { |v| canonical_value(v) }.uniq.flat_map { |v| positions_of(v) }.sort
    end

    # @return [Symbol] always +:category+
    def type
      :category
    end

    # @return [true]
    def category?
      true
    end

    # @return [Array] the values, decoded into a new Array: changing it leaves the vector as it is
    def data
      to_a
    end

    # Maps every category, used or not, through the block, in place. The categories keep their order,
    # categories mapped to the same value merge, and the base category follows its mapping. Missing values
    # (nil and NaN), which are no categories, stay as they are; a category mapped to one becomes missing, as
    # with #replace_values.
    # @return [DaruLite::CategoryVector] the vector itself
    # @example
    #   dv = DaruLite::Vector.new [:a, :b, :a], type: :category
    #   dv.map! { |value| value.to_s.upcase }
    #   dv.categories
    #   # => ["A", "B"]
    def map!(&block)
      return to_enum(:map!) unless block

      recode_categories(categories.to_h { |category| [category, yield(category)] })
    end

    # Fills each missing value (nil or NaN) with the closest earlier value that is not missing, or the closest
    # later one when +direction+ is +:backward+. A missing value with no such value stays missing.
    # @return [DaruLite::CategoryVector] the vector itself
    def rolling_fillna!(direction = :forward)
      positions = (0...size).to_a
      positions.reverse! unless direction == :forward
      last_valid = nil
      positions.each do |position|
        value = category_from_position(position)
        if !DaruLite.missing?(value)
          last_valid = value
        elsif !last_valid.nil?
          modify_category_at(position, last_valid)
        end
      end
      self
    end

    # Values sorted in the order of the categories, as #sort sorts them, or by the block
    # @return [Array] the sorted values
    def sorted_data(&)
      block_given? ? to_a.sort(&) : sort.to_a
    end

    # The minimum and maximum categories, as #min and #max give them, so the vector must be ordered. With a
    # block, compares the values with it instead, like a non-category vector.
    # @return [Array] the minimum and the maximum
    def minmax(&)
      return to_non_category.minmax(&) if block_given?

      [min, max]
    end

    # Ranks the values by the order of the categories, whether the vector is ordered or not; tied values get
    # the mean of their ranks and missing values (nil and NaN) none
    # @return [DaruLite::Vector] the ranks, with the same index and name
    def ranked
      before = 0
      ranks = categories.to_h do |category|
        count = @cat_hash[category].size
        rank = ((before + 1) + (before + count)).quo(2)
        before += count
        [category, rank]
      end
      DaruLite::Vector.new(to_a.map { |value| ranks[value] }, index: @index, name: @name)
    end

    # The label of the value with the last category, in the order of the categories, whether the vector is
    # ordered or not; missing values (nil and NaN) are skipped. With a block, compares the values with it
    # instead, like a non-category vector.
    # @param size [Integer] returns the labels of that many values, in descending order
    def index_of_max(size = nil, &)
      return to_non_category.index_of_max(size, &) if block_given?

      labels_in_category_order(size, descending: true)
    end

    # The label of the value with the first category: see #index_of_max
    def index_of_min(size = nil, &)
      return to_non_category.index_of_min(size, &) if block_given?

      labels_in_category_order(size, descending: false)
    end

    # The value #index_of_max finds, by category order whether the vector is ordered or not, labelled with its
    # index label; nil, labelled like a non-category vector does, when every value is missing
    # @return [DaruLite::Vector] a vector of that one value
    def max_index
      position = positions_in_category_order(descending: true).first
      return DaruLite::Vector.new({ index_of(nil) => nil }, name: @name) if position.nil?

      DaruLite::Vector.new({ @index.key(position) => category_from_position(position) }, name: @name)
    end

    # The number of values of each category, as #frequencies gives it: categories no value uses count 0
    # and missing values (nil and NaN) are left out
    # @return [DaruLite::Vector] the counts, indexed by the categories
    def value_counts
      frequencies
    end

    # The most frequent categories among the values present, missing values (nil and NaN) left out
    # @return [object, DaruLite::Vector, nil] the category, a vector of them when several tie, or nil when
    #   every value is missing
    def mode
      counts = categories.zip(category_counts).reject { |_, count| count.zero? }
      top = counts.map(&:last).max
      modes = counts.select { |_, count| count == top }.map(&:first)
      modes.size > 1 ? DaruLite::Vector.new(modes) : modes.first
    end

    # The share of each category among the values that are not missing, as #frequencies(:fraction) gives it
    # @return [Hash] the share of each category, 0 for one no value uses and for every one when all the values
    #   are missing
    def proportions
      frequencies(:fraction).to_h.transform_values { |share| share.nan? ? 0.0 : share }
    end

    # The rolling count of values that are not missing, as for a non-category vector
    def rolling_count(n = 10)
      to_non_category.rolling_count(n)
    end

    # The methods of a numeric vector, which make no sense for categories: they raise TypeError.
    # Convert the vector with #to_non_category first to use them on its values.
    UNSUPPORTED_METHODS = %i[
      + - * / % ** abs add exp round sqrt
      mean sum product range median mad median_absolute_deviation coefficient_of_variation cov
      standard_error se sum_of_squared_deviation
      variance variance_sample variance_population covariance covariance_sample covariance_population
      sum_of_squares ss standard_deviation_sample standard_deviation_population sd sds sdp std
      skew kurtosis average_deviation_population adp
      percentile percentil
      center standardize dichotomize box_cox_transformation
      vector_centered_compute vector_standardized_compute vector_percentile
      cumsum diff percent_change ema emv emsd macd acf acvf
      rolling rolling_mean rolling_median rolling_max rolling_min rolling_sum rolling_std rolling_variance
      cut numeric_summary object_summary
    ].freeze

    UNSUPPORTED_METHODS.each do |method|
      define_method(method) do |*|
        raise TypeError, "Vector##{method} is not supported on a category vector: " \
                         'convert it with #to_non_category first'
      end
    end

    # The codes, the categories and their settings: what Marshal stores and #at_positions copies
    STATE_VARIABLES = %i[@cat_hash @array @index @name @ordered @base_category @coding_scheme].freeze
    private_constant :STATE_VARIABLES

    def _dump(*) # :nodoc:
      Marshal.dump(STATE_VARIABLES.map { |variable| instance_variable_get(variable) })
    end

    def self._load(data) # :nodoc:
      allocate.tap do |vector|
        STATE_VARIABLES.zip(Marshal.load(data)) { |variable, value| vector.instance_variable_set(variable, value) }
        vector.send(:canonicalize_nan_key!)
      end
    end

    # A category vector holding +values+ with +index+, with this vector's name, categories, their order,
    # base category and coding scheme. Missing values (nil or NaN) are stored, as they are no categories.
    # @raise [ArgumentError] when a value is neither a category nor a missing value
    # @api private
    def build_like(values, index, name: @name)
      assert_categories!(values)
      CategoryVector.new(values, index: index, name: name, categories: categories, ordered: @ordered)
                    .inherit_coding(self)
    end

    # A vector like this one, of the values at +positions+, labelled with +index+. Copies the codes instead
    # of decoding and re-encoding the values.
    # @api private
    def at_positions(positions, index)
      vector = self.class.allocate
      STATE_VARIABLES.each { |variable| vector.instance_variable_set(variable, instance_variable_get(variable)) }
      vector.reorder_values!(positions.to_a)
      vector.index = index
      vector
    end

    # @api private
    def value_at(position)
      category_from_position(position)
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

    protected

    def inherit_coding(source)
      @base_category = source.base_category
      @coding_scheme = source.coding_scheme
      self
    end

    private

    # The labels of the values that are not missing, sorted by category order then position, the first
    # +size+ of them, or the first one when +size+ is nil
    def labels_in_category_order(size, descending:)
      labels = positions_in_category_order(descending:).first(size || 1).map { |position| @index.key(position) }
      size ? labels : labels.first
    end

    # The positions of the values that are not missing, sorted by category order then position
    def positions_in_category_order(descending:)
      ordered = descending ? categories.reverse : categories
      ordered.flat_map { |category| @cat_hash[category] }
    end

    # Helper method for []=.
    # Assigns +val+ at what Index#pos gave for the labels: one position, or several.
    # DaruLite::DataFrame calls it too, with the positions of a row it looked up once for all its vectors.
    def set_located(positions, val)
      if positions.is_a? Numeric
        modify_category_at positions, val
      else
        positions.each { |pos| modify_category_at pos, val }
      end
    end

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

    # Marshal loads a NaN as a new Float, which the lookups by Float::NAN miss
    def canonicalize_nan_key!
      @cat_hash = @cat_hash.transform_keys { |category| canonical_value(category) }
    end

    def append_value(value)
      value = canonical_value(value)
      @cat_hash[value] ||= []
      @cat_hash[value] << size
      @array << int_from_cat(value)
    end

    # For each category code, its position among the categories that are not missing, nil for a missing one
    def non_missing_ranks
      rank = -1
      @cat_hash.keys.map { |category| DaruLite.missing?(category) ? nil : rank += 1 }
    end

    # Each category that is not missing, mapped to its position among them, as #non_missing_codes gives it
    def category_ranks
      categories.reject { |category| DaruLite.missing?(category) }.each_with_index.to_h
    end

    # The position of +category+ among the categories that are not missing, as #non_missing_codes gives it
    def comparable_code(category, ranks = category_ranks)
      # The Hash matches with eql?: fall back to ==, so that 2.0 finds the category 2
      ranks.fetch(category) do
        ranks.find { |known, _| known == category }&.last or
          raise ArgumentError, "Cannot compare with a value that is not a category: #{category.inspect}"
      end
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
      old_to_new = old_to_new.to_h { |old, new| [canonical_value(old), new] }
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

    def assert_ordered(operation)
      # TODO: Change ArgumentError to something more expressive
      return if ordered?

      raise ArgumentError, "Can not apply #{operation} when vector is unordered. " \
                           'To make the categorical data ordered, use #ordered = true'
    end

    def dummy_coding(full)
      coded_frame(coded_categories(full)) { |category, _code| dummy_code @cat_hash[category] }
    end

    def dummy_code(positions)
      code = Array.new(size, 0)
      positions.each { |pos| code[pos] = 1 }
      code
    end

    def simple_coding(full)
      n = categories.size.to_f
      # A missing value's rows are coded 0, the others -1/n but in their own category's column
      base_code = non_missing_codes.map { |code| code.nil? ? 0 : -1 / n }
      coded_frame(coded_categories(full)) { |category, _code| simple_code base_code, n, @cat_hash[category] }
    end

    def simple_code(base_code, n, positions)
      code = base_code.dup
      positions.each { |pos| code[pos] = (n - 1) / n }
      code
    end

    def helmert_coding(*)
      n = categories.size
      codes = non_missing_codes
      coded_frame(categories[0..-2]) { |_category, code| helmert_code codes, (n - code).to_f, code }
    end

    def helmert_code(codes, n, index)
      codes.map do |cat_index|
        next 0 if cat_index.nil? || cat_index < index

        cat_index == index ? (n - 1) / n : -1 / n
      end
    end

    def deviation_coding(*)
      last = categories.size - 1
      codes = non_missing_codes
      coded_frame(categories[0..-2]) { |_category, code| deviation_code codes, code, last }
    end

    def coded_categories(full)
      categories.tap { |list| list.delete(base_category) unless full }
    end

    # One column per category in coded, named after it and filled by the block, which receives
    # the category and its position in coded (its #non_missing_codes value when coded starts at the first
    # category)
    def coded_frame(coded, &)
      DaruLite::DataFrame.new coded.each_with_index.map(&),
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
      category = canonical_value(category)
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
  end
end
