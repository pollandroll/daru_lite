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
        # No argument: copy by position so a MultiIndex with duplicate tuples (which cannot be
        # re-looked-up unambiguously by name) is preserved intact.
        index = @index.dup
        if vectors_to_dup.nil?
          vectors = @data.map { |vector| copy_vector(vector, index) }
          return DaruLite::DataFrame.new(vectors, order: @vectors.dup, index: index, name: @name, clone: false)
        end

        src = vectors_to_dup.map { |vec| copy_vector(@data[@vectors.pos(vec)], index) }
        new_order = DaruLite::Index.new(vectors_to_dup)

        DaruLite::DataFrame.new src, order: new_order, index: index, name: @name, clone: false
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

      # Vector#dup also copies the index: share the one copy instead. Category vectors keep #dup, which
      # carries their categories.
      def copy_vector(vector, index)
        return vector.dup if vector.category?

        DaruLite::Vector.new vector.to_a.dup, name: vector.name, index: index
      end
    end
  end
end
