module DaruLite
  class DataFrame
    module Sortable
      # Reorder the vectors in a dataframe
      # @param [Array] order_array new order of the vectors
      # @example
      #   df = DaruLite::DataFrame({
      #     a: [1, 2, 3],
      #     b: [4, 5, 6]
      #   }, order: [:a, :b])
      #   df.order = [:b, :a]
      #   df
      #   # => #<DaruLite::DataFrame(3x2)>
      #   #       b   a
      #   #   0   4   1
      #   #   1   5   2
      #   #   2   6   3
      def order=(order_array)
        raise ArgumentError, 'Invalid order' unless order_array.tally == vectors.to_a.tally

        initialize(to_h, order: order_array)
      end

      # Returns a dataframe whose rows are those found at +positions+, in that
      # order. Only the values move: the index keeps its original order. Use
      # #row_at to move the index labels along with their rows.
      #
      # @param positions [Array<Integer>] every row position, once, in the wanted order
      # @return [DaruLite::DataFrame]
      # @example
      #   df = DaruLite::DataFrame.new({ a: [1, 2, 3], b: %w[x y z] })
      #   df.reorder_rows([2, 0, 1])
      #   # => #<DaruLite::DataFrame(3x2)>
      #   #       a   b
      #   #   0   3   z
      #   #   1   1   x
      #   #   2   2   y
      def reorder_rows(positions)
        raise NotImplementedError, 'Cannot reorder rows under a CategoricalIndex' if index.is_a?(CategoricalIndex)
        raise ArgumentError, 'Invalid order' unless positions.sort == (0...nrows).to_a

        dup.tap do |reordered|
          reordered.data.each { |vector| vector.reorder_values!(positions) }
        end
      end

      # Return the dataframe with rotate vectors positions, the vector at position count is now
      # the first vector of the dataframe.
      # If only one vector in the dataframe, the dataframe is return without any change.
      # @param count => Integer, the vector at position count will be the first vector of the dataframe.
      # @example
      #   df = DaruLite::DataFrame({
      #     a: [1, 2, 3],
      #     b: [4, 5, 6],
      #     total: [5, 7, 9],
      #   })
      #   df.rotate_vectors(-1)
      #   df
      #   # => #<DaruLite::DataFrame(3x3)>
      #   #       total b   a
      #   #   0   5     4   1
      #   #   1   7     5   2
      #   #   2   9     6   3
      def rotate_vectors(count = -1)
        return self unless vectors.size > 1

        self.order = vectors.to_a.rotate(count)
        self
      end

      # Sorts a dataframe (ascending/descending) in the given pripority sequence of
      # vectors, with or without a block.
      #
      # @param vector_order [Array] The order of vector names in which the DataFrame
      #   should be sorted.
      # @param opts [Hash] opts The options to sort with.
      # @option opts [TrueClass,FalseClass,Array] :ascending (true) Sort in ascending
      #   or descending order. Specify Array corresponding to *order* for multiple
      #   sort orders.
      # @option opts [Hash] :by (lambda{|a| a }) Specify attributes of objects to
      #   to be used for sorting, for each vector name in *order* as a hash of
      #   vector name and lambda expressions. In case a lambda for a vector is not
      #   specified, the default will be used.
      # @option opts [TrueClass,FalseClass,Array] :handle_nils (false) Handle nils
      #   automatically or not when a block is provided.
      #   If set to True, nils will appear at top after sorting.
      #
      # @example Sort a dataframe with a vector sequence.
      #
      #
      #   df = DaruLite::DataFrame.new({a: [1,2,1,2,3], b: [5,4,3,2,1]})
      #
      #   df.sort [:a, :b]
      #   # =>
      #   # <DaruLite::DataFrame:30604000 @name = d6a9294e-2c09-418f-b646-aa9244653444 @size = 5>
      #   #                   a          b
      #   #        2          1          3
      #   #        0          1          5
      #   #        3          2          2
      #   #        1          2          4
      #   #        4          3          1
      #
      # @example Sort a dataframe without a block. Here nils will be handled automatically.
      #
      #   df = DaruLite::DataFrame.new({a: [-3,nil,-1,nil,5], b: [4,3,2,1,4]})
      #
      #   df.sort([:a])
      #   # =>
      #   # <DaruLite::DataFrame:14810920 @name = c07fb5c7-2201-458d-b679-6a1f7ebfe49f @size = 5>
      #   #                    a          b
      #   #         1        nil          3
      #   #         3        nil          1
      #   #         0         -3          4
      #   #         2         -1          2
      #   #         4          5          4
      #
      # @example Sort a dataframe with a block with nils handled automatically.
      #
      #   df = DaruLite::DataFrame.new({a: [nil,-1,1,nil,-1,1], b: ['aaa','aa',nil,'baaa','x',nil] })
      #
      #   df.sort [:b], by: {b: lambda { |a| a.length } }
      #   # NoMethodError: undefined method `length' for nil:NilClass
      #   # from (pry):8:in `block in __pry__'
      #
      #   df.sort [:b], by: {b: lambda { |a| a.length } }, handle_nils: true
      #
      #   # =>
      #   # <DaruLite::DataFrame:28469540 @name = 5f986508-556f-468b-be0c-88cc3534445c @size = 6>
      #   #                    a          b
      #   #         2          1        nil
      #   #         5          1        nil
      #   #         4         -1          x
      #   #         1         -1         aa
      #   #         0        nil        aaa
      #   #         3        nil       baaa
      #
      # @example Sort a dataframe with a block with nils handled manually.
      #
      #   df = DaruLite::DataFrame.new({a: [nil,-1,1,nil,-1,1], b: ['aaa','aa',nil,'baaa','x',nil] })
      #
      #   # To print nils at the bottom one can use lambda { |a| (a.nil?)[1]:[0,a.length] }
      #   df.sort [:b], by: {b: lambda { |a| (a.nil?)?[1]:[0,a.length] } }, handle_nils: true
      #
      #   # =>
      #   #<DaruLite::DataFrame:22214180 @name = cd7703c7-1dca-4560-840b-5ea51a852ef9 @size = 6>
      #   #                 a          b
      #   #      4         -1          x
      #   #      1         -1         aa
      #   #      0        nil        aaa
      #   #      3        nil       baaa
      #   #      2          1        nil
      #   #      5          1        nil

      def sort!(vector_order, opts = {})
        raise ArgumentError, 'Required atleast one vector name' if vector_order.empty?

        # To enable sorting with categorical data,
        # map categories to integers preserving their order
        old = convert_categorical_vectors vector_order
        order = sort_positions vector_order, opts

        # To reverse map mapping of categorical data to integers
        restore_categorical_vectors old

        reorder_rows_in_place!(order)
      end

      # Non-destructive version of #sort!
      def sort(vector_order, opts = {})
        dup.sort! vector_order, opts
      end

      private

      # Keeps the rows at positions, in that order, moving each vector's values in place; the index is
      # reordered once and assigned to every vector. A category vector keeps its categories.
      def reorder_rows_in_place!(positions)
        @data.each { |vector| vector.reorder_values!(positions) }
        self.index = @index.reorder(positions)
        self
      end

      def convert_categorical_vectors(names)
        names.filter_map do |n|
          position = vector_position(n)
          vector = @data[position]
          next unless vector.category?

          old = [position, vector]
          # Missing values sort as nil, like in a non-category vector, whatever their category's position
          @data[position] = DaruLite::Vector.new(vector.non_missing_codes)
          old
        end
      end

      def restore_categorical_vectors(old)
        old.each { |position, vector| @data[position] = vector }
      end

      # Wraps a value so that it compares in reverse, for a descending vector
      DescendingKey = Struct.new(:value) do
        def <=>(other)
          other.value <=> value
        end
      end
      private_constant :DescendingKey

      # Returns the row positions in sorted order. Every row's key is built once, then compared as an
      # Array: one or two entries per sort vector, then the row position, so that ties keep their order.
      def sort_positions(vector_order, opts)
        ascending   = sort_coerce_boolean opts, :ascending, true, vector_order.size
        handle_nils = sort_coerce_boolean opts, :handle_nils, false, vector_order.size

        key_columns = vector_order.each_with_index.flat_map do |name, i|
          by = (opts[:by] || {})[name]
          sort_key_columns @data[vector_position(name)].data, by, ascending[i], handle_nils[i] || !by
        end
        keys = Array.new(nrows) { |position| key_columns.map { |column| column[position] } << position }

        (0...nrows).sort_by { |position| keys[position] }
      end

      # Returns the key entries of one sort vector, as columns of one entry per row. When nils are handled,
      # a first column puts them before every other value, in ascending and descending order alike.
      def sort_key_columns(values, by, asc, handle_nil)
        if by
          values = values.map do |value|
            by.call(value)
          rescue StandardError
            nil
          end
        end

        columns = []
        columns << values.map { |value| value.nil? ? 0 : 1 } if handle_nil && values.include?(nil)
        columns << (asc ? values : sort_reverse(values))
      end

      # Negating numbers reverses their order, and is much cheaper to compare than a DescendingKey
      def sort_reverse(values)
        if values.all? { |value| value.nil? || value.is_a?(Integer) || value.is_a?(Float) }
          values.map { |value| value && -value }
        else
          values.map { |value| DescendingKey.new(value) }
        end
      end

      def sort_coerce_boolean(opts, symbol, default, size)
        val = opts[symbol]
        case val
        when true, false
          Array.new(size, val)
        when nil
          Array.new(size, default)
        when Array
          raise ArgumentError, "Specify same number of vector names and #{symbol}" if
            size != val.size

          val
        else
          raise ArgumentError, "Can't coerce #{symbol} from #{val.class} to boolean option"
        end
      end
    end
  end
end
