module DaruLite
  class Vector
    module Duplicatable
      # Duplicated a vector
      # @return [DaruLite::Vector] duplicated vector
      def dup
        at_positions(0...size, @index.dup)
      end

      # Copies the structure of the vector (i.e the index, size, etc.) and fills all
      # all values with nils.
      def clone_structure
        build_like([nil] * size, @index.dup)
      end
    end
  end
end
