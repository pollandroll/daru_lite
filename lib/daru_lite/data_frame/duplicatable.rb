module DaruLite
  class DataFrame
    module Duplicatable
      # Duplicate the DataFrame entirely.
      #
      # == Arguments
      #
      # * +vectors_to_dup+ - An Array specifying the names of Vectors to
      # be duplicated. Will duplicate the entire DataFrame if not specified.
      def dup(vectors_to_dup = nil)
        # The vectors are copied here, so clone: false avoids copying each one a second time, and
        # they share one copy of the row index, as after #where or #sort!.
        if vectors_to_dup.nil?
          index = @index.dup
          vectors = @data.map { |vector| copy_vector(vector, index) }
          return DaruLite::DataFrame.new(vectors, order: @vectors.dup, index: index, name: @name, clone: false)
        end

        # Like pandas, a name that labels several columns copies all of them
        dup_vectors_at(vectors_to_dup.flat_map { |vec| vector_positions(vec) })
      end

      # Only clone the structure of the DataFrame.
      def clone_structure
        DaruLite::DataFrame.new([], order: @vectors.dup, index: @index.dup, name: @name)
      end

      # Returns a 'view' of the DataFrame, i.e the object ID's of vectors are
      # preserved.
      #
      # == Arguments
      #
      # +vectors_to_clone+ - Names of vectors to clone. Optional. Will return
      # a view of the whole data frame otherwise.
      def clone(*vectors_to_clone)
        vectors_to_clone.flatten! if ArrayHelper.array_of?(vectors_to_clone, Array)
        vectors_to_clone = @vectors.to_a if vectors_to_clone.empty?

        h = vectors_to_clone.map { |vec| [vec, self[vec]] }.to_h
        DaruLite::DataFrame.new(h, clone: false, order: vectors_to_clone, name: @name)
      end

      # Returns a 'shallow' copy of DataFrame if missing data is not present,
      # or a full copy of only valid data if missing data is present.
      def clone_only_valid
        if include_values?(*DaruLite::MISSING_VALUES)
          reject_values(*DaruLite::MISSING_VALUES)
        else
          clone
        end
      end

      private

      # Copy the vectors at +positions+, each once and in order, keeping the vectors index type. A position
      # repeats when a name is given twice; a plain Index could not label both copies.
      def dup_vectors_at(positions)
        positions = positions.uniq
        index = @index.dup
        src = @data.values_at(*positions).map { |vector| copy_vector(vector, index) }

        DaruLite::DataFrame.new src, order: @vectors.reorder(positions), index: index, name: @name, clone: false
      end

      # Vector#dup also copies the index: share the one copy instead. Category vectors keep #dup, which
      # carries their categories.
      def copy_vector(vector, index)
        return vector.dup if vector.category?

        DaruLite::Vector.new vector.to_a.dup, name: vector.name, index: index
      end
    end
  end
end
