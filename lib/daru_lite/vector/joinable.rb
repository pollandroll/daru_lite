module DaruLite
  class Vector
    module Joinable
      # Append an element to the vector by specifying the element and index
      def concat(element, index)
        raise IndexError, 'Expected new unique index' if @index.include? index

        @index = index_with_label_appended(index)
        @data << element

        update_position_cache
      end
      alias push concat
      alias << concat

      private

      # The index with +label+ added at the end: a MultiIndex label is a tuple, which MultiIndex#add takes splat
      def index_with_label_appended(label)
        @index.is_a?(DaruLite::MultiIndex) ? @index.add(*label) : @index.add(label)
      end
    end
  end
end
