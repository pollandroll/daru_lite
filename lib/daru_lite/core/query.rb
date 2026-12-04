module DaruLite
  module Core
    module Query
      class BoolArray
        attr_reader :barry

        def initialize(barry)
          @barry = barry
        end

        def &(other)
          BoolArray.new(@barry.zip(other.barry).map { |b, o| b && o })
        end

        alias and &

        def |(other)
          BoolArray.new(@barry.zip(other.barry).map { |b, o| b || o })
        end

        alias or |

        def !
          BoolArray.new(@barry.map(&:!))
        end

        def ==(other)
          @barry == other.barry
        end

        def to_a
          @barry
        end

        def inspect
          "#<#{self.class}:#{object_id} bool_arry=#{@barry}>"
        end
      end

      class << self
        def apply_scalar_operator(operator, data, other)
          # Every object responds to ==, so skip the respond_to? and send per element.
          return BoolArray.new(data.map { |d| equal_value?(d, other) }) if operator == :==

          BoolArray.new(data.map { |d| !!d.send(operator, other) if d.respond_to?(operator) })
        end

        def apply_vector_operator(operator, vector, other)
          BoolArray.new(vector.zip(other).map { |d, o| !!d.send(operator, o) })
        end

        # Matching positions and the new row index are computed once and shared by every vector,
        # instead of once per vector.
        def df_where(data_frame, bool_array)
          positions = matching_positions(data_frame.nrows, bool_array)
          df_at_positions(data_frame, positions, data_frame.index.reorder(positions))
        end

        # The rows of data_frame at positions, under new_index, each vector built in one pass with the name
        # and kind of its source vector. A position past the last row gives a row of nils.
        def df_at_positions(data_frame, positions, new_index)
          vecs = data_frame.map { |vector| slice_vector(vector, positions, new_index) }

          DaruLite::DataFrame.new(vecs, order: data_frame.vectors, index: new_index, clone: false)
        end

        def vector_where(dv, bool_array)
          positions = matching_positions(dv.size, bool_array)
          slice_vector(dv, positions, dv.index.reorder(positions))
        end

        # Walks positions rather than labels, so it works for every kind of index, a CategoricalIndex
        # that repeats a label included.
        def vector_apply_where(dv, bool_array)
          data = dv.to_a.dup
          matching_positions(dv.size, bool_array).each { |i| data[i] = yield(data[i]) }
          assert_known_categories(dv, data) if dv.category?

          build_like(dv, data, dv.index.dup)
        end

        private

        def equal_value?(value, other)
          !!(value == other)
        end

        def matching_positions(size, bool_array)
          barry = bool_array.to_a
          (0...size).select { |i| barry[i] }
        end

        # Vector#to_a decodes a category vector's codes and returns other vectors' Array without copying it
        def slice_vector(dv, positions, new_index)
          build_like(dv, dv.to_a.values_at(*positions), new_index)
        end

        # A vector of the same name and kind as dv. #category? rather than #type, which can scan the
        # whole vector.
        def build_like(dv, data, index)
          return DaruLite::Vector.new(data, index: index, name: dv.name) unless dv.category?

          # Keep every category of the source, in its order, including those no value uses any more; a missing
          # value apply_where set comes after them
          categories = dv.categories | data.select { |value| DaruLite.missing?(value) }
          vector = DaruLite::Vector.new data, index: index, name: dv.name, type: :category,
                                              categories: categories, ordered: dv.ordered?
          vector.base_category = dv.base_category
          vector.coding_scheme = dv.coding_scheme
          vector
        end

        # A category vector only takes values that are already categories, or missing values
        def assert_known_categories(dv, data)
          unknown = data.uniq.reject { |value| DaruLite.missing?(value) } - dv.categories
          return if unknown.empty?

          raise ArgumentError, "Cannot set a value that is not a category (#{unknown.map(&:inspect).join(', ')}): " \
                               'add it with #add_category first'
        end
      end
    end
  end
end
