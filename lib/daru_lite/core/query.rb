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
          # Iterate the plain Array rather than the wrapper's Enumerable#map.
          data = data.data if data.is_a?(DaruLite::Accessors::ArrayWrapper)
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
          new_index = subset_index(data_frame.index, positions)
          vecs = data_frame.map { |vector| slice_vector(vector, positions, new_index) }

          DaruLite::DataFrame.new(vecs, order: data_frame.vectors, index: new_index, clone: false)
        end

        def vector_where(dv, bool_array)
          positions = matching_positions(dv.size, bool_array)
          slice_vector(dv, positions, subset_index(dv.index, positions))
        end

        def vector_apply_where(dv, bool_array)
          _data, new_index = fetch_new_data_and_index dv, bool_array
          all_index        = dv.index
          all_data         = all_index.map { |idx| new_index.include?(idx) ? yield(dv[idx]) : dv[idx] }

          resultant_dv = DaruLite::Vector.new all_data,
                                              index: dv.index.class.new(all_index),
                                              dtype: dv.dtype,
                                              type: (:category if dv.category?),
                                              name: dv.name

          # Preserve categories order for category vector
          resultant_dv.categories = dv.categories if dv.category?
          resultant_dv
        end

        private

        def fetch_new_data_and_index(dv, bool_array)
          positions = matching_positions(dv.size, bool_array)
          data = raw_values(dv)
          idx = dv.index.to_a

          [positions.map { |i| data[i] }, positions.map { |i| idx[i] }]
        end

        def equal_value?(value, other)
          !!(value == other)
        end

        def matching_positions(size, bool_array)
          barry = bool_array.to_a
          (0...size).select { |i| barry[i] }
        end

        # MultiIndex#reorder goes through MultiIndex.from_tuples, which cannot build an empty index
        def subset_index(index, positions)
          if positions.empty? && index.is_a?(DaruLite::MultiIndex)
            DaruLite::MultiIndex.new(levels: index.levels, labels: Array.new(index.width) { [] })
          else
            index.reorder(positions)
          end
        end

        def slice_vector(dv, positions, new_index)
          data = raw_values(dv)
          resultant_dv = DaruLite::Vector.new positions.map { |i| data[i] },
                                              index: new_index,
                                              dtype: dv.dtype,
                                              type: (:category if dv.category?),
                                              name: dv.name

          # Preserve categories order for category vector
          resultant_dv.categories = dv.categories if dv.category?
          resultant_dv
        end

        # Category vectors store codes, so decode them; other vectors expose their Array directly.
        # #category? rather than #type, which can scan the whole vector.
        def raw_values(dv)
          dv.category? ? dv.to_a : dv.data.data
        end
      end
    end
  end
end
