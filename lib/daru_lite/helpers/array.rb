module DaruLite
  module ArrayHelper
    module_function

    # Recode repeated values on an array, adding the number of repetition
    # at the end. A number whose name is already in the array is skipped.
    # Example:
    #   a=%w{a b c c d d d e}
    #   a.recode_repeated
    #   => ["a","b","c_1","c_2","d_1","d_2","d_3","e"]
    #   recode_repeated(%w[a a_1 a])
    #   => ["a_2","a_1","a_3"]
    def recode_repeated(array)
      return array if array.size == array.uniq.size

      # { <name> => 0 } for all names which are more than one time in array
      counter = array.tally.select { |_, count| count > 1 }.transform_values { 0 }
      taken = Set.new(array) - counter.keys

      array.collect do |n|
        next n unless counter.key?(n)

        new_n = recoded_name(n, counter[n] += 1)
        new_n = recoded_name(n, counter[n] += 1) while taken.include?(new_n)
        taken << new_n
        new_n
      end
    end

    def recoded_name(name, number)
      new_name = format('%<index>s_%<counter>d', index: name, counter: number)
      name.is_a?(Symbol) ? new_name.to_sym : new_name
    end

    def array_of?(array, match)
      array.is_a?(Array) &&
        !array.empty? &&
        array.all? { |el| match === el } # rubocop:disable Style/CaseEquality,Performance/RedundantEqualityComparisonBlock
    end

    def sort_composite_data(array)
      array.sort
    rescue ArgumentError, TypeError
      array.sort_by(&:to_s)
    end

    # The sorted union of two indexes' labels, which arithmetic aligns values on
    # @raise [ArgumentError] when a label repeats, as it matches several values
    def aligned_labels(labels, other_labels)
      if [labels, other_labels].any? { |list| list.uniq.size < list.size }
        raise ArgumentError, 'Cannot align on repeated labels: the indexes must be equal'
      end

      sort_composite_data(labels | other_labels)
    end
  end
end
