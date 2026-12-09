module DaruLite
  module Maths
    module Arithmetic
      module Vector
        def +(other)
          binary_op :+, other
        end

        def -(other)
          binary_op :-, other
        end

        def *(other)
          binary_op :*, other
        end

        def /(other)
          binary_op :/, other
        end

        # Divides by +divisor+, or returns 0.0 (a Float, whatever the values)
        # for every number when +divisor+ is zero, NaN or nil, where #/ would
        # raise or return Infinity or NaN. Missing values (nil and NaN) stay as
        # they are in both cases; with such a divisor, so does anything that
        # is not a number.
        #
        # The division itself is #/: an Integer vector divided by an Integer
        # rounds down (floor division). Pass a Float divisor to get ratios.
        #
        # @param divisor [Numeric, nil] a scalar: unlike #/, a Vector is not accepted
        # @raise [ArgumentError] when +divisor+ is neither Numeric nor nil
        # @return [DaruLite::Vector]
        # @example
        #   vector = DaruLite::Vector.new([1, nil, 3])
        #   vector.divide_or_zero(2).to_a   #=> [0, nil, 1]
        #   vector.divide_or_zero(2.0).to_a #=> [0.5, nil, 1.5]
        #   vector.divide_or_zero(0).to_a #=> [0.0, nil, 0.0]
        def divide_or_zero(divisor)
          unless divisor.nil? || divisor.is_a?(Numeric)
            raise ArgumentError, "divisor must be Numeric or nil, not #{divisor.class}"
          end
          return self / divisor unless divisor.nil? || divisor.zero? || not_a_number?(divisor)

          zeroed = map { |value| value.is_a?(Numeric) && !not_a_number?(value) ? 0.0 : value }
          DaruLite::Vector.new(zeroed, name: @name, index: @index)
        end

        def %(other)
          binary_op :%, other
        end

        def **(other)
          binary_op :**, other
        end

        def exp
          math_unary_op :exp
        end

        def sqrt
          math_unary_op :sqrt
        end

        def abs
          recode { |e| e&.abs }
        end

        def round(precision = 0)
          recode { |e| e&.round(precision) }
        end

        # Add specified vector.
        #
        # @param other [DaruLite::Vector] The vector thats added to this.
        # @param opts [Boolean] :skipnil if true treats nils as 0.
        #
        # @example
        #
        #    v0 = DaruLite::Vector.new [1, 2, nil, nil]
        #    v1 = DaruLite::Vector.new [2, 1, 3, nil]
        #
        #    irb> v0.add v1
        #    =>  #<DaruLite::Vector(4)>
        #          0   3
        #          1   3
        #          2 nil
        #          3 nil
        #
        #    irb> v0.add v1, skipnil: true
        #    =>  #<DaruLite::Vector(4)>
        #          0   3
        #          1   3
        #          2   3
        #          3   0
        #
        def add(other, opts = {})
          v2v_binary :+, other, skipnil: opts.fetch(:skipnil, false)
        end

        private

        def not_a_number?(value)
          DaruLite.nan?(value)
        end

        def math_unary_op(operation)
          recode { |e| Math.send(operation, e) unless e.nil? }
        end

        def binary_op(operation, other)
          case other
          when DaruLite::Vector
            v2v_binary operation, other
          else
            v2o_binary operation, other
          end
        end

        def v2o_binary(operation, other)
          DaruLite::Vector.new map { |e| e&.send(operation, other) },
                               name: @name, index: @index
        end

        def v2v_binary(operation, other, opts = {})
          labels = @index.to_a
          other_labels = other.index.to_a
          return v2v_positional(operation, other, opts) if repeated?(labels) || repeated?(other_labels)

          # FIXME: why the sorting?.. - zverok, 2016-05-18
          index = ArrayHelper.sort_composite_data(labels | other_labels)

          elements = index.map do |idx|
            this = self.index.include?(idx) ? self[idx] : nil
            that = other.index.include?(idx) ? other[idx] : nil
            apply_binary(operation, this, that, opts)
          end

          DaruLite::Vector.new(elements, name: @name, index: index)
        end

        # A repeated label matches several values, so two vectors are paired by position, which
        # requires equal indexes
        def v2v_positional(operation, other, opts)
          unless @index == other.index
            raise ArgumentError, 'Cannot align vectors on repeated labels: their indexes must be equal'
          end

          elements = to_a.zip(other.to_a).map { |this, that| apply_binary(operation, this, that, opts) }
          DaruLite::Vector.new(elements, name: @name, index: @index)
        end

        def repeated?(labels)
          labels.uniq.size < labels.size
        end

        def apply_binary(operation, this, that, opts)
          this, that = zero_nil_args(this, that, opts.fetch(:skipnil, false))
          this && that ? this.send(operation, that) : nil
        end

        def zero_nil_args(this, that, skipnil)
          if skipnil
            this = 0 if this.nil?
            that = 0 if that.nil?
          end
          [this, that]
        end
      end
    end
  end
end
