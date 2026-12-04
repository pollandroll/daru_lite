module DaruLite
  module Maths
    module Statistics
      module DataFrame
        # @!method mean
        #   Calculate mean of numeric vectors
        # @!method variance_sample
        #   Calculate sample variance of numeric vectors
        # @!method range
        #   Calculate range of numeric vectors
        # @!method median
        #   Calculate median of numeric vectors
        # @!method mode
        #   Calculate mode of numeric vectors
        # @!method std
        #   Calculate sample standard deviation of numeric vectors
        # @!method sum
        #   Calculate sum of numeric vectors
        # @!method count
        #   Count the number of non-nil values in each vector
        # @!method min
        #   Calculate the minimum value of each numeric vector
        # @!method product
        #   Compute the product of each numeric vector
        %i[mean variance_sample range median mode std sum count min product].each do |meth|
          define_method(meth) do
            compute_stats meth
          end
        end

        # Calculate the maximum value of each numeric vector.
        def max(opts = {})
          if opts[:vector]
            row[*self[opts[:vector]].max_index.index.to_a]
          else
            compute_stats :max
          end
        end

        # @!method cumsum
        #   Calculate cumulative sum of each numeric Vector
        # @!method standardize
        #   Standardize each Vector
        # @!method acf(max_lags)
        #   Calculate Autocorrelation coefficient
        #   @param max_lags [Integer] (nil) Number of initial lags
        # @!method ema(n,wilder)
        #   Calculate exponential moving average.
        #   @param n [Integer] (10) Loopback length.
        #   @param wilder [TrueClass, FalseClass, NilClass] (false) If true,
        #     1/n value is  used for smoothing; if false, uses 2/(n+1) value.
        # @!method rolling_mean(n)
        #   Calculate moving averages
        #   @param n [Integer] (10) Loopback length. Default to 10.
        # @!method rolling_median(n)
        #   Calculate moving median
        #   @param n [Integer] (10) Loopback length. Default to 10.
        # @!method rolling_max(n)
        #   Calculate moving max
        #   @param n [Integer] (10) Loopback length. Default to 10.
        # @!method rolling_min(n)
        #   Calculate moving min
        #   @param n [Integer] (10) Loopback length. Default to 10.
        # @!method rolling_count(n)
        #   Calculate moving non-missing count
        #   @param n [Integer] (10) Loopback length. Default to 10.
        # @!method rolling_std(n)
        #   Calculate moving standard deviation
        #   @param n [Integer] (10) Loopback length. Default to 10.
        # @!method rolling_variance(n)
        #   Calculate moving variance
        #   @param n [Integer] (10) Loopback length. Default to 10.
        %i[
          cumsum standardize acf ema rolling_mean rolling_median rolling_max
          rolling_min rolling_count rolling_std rolling_variance rolling_sum
        ].each do |meth|
          define_method(meth) do |*args|
            apply_method_to_numerics meth, *args
          end
        end

        # Create a summary of mean, standard deviation, count, max and min of
        # each numeric vector in the dataframe in one shot.
        #
        # == Arguments
        #
        # +methods+ - An array with aggregation methods specified as symbols to
        # be applied to numeric vectors. Default is [:count, :mean, :std, :max,
        # :min]. Methods will be applied in the specified order.
        def describe(methods = nil)
          methods ||= %i[count mean std min max]

          description_hash = {}
          numeric_vectors.each do |vec|
            description_hash[vec] = methods.map { |m| self[vec].send(m) }
          end
          DaruLite::DataFrame.new(description_hash, index: methods)
        end

        # The percent_change method computes the percent change over
        # the given number of periods for numeric vectors.
        #
        # @param [Integer] periods (1) number of nils to insert at the beginning.
        #
        # @example
        #
        #   df = DaruLite::DataFrame.new({
        #        'col0' => [1,2,3,4,5,6],
        #        'col2' => ['a','b','c','d','e','f'],
        #        'col1' => [11,22,33,44,55,66]
        #        },
        #        index: ['one', 'two', 'three', 'four', 'five', 'six'],
        #        order: ['col0', 'col1', 'col2'])
        #   df.percent_change
        #   #=>
        #   #   <DaruLite::DataFrame:23513280 @rows: 6 @cols: 2>
        #   #              col0                col1
        #   #   one
        #   #   two	   1.0	               1.0
        #   #   three	   0.5                 0.5
        #   #   four	   0.3333333333333333  0.3333333333333333
        #   #   five       0.25                0.25
        #   #   six        0.2                 0.2
        def percent_change(periods = 1)
          df = DaruLite::DataFrame.new({}, index: @index, name: @name)
          numeric_vectors.each do |vec|
            df[vec] = self[vec].percent_change periods
          end
          df
        end

        # Calculate sample variance-covariance between the numeric vectors.
        #
        # Each pair of vectors uses only the rows where both values are present (neither nil nor NaN), so the
        # variance of a vector uses all its present values. A pair with fewer than two such rows gives NaN.
        def covariance
          pairwise_matrix do |deviations1, deviations2|
            dot_product(deviations1, deviations2) / (deviations1.size - 1)
          end
        end

        alias cov covariance

        # Calculate the correlation between the numeric vectors.
        #
        # Each pair of vectors uses only the rows where both values are present (neither nil nor NaN). A pair
        # with fewer than two such rows, or a vector whose present values are all equal, gives NaN.
        def correlation
          pairwise_matrix do |deviations1, deviations2|
            dot_product(deviations1, deviations2) /
              Math.sqrt(dot_product(deviations1, deviations1) * dot_product(deviations2, deviations2))
          end
        end

        alias corr correlation

        private

        def apply_method_to_numerics(method, *)
          numerics = each_vector_with_index.select { |v, _n| v.numeric? }
          computed = numerics.map { |v, _n| v.send(method, *) }

          DaruLite::DataFrame.new(computed, index: @index, order: numerics.map(&:last), clone: false)
        end

        # Build the symmetric matrix of the block's statistic over every pair of numeric vectors. The block
        # gets the deviations from their means of both vectors' values in the rows where both are present.
        def pairwise_matrix
          cache = Hash.new do |h, (row, col)|
            pair = complete_pair_deviations(self[row], self[col])
            h[[row, col]] = h[[col, row]] = pair ? yield(*pair) : Float::NAN
          end
          vectors = numeric_vectors
          mat_rows = vectors.map { |row| vectors.map { |col| cache[[row, col]] } }

          DaruLite::DataFrame.rows(mat_rows, index: vectors, order: vectors)
        end

        # The deviations from their means of the values of +v1+ and +v2+ in the rows where both are present,
        # or nil when fewer than two rows have both.
        def complete_pair_deviations(v1, v2)
          pairs = v1.data.zip(v2.data).reject { |x, y| DaruLite.missing?(x) || DaruLite.missing?(y) }
          pairs.transpose.map { |values| deviations(values) } if pairs.size >= 2
        end

        def deviations(values)
          mean = values.sum.fdiv(values.size)
          values.map { |value| value - mean }
        end

        def dot_product(values1, values2)
          values1.zip(values2).sum { |value1, value2| value1 * value2 }
        end

        def compute_stats(method)
          # Iterate by position (via each_vector_with_index) instead of `self[name]`: a MultiIndex
          # with duplicate tuples would make the name lookup ambiguous and collapse the result.
          stats = each_vector_with_index.select { |vector, _name| vector.numeric? }
                                        .map { |vector, name| [name, vector.send(method)] }

          DaruLite::Vector.new(stats.map(&:last), index: stats.map(&:first), name: method)
        end
        alias sds std
        alias variance variance_sample
      end
    end
  end
end
