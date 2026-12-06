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

        # The rows of data_frame at positions, which may repeat, under new_index. Vectors keep their kind.
        def df_at_positions(data_frame, positions, new_index, name: nil)
          vecs = data_frame.map { |vector| slice_vector(vector, positions, new_index) }

          DaruLite::DataFrame.new(vecs, order: data_frame.vectors, index: new_index, name: name, clone: false)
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
          dv.build_like(data, dv.index.dup)
        end

        private

        def equal_value?(value, other)
          !!(value == other)
        end

        def matching_positions(size, bool_array)
          barry = bool_array.to_a
          (0...size).select { |i| barry[i] }
        end

        def slice_vector(dv, positions, new_index)
          dv.at_positions(positions, new_index)
        end
      end
    end
  end
end
