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

    # Labels that cannot be compared sort with numbers first, in numeric order, then the others as Strings;
    # ties keep their order
    def sort_composite_data(array)
      array.sort
    rescue ArgumentError, TypeError
      array.each_with_index.sort_by { |label, position| [*composite_key(label), position] }.map(&:first)
    end

    def composite_key(label)
      label.is_a?(Numeric) && label.real? && !DaruLite.nan?(label) ? [0, label] : [1, label.to_s]
    end

    # Aligns two indexes' labels on their sorted union, as pandas does: each row is
    # [label, position, other_position], a position being nil where its side lacks the label. A label one side
    # repeats gives a row for each of its positions.
    # @raise [ArgumentError] when both sides repeat a label, as their positions cannot be paired
    def align_labels(labels, other_labels)
      positions = positions_by_label(labels)
      other_positions = positions_by_label(other_labels)
      sort_composite_data(positions.keys | other_positions.keys).flat_map do |label|
        mine = positions.fetch(label, [nil])
        theirs = other_positions.fetch(label, [nil])
        if mine.size > 1 && theirs.size > 1
          raise ArgumentError, "Cannot align on #{label.inspect}: both indexes repeat it"
        end

        mine.product(theirs).map { |position, other_position| [label, position, other_position] }
      end
    end

    def positions_by_label(labels)
      labels.each_with_index.group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
    end
  end
end
