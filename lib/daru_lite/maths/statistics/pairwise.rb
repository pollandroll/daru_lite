module DaruLite
  module Maths
    module Statistics
      # Covariance and correlation of two equally sized arrays of values, computed on the positions where both
      # values are present (neither nil nor NaN).
      module Pairwise
        module_function

        # Covariance with denominator (N - ddof), N being the number of positions where both values are present.
        # NaN when N is not greater than +ddof+.
        def covariance(values1, values2, ddof)
          deviations1, deviations2 = deviations(values1, values2)
          return Float::NAN if deviations1.size <= ddof

          dot_product(deviations1, deviations2) / (deviations1.size - ddof)
        end

        # Pearson correlation. NaN with fewer than two positions where both values are present, or when either
        # array is constant over those positions.
        def correlation(values1, values2)
          deviations1, deviations2 = deviations(values1, values2)
          return Float::NAN if deviations1.size < 2

          dot_product(deviations1, deviations2) /
            sqrt_of_product(dot_product(deviations1, deviations1), dot_product(deviations2, deviations2))
        end

        # The deviations from their means of both arrays' values at the positions where both are present.
        def deviations(values1, values2)
          pairs = values1.zip(values2).reject { |x, y| DaruLite.missing?(x) || DaruLite.missing?(y) }
          return [[], []] if pairs.empty?

          pairs.transpose.map do |values|
            mean = values.sum.fdiv(values.size)
            values.map { |value| value - mean }
          end
        end

        def dot_product(values1, values2)
          values1.zip(values2).sum { |value1, value2| value1 * value2 }
        end

        # Math.sqrt(a * b), without the product overflowing or underflowing: the square root is taken on the
        # mantissas and the exponent is halved. Exact when a == b, so a correlation with itself is exactly 1.
        def sqrt_of_product(value1, value2)
          mantissa1, exponent1 = Math.frexp(value1)
          mantissa2, exponent2 = Math.frexp(value2)
          exponent = exponent1 + exponent2
          Math.ldexp(Math.sqrt(Math.ldexp(mantissa1 * mantissa2, exponent % 2)), exponent / 2)
        end

        private_class_method :deviations, :dot_product, :sqrt_of_product
      end
    end
  end
end
