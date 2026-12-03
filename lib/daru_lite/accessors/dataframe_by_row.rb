module DaruLite
  module Accessors
    # The object DataFrame#row returns, so that df.row[...] reads and writes rows.
    # It calls the row methods directly rather than going through DataFrame#[] and #[]=,
    # which would only parse the :row axis back out of the arguments.
    class DataFrameByRow
      def initialize(data_frame)
        @data_frame = data_frame
      end

      def [](*names)
        @data_frame.send(:access_row, *names)
      end

      def []=(*names, vector)
        @data_frame.send(:insert_or_modify_row, names, vector)
      end

      def at(*positions)
        @data_frame.row_at(*positions)
      end

      def set_at(positions, vector)
        @data_frame.set_row_at(positions, vector)
      end
    end
  end
end
