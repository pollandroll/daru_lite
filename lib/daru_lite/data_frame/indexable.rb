module DaruLite
  class DataFrame
    module Indexable
      module SetSingleIndexStrategy
        def self.uniq_size(df, col)
          df[col].uniq.size
        end

        def self.new_index(df, col)
          DaruLite::Index.new(df[col].to_a)
        end

        def self.delete_vector(df, col)
          df.delete_vector(col)
        end
      end

      module SetCategoricalIndexStrategy
        def self.new_index(df, col)
          DaruLite::CategoricalIndex.new(df[col].to_a)
        end

        def self.delete_vector(df, col)
          df.delete_vector(col)
        end
      end

      module SetMultiIndexStrategy
        def self.uniq_size(df, cols)
          df[*cols].uniq.size
        end

        def self.new_index(df, cols)
          DaruLite::MultiIndex.from_arrays(df[*cols].map_vectors(&:to_a)).tap do |mi|
            mi.name = cols
          end
        end

        def self.delete_vector(df, cols)
          df.delete_vectors(*cols)
        end
      end

      # Set a particular column as the new DF
      def set_index(new_index_col, keep: false, categorical: false)
        if categorical
          strategy = SetCategoricalIndexStrategy
        elsif new_index_col.respond_to?(:to_a)
          strategy = SetMultiIndexStrategy
          new_index_col = new_index_col.to_a
        else
          strategy = SetSingleIndexStrategy
        end

        unless categorical
          uniq_size = strategy.uniq_size(self, new_index_col)
          raise ArgumentError, 'All elements in new index must be unique.' if size != uniq_size
        end

        self.index = strategy.new_index(self, new_index_col)
        strategy.delete_vector(self, new_index_col) unless keep
        self
      end

      # Change the index of the DataFrame and preserve the labels of the previous
      # indexing. New index can be DaruLite::Index or any of its subclasses.
      #
      # @param [DaruLite::Index] new_index The new Index for reindexing the DataFrame.
      # @example Reindexing DataFrame
      #   df = DaruLite::DataFrame.new({a: [1,2,3,4], b: [11,22,33,44]},
      #     index: ['a','b','c','d'])
      #   #=>
      #   ##<DaruLite::DataFrame:83278130 @name = b19277b8-c548-41da-ad9a-2ad8c060e273 @size = 4>
      #   #                    a          b
      #   #         a          1         11
      #   #         b          2         22
      #   #         c          3         33
      #   #         d          4         44
      #   df.reindex DaruLite::Index.new(['b', 0, 'a', 'g'])
      #   #=>
      #   ##<DaruLite::DataFrame:83177070 @name = b19277b8-c548-41da-ad9a-2ad8c060e273 @size = 4>
      #   #                    a          b
      #   #         b          2         22
      #   #         0        nil        nil
      #   #         a          1         11
      #   #         g        nil        nil
      def reindex(new_index)
        unless new_index.is_a?(DaruLite::Index)
          raise ArgumentError, 'Must pass the new index of type Index or its ' \
                               "subclasses, not #{new_index.class}"
        end

        positions = label_positions(new_index)
        # A label that matches several rows, such as a partial MultiIndex key, keeps the row by row path
        return reindex_row_by_row(new_index) unless positions.all?(Integer)

        DaruLite::Core::Query.df_at_positions(self, positions, new_index, name: @name).tap do |df|
          # A vector's own name may differ from its label: name it after the order, a MultiIndex tuple joined
          df.data.zip(@vectors.to_a) { |vector, name| vector.name = coerce_name(name) }
        end
      end

      def reset_index
        index_df = index.to_df
        names = index.name
        names = [names] unless names.instance_of?(Array)
        new_vectors = names + vectors.to_a
        self.index = index_df.index
        names.each do |name|
          self[name] = index_df[name]
        end
        self.order = new_vectors
        self
      end

      # Reassign index with a new index of type DaruLite::Index or any of its subclasses.
      #
      # @param [DaruLite::Index] idx New index object on which the rows of the dataframe
      #   are to be indexed.
      # @example Reassigining index of a DataFrame
      #   df = DaruLite::DataFrame.new({a: [1,2,3,4], b: [11,22,33,44]})
      #   df.index.to_a #=> [0,1,2,3]
      #
      #   df.index = DaruLite::Index.new(['a','b','c','d'])
      #   df.index.to_a #=> ['a','b','c','d']
      #   df.row['a'].to_a #=> [1,11]
      def index=(idx)
        @index = Index.coerce idx
        @data.each { |vec| vec.index = @index }

        self
      end

      def reindex_vectors(new_vectors)
        unless new_vectors.is_a?(DaruLite::Index)
          raise ArgumentError, 'Must pass the new index of type Index or its ' \
                               "subclasses, not #{new_vectors.class}"
        end

        cl = DaruLite::DataFrame.new({}, order: new_vectors, index: @index, name: @name)
        new_vectors.each_with_object(cl) do |vec, memo|
          memo[vec] = @vectors.include?(vec) ? self[vec] : Array.new(nrows)
        end
      end

      # Adds the vectors of +names+ that the dataframe does not have yet, filled
      # with nil. Existing vectors keep their position, missing ones are appended
      # in the order given.
      #
      # @param names [Array, DaruLite::Index] vector names the result must contain
      # @return [DaruLite::DataFrame] a new dataframe
      # @example
      #   df = DaruLite::DataFrame.new({ a: [1, 2], b: [3, 4] })
      #   df.add_missing_vectors([:b, :c]).vectors.to_a #=> [:a, :b, :c]
      def add_missing_vectors(names)
        missing = names.to_a.uniq - @vectors.to_a
        all_vectors = vectors_index_for(@vectors.to_a + missing)
        added = missing.map { |name| DaruLite::Vector.new(Array.new(nrows), index: @index.dup, name: name) }

        DaruLite::DataFrame.new(
          @data.map(&:dup) + added, order: all_vectors, index: @index.dup, name: @name, clone: true
        )
      end

      # Reassign vectors with a new index of type DaruLite::Index or any of its subclasses.
      #
      # @param new_index [DaruLite::Index] idx The new index object on which the vectors are to
      #   be indexed. Must of the same size as ncols.
      # @example Reassigning vectors of a DataFrame
      #   df = DaruLite::DataFrame.new({a: [1,2,3,4], b: [:a,:b,:c,:d], c: [11,22,33,44]})
      #   df.vectors.to_a #=> [:a, :b, :c]
      #
      #   df.vectors = DaruLite::Index.new([:foo, :bar, :baz])
      #   df.vectors.to_a #=> [:foo, :bar, :baz]
      def vectors=(new_index)
        raise ArgumentError, 'Can only reindex with Index and its subclasses' unless new_index.is_a?(DaruLite::Index)

        if new_index.size != ncols
          raise ArgumentError, "Specified index length #{new_index.size} not equal to" \
                              "dataframe size #{ncols}"
        end

        @vectors = new_index
        @data.zip(new_index.to_a).each do |vect, name|
          vect.name = name
        end
        self
      end

      private

      # The vectors index rebuilt from +names+, by position, keeping its name. A MultiIndex stays one: with no
      # names its levels are emptied. Otherwise a plain Index, or a CategoricalIndex when a name is repeated, as
      # it is the only kind that can hold one.
      def vectors_index_for(names)
        if @vectors.is_a?(MultiIndex) && names.empty?
          return MultiIndex.new(levels: Array.new(@vectors.width) { [] }, labels: Array.new(@vectors.width) { [] },
                                name: @vectors.name)
        end

        index =
          if @vectors.is_a?(MultiIndex)
            MultiIndex.from_tuples(names)
          elsif names.uniq.size == names.size
            DaruLite::Index.new(names)
          else
            DaruLite::CategoricalIndex.new(names)
          end
        index.name = @vectors.name if @vectors.name
        index
      end

      # The position of each label of new_index in the row index, or a position past the last row, which
      # reads as a row of nils, for a new label. A plain Index is looked up by label only: Index#pos reads a
      # Range label as positions.
      def label_positions(new_index)
        if @index.instance_of?(DaruLite::Index)
          new_index.map { |idx| @index.relation_hash.fetch(idx, nrows) }
        elsif @index.is_a?(DaruLite::MultiIndex)
          new_index.map { |idx| @index.position_of(idx) || nrows }
        else
          new_index.map { |idx| @index.include?(idx) ? @index.pos(idx) : nrows }
        end
      end

      def reindex_row_by_row(new_index)
        cl = DaruLite::DataFrame.new({}, order: @vectors, index: new_index, name: @name)
        new_index.each_with_object(cl) do |idx, memo|
          memo.row[idx] = @index.include?(idx) ? row[idx] : Array.new(ncols)
        end
      end
    end
  end
end
