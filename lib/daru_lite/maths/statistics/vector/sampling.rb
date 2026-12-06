module DaruLite
  module Maths
    module Statistics
      module Vector
        # Random samples of the non-missing values.
        module Sampling
          # Returns an random sample of size n, with replacement,
          # only with non-nil data.
          #
          # In all the trails, every item have the same probability
          # of been selected.
          def sample_with_replacement(sample = 1)
            valid = valid_values
            vds = valid.size
            (0...sample).collect { valid[rand(vds)] }
          end

          # Returns an random sample of size n, without replacement,
          # only with valid data.
          #
          # Every element could only be selected once.
          #
          # A sample of the same size of the vector is the vector itself.
          def sample_without_replacement(sample = 1)
            raw_sample_without_replacement(sample)
          end

          private

          # The values that are not missing (nil or NaN), drawn by position: after #reject_values, the labels
          # left would no longer be the positions 0...n
          def valid_values
            to_a.reject { |value| DaruLite.missing?(value) }
          end

          def raw_sample_without_replacement(sample)
            valid = valid_values
            raise ArgumentError, "Sample size couldn't be greater than n" if
              sample > valid.size

            out  = []
            size = valid.size
            while out.size < sample
              value = rand(size)
              out.push(value) unless out.include?(value)
            end

            out.collect { |i| valid[i] }
          end
        end
      end
    end
  end
end
