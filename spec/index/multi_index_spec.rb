require 'spec_helper.rb'

describe DaruLite::MultiIndex do
  let(:index) { described_class.from_tuples(index_tuples) }
  # Every value is in its level, but no tuple starts with [:a, :two]
  let(:sparse) { described_class.from_tuples([[:a, :one, :bar], [:b, :two, :bar], [:b, :two, :baz]]) }
  # No tuple holds the level value :c
  let(:unused) { described_class.new(levels: [[:a, :b, :c], [:one, :two]], labels: [[0, 0, 1], [0, 1, 0]]) }
  # The first level holds the Integer 7, and no value that is a position
  let(:numbered) { described_class.from_tuples([[7, :x], [:a, :y], [7, :z]]) }
  # The first level holds an Array as a value, in a tuple the index repeats
  let(:nested) { described_class.from_tuples([[[:a, :b], :x], [:c, :y], [[:a, :b], :x]]) }
  let(:index_tuples) do
    [
      [:a, :one, :bar],
      [:a, :one, :baz],
      [:a, :two, :bar],
      [:a, :two, :baz],
      [:b, :one, :bar],
      [:b, :two, :bar],
      [:b, :two, :baz],
      [:b, :one, :foo],
      [:c, :one, :bar],
      [:c, :one, :baz],
      [:c, :two, :foo],
      [:c, :two, :bar]
    ]
  end

  context ".initialize" do
    it "accepts labels and levels as arguments" do
      mi = DaruLite::MultiIndex.new(
        levels: [[:a,:b,:c], [:one, :two]],
        labels: [[0,0,1,1,2,2], [0,1,0,1,0,1]])

      expect(mi[:a, :two]).to eq(1)
    end

    it "raises error for wrong number of labels or levels" do
      expect {
        DaruLite::MultiIndex.new(
          levels: [[:a,:a,:b,:b,:c,:c], [:one, :two]],
          labels: [[0,0,1,1,2,2]])
      }.to raise_error
    end

    it "raises ArgumentError for a label that is not a position in its level" do
      levels = [[:a, :b], [:x, :y], [:p]]

      [[[1], [-1], [0]], [[0], [2], [0]], [[0], [0.5], [0]], [[0], [nil], [0]]].each do |labels|
        expect { described_class.new(levels:, labels:) }
          .to raise_error(ArgumentError, 'Incorrect labels and levels')
      end
    end

    it "accepts a level value no label points at, and no label at all" do
      expect(described_class.new(levels: [[:a, :b, :c], [:one]], labels: [[0, 1], [0, 0]]).to_a)
        .to eq([[:a, :one], [:b, :one]])
      expect(described_class.new(levels: [[:a], [:one]], labels: [[], []]).size).to eq(0)
    end

    context "create an MultiIndex with name" do
      context 'if no name is set' do
        subject { DaruLite::MultiIndex.new(
                    levels: [[:a,:b,:c], [:one, :two]],
                    labels: [[0,0,1,1,2,2], [0,1,0,1,0,1]]) }
        its(:name) { is_expected.to be_nil }
      end

      context 'correctly return the MultiIndex name' do
        subject { DaruLite::MultiIndex.new(
                  levels: [[:a,:b,:c], [:one, :two]],
                  labels: [[0,0,1,1,2,2], [0,1,0,1,0,1]], name: ['n1', 'n2']) }
        its(:name) { is_expected.to eq ['n1', 'n2'] }
      end

      context "set new MultiIndex name" do
        subject {
          DaruLite::MultiIndex.new(
                  levels: [[:a,:b,:c], [:one, :two]],
                  labels: [[0,0,1,1,2,2], [0,1,0,1,0,1]], name: ['n1', 'n2']) }
        before(:each) { subject.name = ['k1', 'k2'] }
        its(:name) { is_expected.to eq ['k1', 'k2'] }
      end

      context "set new MultiIndex name having empty string" do
        subject {
          DaruLite::MultiIndex.new(
                  levels: [[:a,:b,:c], [:one, :two]],
                  labels: [[0,0,1,1,2,2], [0,1,0,1,0,1]], name: ['n1', 'n2']) }
        before { subject.name = ['k1', ''] }
        its(:name) { is_expected.to eq ['k1', ''] }
      end

      it "raises SizeError for wrong number of name" do
        error_msg = "\'names\' and \'levels\' should be of same size. Size of the \'name\' array is 2 and size of the MultiIndex \'levels\' and \'labels\' is 3.\nIf you do not want to set name for particular level (say level \'i\') then put empty string on index \'i\' of the \'name\' Array."
        expect { index.name = ['n1', 'n2'] }.to raise_error(SizeError, error_msg)

        error_msg = "'names' and 'levels' should be of same size. Size of the 'name' array is 0 and size of the MultiIndex 'levels' and 'labels' is 3.\nIf you do not want to set name for particular level (say level 'i') then put empty string on index 'i' of the 'name' Array."
        expect { index.name = [ ] }.to raise_error(SizeError, error_msg)

        error_msg = "'names' and 'levels' should be of same size. Size of the 'name' array is 1 and size of the MultiIndex 'levels' and 'labels' is 3.\nIf you do not want to set name for particular level (say level 'i') then put empty string on index 'i' of the 'name' Array."
        expect { index.name = [''] }.to raise_error(SizeError, error_msg)

        error_msg = "'names' and 'levels' should be of same size. Size of the 'name' array is 4 and size of the MultiIndex 'levels' and 'labels' is 3."
        expect { index.name = ['n1', 'n2', 'n3', 'n4'] }.to raise_error(SizeError, error_msg)
      end
    end
  end

  context ".from_tuples" do
    it "rejects an empty list of tuples" do
      expect { DaruLite::MultiIndex.from_tuples([]) }.to raise_error(ArgumentError, 'Must specify at least one level')
    end

    it "creates 2 layer MultiIndex from tuples" do
      tuples = [
        [:a, :one],
        [:a, :two],
        [:b, :one],
        [:b, :two],
        [:c, :one],
        [:c, :two]
      ]
      mi = DaruLite::MultiIndex.from_tuples(tuples)
      expect(mi.levels).to eq([[:a, :b, :c], [:one,:two]])
      expect(mi.labels).to eq([[0,0,1,1,2,2], [0,1,0,1,0,1]])
    end

    it "creates a MultiIndex from a Vector of tuples" do
      tuples = DaruLite::Vector.new([[:a, :one], [:b, :two]])

      expect(DaruLite::MultiIndex.from_tuples(tuples)).to eq(DaruLite::MultiIndex.from_tuples(tuples.to_a))
    end

    it "creates a triple layer MultiIndex from tuples" do
      expect(index.levels).to eq([[:a,:b,:c], [:one, :two],[:bar,:baz,:foo]])
      expect(index.labels).to eq([
        [0,0,0,0,1,1,1,1,2,2,2,2],
        [0,0,1,1,0,1,1,0,0,0,1,1],
        [0,1,0,1,0,0,1,2,0,1,2,0]
      ])
    end
  end

  describe '.from_labels' do
    it 'builds a MultiIndex of the tuples' do
      expect(described_class.from_labels(index_tuples)).to eq(index)
    end

    it 'cannot build one from no labels, as they give no levels' do
      expect { described_class.from_labels([]) }.to raise_error(ArgumentError, 'Must specify at least one level')
    end
  end

  context '.try_from_tuples' do
    it 'creates MultiIndex, if there are tuples' do
      tuples = [
        [:a, :one],
        [:a, :two],
        [:b, :one],
        [:b, :two],
        [:c, :one],
        [:c, :two]
      ]
      mi = DaruLite::MultiIndex.try_from_tuples(tuples)
      expect(mi).to be_a DaruLite::MultiIndex
    end

    it 'returns nil, if MultiIndex can not be created' do
      mi = DaruLite::MultiIndex.try_from_tuples([:a, :b, :c])
      expect(mi).to be_nil
    end
  end

  context "#size" do
    it "returns size of MultiIndex" do
      expect(index.size).to eq(12)
    end
  end

  context "#[]" do
    it "returns the row number when specifying the complete tuple" do
      expect(index[:a, :one, :baz]).to eq(1)
    end

    it "returns the row number when specifying last tuple part as an array" do
      expect(index[:a, :one, [:baz]]).to eq(1)
    end

    it "returns the row numbers when specifying multiple tuples" do
      expect(index[[:a, :one, :baz], [:b, :two, :bar]]).to eq([1, 5])
    end

    it "returns MultiIndex when specifying incomplete tuple" do
      expect(index[:b]).to eq(DaruLite::MultiIndex.from_tuples([
        [:b,:one,:bar],
        [:b,:two,:bar],
        [:b,:two,:baz],
        [:b,:one,:foo]
      ]))
      expect(index[:b, :one]).to eq(DaruLite::MultiIndex.from_tuples([
        [:b,:one,:bar],
        [:b,:one,:foo]
      ]))
      # TODO: Return DaruLite::Index if a single layer of indexes is present.
    end

    it "returns MultiIndex when specifying wholly numeric ranges" do
      expect(index[3..6]).to eq(DaruLite::MultiIndex.from_tuples([
        [:a,:two,:baz],
        [:b,:one,:bar],
        [:b,:two,:bar],
        [:b,:two,:baz]
      ]))
    end

    it "stops a Range at the last tuple, and takes one with no end or no beginning" do
      expect([sparse[1..9], sparse[1..], sparse[..0]].map(&:to_a))
        .to eq([sparse.to_a.last(2), sparse.to_a.last(2), sparse.to_a.first(1)])
    end

    it "raises error when specifying invalid index" do
      expect { index[:a, :three] }.to raise_error IndexError
      expect { index[:a, :one, :xyz] }.to raise_error IndexError
      expect { index[:x] }.to raise_error IndexError
      expect { index[:x, :one] }.to raise_error IndexError
      expect { index[:x, :one, :bar] }.to raise_error IndexError
    end

    it "works with numerical first levels" do
      mi = DaruLite::MultiIndex.from_tuples([
        [2000, 'M'],
        [2000, 'F'],
        [2001, 'M'],
        [2001, 'F']
      ])

      expect(mi[2000]).to eq(DaruLite::MultiIndex.from_tuples([
        [2000, 'M'],
        [2000, 'F']
        ]))

      expect(mi[2000,'M']).to eq(0)
    end
  end

  describe "#to_a" do
    subject { index.to_a }

    it { is_expected.to eq(index_tuples) }

    it 'the returns array is not a variable of the index' do
      expect { subject << [:d, :one, :bar] }.not_to change { index.to_a }
    end
  end

  context "#include?" do
    it "checks if a completely specified tuple exists" do
      expect(index.include?([:a,:one,:bar])).to eq(true)
    end

    it "checks if a top layer incomplete tuple exists" do
      expect(index.include?([:a])).to eq(true)
    end

    it "checks if a middle layer incomplete tuple exists" do
      expect(index.include?([:a, :one])).to eq(true)
    end

    it "checks for non-existence of completely specified tuple" do
      expect(index.include?([:b, :two, :foo])).to eq(false)
    end

    it "checks for non-existence of a top layer incomplete tuple" do
      expect(index.include?([:d])).to eq(false)
    end

    it "checks for non-existence of a middle layer incomplete tuple" do
      expect(index.include?([:c, :three])).to eq(false)
    end

    it "flattens a nested tuple" do
      expect(index.include?([[:a], [:one, :bar]])).to eq(true)
    end

    it "is false for a key that is not a tuple" do
      expect(index.include?(:a)).to eq(false)
    end

    it "is false for an empty tuple" do
      expect(index.include?([])).to eq(false)
    end

    it "finds a tuple the index repeats" do
      repeated = described_class.from_tuples([[:a, 1], [:b, 1], [:a, 1]])

      expect(repeated.include?([:a, 1])).to eq(true)
    end

    context "with numeric levels" do
      let(:numeric) { described_class.from_tuples([[:a, 1], [:a, 2], [:b, 1]]) }

      it "matches levels with eql?, so 1.0 does not match 1" do
        expect([numeric.include?([:a, 1]), numeric.include?([:a, 1.0]), numeric.include?([:a])])
          .to eq([true, false, true])
      end
    end

    it "sees the remaining levels after #remove_layer" do
      expect(index.include?([:a, :one, :bar])).to eq(true)

      index.remove_layer(0)

      expect([index.include?([:one, :bar]), index.include?([:two, :foo])]).to eq([true, true])
    end

    it "sees the remaining levels of an incomplete tuple after #remove_layer" do
      expect(index.include?([:a, :one])).to eq(true)

      index.remove_layer(0)

      expect([index.include?([:a, :one]), index.include?([:one, :bar]), index.include?([:one])])
        .to eq([false, true, true])
    end

    it "is false (not NoMethodError) for a tuple longer than the levels" do
      expect(index.include?([:a, :one, :bar, :extra])).to eq(false)
    end

    it "is false (not NoMethodError) for a Range or an Enumerator" do
      expect([index.include?(1..2), index.include?(%i[a one bar].each)]).to eq([false, false])
    end

    it "finds a tuple holding an Array as a value" do
      expect([nested.include?([[:a, :b], :x]), nested.include?([[:a, :c], :x])]).to eq([true, false])
    end

    it "is false for an Array value on its own, which #pos does not find either" do
      expect(nested.include?([[:a, :b]])).to be false
      expect { nested.pos([[:a, :b]]) }.to raise_error(IndexError)
    end

    it "is false for an incomplete tuple whose values all exist but never together" do
      expect([sparse.include?([:a, :two]), sparse.include?([:a, :one])]).to eq([false, true])
    end

    it "gives the same answer on repeated checks of every length" do
      keys = [[:a], [:a, :one], [:a, :one, :bar], [:d], [:c, :three], [:b, :two, :foo]]

      expect(Array.new(2) { keys.map { |key| index.include?(key) } })
        .to all(eq([true, true, true, false, false, false]))
    end

    it "is false for a level value that no tuple holds" do
      expect([unused.include?([:c]), unused.include?([:c, :one]), unused.include?([:a, :one])])
        .to eq([false, false, true])
    end
  end

  context "#key" do
    it "returns the tuple of the specified number" do
      expect(index.key(3)).to eq([:a,:two,:baz])
    end

    it "returns nil for non-existent pointer number" do
      expect(index.key(100)).to be_nil
    end

    it "returns nil for a negative pointer number before the start" do
      expect(index.key(-100)).to be_nil
    end

    it "returns nil for a non-numeric argument" do
      expect(index.key(nil)).to be_nil
    end

    it "counts a negative pointer number from the end" do
      expect(index.key(-1)).to eq index.to_a.last
    end
  end

  context "#to_a" do
    it "returns tuples as an Array" do
      expect(index.to_a).to eq(index_tuples)
    end
  end

  describe "#is_values" do
    it "flags every position holding one of the tuples" do
      expect(index.is_values([:a, :one, :baz], [:c, :two, :bar]).to_a)
        .to eq([false, true] + [false] * 9 + [true])
    end
  end

  describe "#sort" do
    let(:index_tuples) { [[:a, 1], [:b, 1], [:a, 2]] }

    it "sorts the tuples ascending by default and stays a MultiIndex" do
      expect(index.sort).to eq(described_class.from_tuples([[:a, 1], [:a, 2], [:b, 1]]))
    end

    it "sorts descending" do
      expect(index.sort(ascending: false)).to eq(described_class.from_tuples([[:b, 1], [:a, 2], [:a, 1]]))
    end

    it "keeps the level names" do
      index.name = %w[letter number]

      expect(index.sort.name).to eq(%w[letter number])
    end
  end

  context "#dup" do
    it "completely duplicates the object" do
      duplicate = index.dup
      expect(duplicate)          .to eq(index)
      expect(duplicate.object_id).to_not eq(index.object_id)
    end

    it "shares the label arrays" do
      index.dup.labels.zip(index.labels) { |copy, original| expect(copy).to equal(original) }
    end

    it "finds tuples like the original, before and after the original's lookups" do
      before_lookup = index.dup
      index.pos(:b, :two, :bar)
      after_lookup = index.dup

      [before_lookup, after_lookup].each do |copy|
        expect(copy.pos(:b, :two, :bar)).to eq 5
        expect(copy.pos(:a, :one)).to eq [0, 1]
        expect(copy.include?([:c, :two, :foo])).to be true
      end
    end

    it "leaves the original whole when a layer of the copy is removed" do
      index.pos(:a, :one, :bar)
      copy = index.dup
      copy.remove_layer(0)

      expect(index.width).to eq 3
      expect(index.pos(:a, :one, :bar)).to eq 0
      expect(index.to_a).to eq index_tuples
    end

    it "renames independently" do
      named = described_class.from_tuples(index_tuples)
      named.name = %w[x y z]
      copy = named.dup
      copy.name = %w[p q r]

      expect(named.name).to eq %w[x y z]
    end
  end

  context "full tuple lookups" do
    it "finds no tuple whose components exist but were never indexed together" do
      expect(index.include?([:a, :one, :foo])).to be false
      expect { index.pos(:a, :one, :foo) }.to raise_error IndexError
    end

    it "keeps apart tuples made of the same level codes in another order" do
      idx = described_class.from_tuples([[:a, :y], [:b, :x]])

      expect(idx.pos(:a, :y)).to eq 0
      expect(idx.pos(:b, :x)).to eq 1
      expect(idx.include?([:a, :x])).to be false
    end

    it "returns positions the caller can change without changing the index" do
      idx = described_class.from_tuples([[:a, :x], [:a, :x], [:b, :y]])
      idx.positions_for([:a, :x]) << 2

      expect(idx.positions_for([:a, :x])).to eq [0, 1]
    end

    it "finds a tuple whose component is a level value of another level only" do
      expect(index.include?([:one, :a, :bar])).to be false
    end
  end

  context "#inspect" do
    context 'small index' do
      subject { index.inspect }

      it do
        is_expected.to eq %Q{
          |#<DaruLite::MultiIndex(12x3)>
          |   a one bar
          |         baz
          |     two bar
          |         baz
          |   b one bar
          |     two bar
          |         baz
          |     one foo
          |   c one bar
          |         baz
          |     two foo
          |         bar
        }.unindent
      end
    end

    context 'large index' do
      subject {
        DaruLite::MultiIndex.from_tuples(
          (1..100).map { |i| %w[a b c].map { |c| [i, c] } }.flatten(1)
        )
      }

      its(:inspect) { is_expected.to eq %Q{
        |#<DaruLite::MultiIndex(300x2)>
        |   1   a
        |       b
        |       c
        |   2   a
        |       b
        |       c
        |   3   a
        |       b
        |       c
        |   4   a
        |       b
        |       c
        |   5   a
        |       b
        |       c
        |   6   a
        |       b
        |       c
        |   7   a
        |       b
        | ... ...
        }.unindent
      }
    end

    context 'multi index with name' do
      subject {
        DaruLite::MultiIndex.new(
          levels: [[:a,:b,:c],[:one,:two],[:bar, :baz, :foo]],
          labels: [
            [0,0,0,0,1,1,1,1,2,2,2,2],
            [0,0,1,1,0,1,1,0,0,0,1,1],
            [0,1,0,1,0,0,1,2,0,1,2,0]], name: ['n1', 'n2', 'n3'])
      }

      its(:inspect) { is_expected.to start_with %Q{
        |#<DaruLite::MultiIndex(12x3)>
        |  n1  n2  n3
        }.unindent
      }
    end

    context 'multi index with name having empty string' do
      subject {
        DaruLite::MultiIndex.new(
                  levels: [[:a,:b,:c],[:one,:two],[:bar, :baz, :foo]],
                  labels: [
                    [0,0,0,0,1,1,1,1,2,2,2,2],
                    [0,0,1,1,0,1,1,0,0,0,1,1],
                    [0,1,0,1,0,0,1,2,0,1,2,0]], name: ['n1', 'n2', 'n3'])
      }
      before { subject.name = ['n1', '', 'n3'] }

      its(:inspect) { is_expected.to start_with %Q{
        |#<DaruLite::MultiIndex(12x3)>
        |  n1      n3
        }.unindent
      }
    end

  end

  context "#==" do
    it "returns false for unequal MultiIndex comparisons" do
      mi1 = DaruLite::MultiIndex.from_tuples([
        [:a, :one, :bar],
        [:a, :two, :baz],
        [:b, :one, :foo],
        [:b, :two, :bar]
        ])
      mi2 = DaruLite::MultiIndex.from_tuples([
        [:a, :two, :bar],
        [:b, :one, :foo],
        [:a, :one, :baz],
        [:b, :two, :baz]
        ])

      expect(mi1 == mi2).to eq(false)
    end
  end

  context "#values" do
    it "returns an array of indices in order" do
      mi = DaruLite::MultiIndex.from_tuples([
        [:a, :one, :bar],
        [:a, :two, :baz],
        [:b, :one, :foo],
        [:b, :two, :bar]
        ])

      expect(mi.values).to eq([0,1,2,3])
    end
  end

  context "#|" do
    before do
      @mi1 = DaruLite::MultiIndex.from_tuples([
        [:a, :one, :bar],
        [:a, :two, :baz],
        [:b, :one, :foo],
        [:b, :two, :bar]
        ])
      @mi2 = DaruLite::MultiIndex.from_tuples([
        [:a, :two, :bar],
        [:b, :one, :foo],
        [:a, :one, :baz],
        [:b, :two, :baz]
        ])
    end

    it "returns a union of two MultiIndex objects" do
      expect(@mi1 | @mi2).to eq(DaruLite::MultiIndex.new(
        levels: [[:a, :b], [:one, :two], [:bar, :baz, :foo]],
        labels: [
          [0, 0, 1, 1, 0, 0, 1],
          [0, 1, 0, 1, 1, 0, 1],
          [0, 1, 2, 0, 0, 1, 1]
        ])
      )
    end
  end

  context "#&" do
    before do
      @mi1 = DaruLite::MultiIndex.from_tuples([
        [:a, :one],
        [:a, :two],
        [:b, :two]
        ])
      @mi2 = DaruLite::MultiIndex.from_tuples([
        [:a, :two],
        [:b, :one],
        [:b, :three]
        ])
    end

    it "returns the intersection of two MI objects" do
      expect(@mi1 & @mi2).to eq(DaruLite::MultiIndex.from_tuples([
        [:a, :two],
      ]))
    end
  end

  context "#empty?" do
    it "returns true if nothing present in MultiIndex" do
      expect(DaruLite::MultiIndex.new(labels: [[]], levels: [[]]).empty?).to eq(true)
    end
  end

  context "#drop_left_level" do
    it "drops the leftmost level" do
      expect(
        DaruLite::MultiIndex.from_tuples([
          [:c,:one,:bar],
          [:c,:one,:baz],
          [:c,:two,:foo],
          [:c,:two,:bar]
        ]).drop_left_level).to eq(
          DaruLite::MultiIndex.from_tuples([
            [:one,:bar],
            [:one,:baz],
            [:two,:foo],
            [:two,:bar]
          ])
      )
    end
  end

  context 'other forms of tuple list representation' do
    let(:index) {
      DaruLite::MultiIndex.from_tuples [
        [:a,:one,:bar],
        [:a,:one,:baz],
        [:a,:two,:bar],
        [:a,:two,:baz],
        [:b,:one,:bar],
        [:b,:two,:bar],
        [:b,:two,:baz],
        [:b,:one,:foo],
        [:c,:one,:bar],
        [:c,:one,:baz],
        [:c,:two,:foo],
        [:c,:two,:bar]
      ]
    }

    context '#sparse_tuples' do
      subject { index.sparse_tuples }

      it { is_expected.to eq [
          [:a ,:one,:bar],
          [nil, nil,:baz],
          [nil,:two,:bar],
          [nil, nil,:baz],
          [:b ,:one,:bar],
          [nil,:two,:bar],
          [nil, nil,:baz],
          [nil,:one,:foo],
          [:c ,:one,:bar],
          [nil, nil,:baz],
          [nil,:two,:foo],
          [nil, nil,:bar]
      ]}
    end
  end

  context "#pos" do
    let(:idx) do
      described_class.from_tuples([
        [:b,:one,:bar],
        [:b,:two,:bar],
        [:b,:two,:baz],
        [:b,:one,:foo]
      ])
    end

    context "single index" do
      it { expect(idx.pos :b, :one, :bar).to eq 0 }
    end

    context "multiple indexes" do
      subject { idx.pos :b, :one }

      it { is_expected.to be_a Array }
      its(:size) { is_expected.to eq 2 }
      it { is_expected.to eq [0, 3] }
    end

    context "single positional index" do
      it { expect(idx.pos 0).to eq 0 }
    end

    context "multiple positional indexes" do
      subject { idx.pos 0, 1 }

      it { is_expected.to be_a Array }
      its(:size) { is_expected.to eq 2 }
      it { is_expected.to eq [0, 1] }
    end

    context "multiple tuple indexes" do
      subject { idx.pos [:b,:two,:bar], [:b,:one,:foo] }

      it { is_expected.to be_a Array }
      its(:size) { is_expected.to eq 2 }
      it { is_expected.to eq [1, 3] }
    end

    context "a duplicated tuple" do
      let(:idx) { described_class.from_tuples([[:p, :a], [:p, :b], [:p, :a]]) }

      it { expect(idx.pos([:p, :a])).to eq [0, 2] }
      it { expect(idx.pos(:p, :a)).to eq [0, 2] }
      it { expect(idx.pos([:p, :a], [:p, :b])).to eq [0, 2, 1] }
      it { expect(idx.pos(0..1)).to eq [0, 1] }
    end

    context "an incomplete tuple" do
      it { expect(sparse.pos(:b)).to eq [1, 2] }
      it { expect(sparse.pos(:b, :two)).to eq [1, 2] }
      it { expect(sparse.pos([:b, :two])).to eq [1, 2] }
      it { expect(sparse.pos(:a)).to eq [0] }
      it { expect(sparse.pos(:a, :one)).to eq [0] }

      it "gives the same positions on repeated calls, each in its own Array" do
        sparse.pos(:b) << 99

        expect(sparse.pos(:b)).to eq([1, 2])
      end
    end

    context "an Integer inside an Array" do
      it { expect(numbered.pos([7])).to eq [0, 2] }
      it { expect(numbered.pos([1])).to eq 1 }
    end

    context "no index" do
      it { expect(idx.pos).to eq [] }
    end

    context "a tuple followed by a value that is not one" do
      it { expect { sparse.pos([:a, :one, :bar], nil) }.to raise_error(IndexError) }
      it { expect(sparse.valid?([:a, :one, :bar], nil)).to be false }
    end

    context "an Integer that is a value of the first level" do
      let(:counted) { described_class.from_tuples([[0, 1], [1, 0], [1, 1], [2, 5]]) }

      it { expect(numbered.pos(7)).to eq [0, 2] }
      it { expect(numbered.pos(7, :x)).to eq 0 }
      it { expect(numbered.valid?(7)).to be true }
      it { expect(numbered.subset(7).to_a).to eq [[:x], [:z]] }
      it { expect(counted.pos(1)).to eq [1, 2] }
      it { expect(counted.pos(0, 1)).to eq 0 }

      it "is a position when no tuple starts with the key" do
        expect([numbered.pos(1), numbered.pos(0, 2), counted.pos(3), counted.pos(0, 2)]).to eq([1, [0, 2], 3, [0, 2]])
      end

      it "takes positions in #subset when no tuple starts with the key" do
        expect(numbered.subset(0, 2).to_a).to eq [[7, :x], [7, :z]]
      end
    end

    context "a position the index does not hold" do
      it { expect { sparse.pos(3) }.to raise_error(IndexError) }
      it { expect { sparse.pos([3]) }.to raise_error(IndexError) }
      it { expect { sparse.pos(0, 3) }.to raise_error(IndexError) }
      it { expect { sparse.pos(-4) }.to raise_error(IndexError) }
      it { expect { sparse[3] }.to raise_error(IndexError) }
      it { expect(sparse.valid?(3)).to be false }
      it { expect([sparse.pos(2), sparse.pos(-3), sparse.pos(0, 2)]).to eq([2, -3, [0, 2]]) }
    end

    context "a Range inside an Array" do
      it { expect { sparse.pos([5..9]) }.to raise_error(IndexError) }
      it { expect { sparse.pos([0..]) }.to raise_error(IndexError) }
      it { expect(sparse.valid?([5..9])).to be false }
    end

    context "an Array as a level value" do
      it { expect(nested.pos([[:a, :b], :x])).to eq [0, 2] }
      it { expect(nested.pos([:c, :y])).to eq 1 }
    end

    # TODO: Add specs for IndexError
  end

  context "#positions_for" do
    let(:idx) do
      described_class.from_tuples([
        [:b, :one, :bar],
        [:b, :two, :bar],
        [:b, :two, :baz],
        [:b, :one, :foo]
      ])
    end

    it "returns all matching positions for a partial key" do
      expect(idx.positions_for([:b, :one])).to eq([0, 3])
    end

    it "returns a single-element array for a full unique tuple" do
      expect(idx.positions_for([:b, :one, :bar])).to eq([0])
    end

    it "returns every position for duplicate tuples" do
      dup_idx = described_class.from_tuples([
        [:weighted_count, 'Wave'],
        [:weighted_count, 'Wave'],
        [:percentage, 'Wave'],
        [:percentage, 'Wave']
      ])

      expect(dup_idx.positions_for([:weighted_count, 'Wave'])).to eq([0, 1])
      expect(dup_idx.positions_for([:weighted_count])).to eq([0, 1])
    end

    it "raises IndexError for a non-existent key" do
      expect { idx.positions_for([:z]) }.to raise_error(IndexError)
    end

    it "raises IndexError (not NoMethodError) for a key longer than the levels" do
      expect { idx.positions_for([:b, :one, :bar, :extra]) }.to raise_error(IndexError)
    end

    it "returns positions in ascending order when the matches are not next to each other" do
      scattered = described_class.from_tuples([[:a, :x, 1], [:b, :x, 1], [:a, :y, 1], [:b, :y, 1], [:a, :x, 2]])

      expect(scattered.positions_for([:a])).to eq([0, 2, 4])
      expect(scattered.positions_for([:a, :x])).to eq([0, 4])
      expect(scattered.positions_for([:b, :y])).to eq([3])
    end

    it "returns no position when the values all exist but never together" do
      expect(idx.positions_for([:b, :one, :baz])).to eq([])
      expect(sparse.positions_for([:a, :two])).to eq([])
    end

    it "does not match on the last values alone when the first ones never go together" do
      expect(sparse.positions_for([:a, :two, :bar])).to eq([])
      expect { sparse[:a, :two, :bar] }.to raise_error(IndexError)
      expect { sparse.pos(:a, :two, :bar) }.to raise_error(IndexError)
      expect(sparse.valid?(:a, :two, :bar)).to eq(false)
    end

    it "returns no position for an empty key" do
      expect(idx.positions_for([])).to eq([])
    end

    it "does not match other tuples through a level value that no tuple holds" do
      expect(unused.positions_for([:c])).to eq([])
      expect(unused.positions_for([:c, :one])).to eq([])
      expect { unused[:c, :one] }.to raise_error(IndexError)
      expect { unused[:c] }.to raise_error(IndexError)
    end

    it "keeps a copy's lookups when a layer is removed from the original" do
      idx.positions_for([:b, :one])
      copy = idx.dup

      idx.remove_layer(0)

      expect(copy.positions_for([:b, :one])).to eq([0, 3])
      expect(copy.positions_for([:b, :two, :baz])).to eq([2])
      expect(idx.positions_for([:one])).to eq([0, 3])
    end

    it "returns the same positions on repeated lookups" do
      expect(Array.new(3) { idx.positions_for([:b, :two]) }).to all(eq([1, 2]))
    end

    it "is not affected by a caller mutating a returned array" do
      idx.positions_for([:b, :one]) << 99

      expect(idx.positions_for([:b, :one])).to eq([0, 3])
    end

    it "is not affected by a caller mutating the key it looked up" do
      idx = described_class.from_tuples([%w[a x], %w[b y]])
      key = ['a']
      idx.positions_for(key)
      key[0] << 'zz'

      expect(idx.positions_for(['a'])).to eq([0])
      expect { idx.positions_for(['azz']) }.to raise_error(IndexError)
    end

    it "reflects a layer removed after a lookup" do
      expect(idx.positions_for([:b, :one])).to eq([0, 3])

      idx.remove_layer(0)

      expect(idx.positions_for([:one])).to eq([0, 3])
      expect { idx.positions_for([:b]) }.to raise_error(IndexError)
      expect(idx.to_a).to eq([[:one, :bar], [:two, :bar], [:two, :baz], [:one, :foo]])
    end
  end

  context "#position_of" do
    it "is the position of a tuple the index holds once" do
      expect(index.position_of([:b, :one, :foo])).to eq(7)
    end

    it "is every position of a tuple the index repeats, in an Array of its own" do
      repeated = described_class.from_tuples([[:p, :a], [:p, :b], [:p, :a]])
      repeated.position_of([:p, :a]) << 99

      expect(repeated.position_of([:p, :a])).to eq([0, 2])
    end

    it "is the positions of the tuples an incomplete tuple starts" do
      expect(index.position_of([:b, :two])).to eq([5, 6])
      expect(sparse.position_of([:a])).to eq([0])
    end

    it "is nil for a tuple the index does not include" do
      expect(index.position_of([:z, :one, :bar])).to be_nil
      expect(sparse.position_of([:a, :two, :bar])).to be_nil
      expect(unused.position_of([:c, :one])).to be_nil
      expect(index.position_of([:a, :one, :bar, :more])).to be_nil
      expect(index.position_of([])).to be_nil
    end

    it "is nil for what is not a tuple, a position among them" do
      expect(index.position_of(:a)).to be_nil
      expect(index.position_of(0)).to be_nil
      expect(index.position_of([0])).to be_nil
    end

    it "reads an Integer the first level holds as a value" do
      expect(numbered.position_of([7])).to eq([0, 2])
      expect(numbered.position_of([7, :z])).to eq(2)
    end

    it "finds a tuple that holds an Array as a value" do
      expect(nested.position_of([[:a, :b], :x])).to eq([0, 2])
      expect(nested.position_of([:c, :y])).to eq(1)
    end

    it "gives what #pos gives wherever #include? is true" do
      keys = index_tuples + [[:a], [:b, :two], [:z], [:a, :zzz], [], [:a, :one, :bar, :more], :a, 0, nil]

      keys.each do |key|
        expect(index.position_of(key)).to eq(index.include?(key) ? index.pos(key) : nil)
      end
    end
  end

  context ".from_arrays" do
    it "keeps values that are == but not eql? apart" do
      idx = described_class.from_arrays([[1, 1.0], [:a, :b]])

      expect(idx.to_a.map { |tuple| tuple.first.class }).to eq([Integer, Float])
    end
  end

  context "#subset" do
    let(:idx) do
      described_class.from_tuples([
        [:b, :one, :bar],
        [:b, :two, :bar],
        [:b, :two, :baz],
        [:b, :one, :foo]
      ])
    end

    context "multiple indexes" do
      subject { idx.subset :b, :one }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [[:bar], [:foo]] }
    end

    context "multiple positional indexes" do
      subject { idx.subset 0, 1 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [[:b, :one, :bar], [:b, :two, :bar]] }
    end

    context "multiple tuple indexes" do
      subject { idx.subset [:b,:two,:bar], [:b,:one,:foo] }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [[:b,:two,:bar], [:b,:one,:foo]] }
    end

    context "a single value" do
      subject { idx.subset :b }

      its(:to_a) { is_expected.to eq [[:one, :bar], [:two, :bar], [:two, :baz], [:one, :foo]] }
    end

    context "positions counted from the end" do
      subject { idx.subset(-1, 0) }

      its(:to_a) { is_expected.to eq [[:b, :one, :foo], [:b, :one, :bar]] }
    end

    context "an Integer that is a value of the first level" do
      it { expect(numbered.subset(7).to_a).to eq [[:x], [:z]] }
    end

    context "a Range of positions" do
      it { expect(idx.subset(1..2).to_a).to eq [[:b, :two, :bar], [:b, :two, :baz]] }
    end

    context "values no tuple starts with" do
      it { expect { idx.subset(:b, :three) }.to raise_error(IndexError) }
      it { expect { sparse.subset(:a, :two) }.to raise_error(IndexError) }
    end

    it "does not carry the level names" do
      idx.name = %w[k1 k2 k3]

      expect(idx.subset(:b, :one).name).to be_nil
      expect(idx.subset(0, 1).name).to be_nil
    end

    # TODO: Checks for invalid indexes
  end

  context "at" do
    let(:idx) do
      described_class.from_tuples([
        [:b, :one, :bar],
        [:b, :two, :bar],
        [:b, :two, :baz],
        [:b, :one, :foo]
      ])
    end

    context "single position" do
      it { expect(idx.at 2).to eq [:b, :two, :baz] }
    end

    context "multiple positions" do
      subject { idx.at 1, 2 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [[:b, :two, :bar],
        [:b, :two, :baz]] }
    end

    context "range" do
      subject { idx.at 1..2 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [[:b, :two, :bar],
        [:b, :two, :baz]] }
    end

    context "range with negative integers" do
      subject { idx.at 1..-2 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [[:b, :two, :bar],
        [:b, :two, :baz]] }
    end

    context "rangle with single element" do
      subject { idx.at 1..1 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 1 }
      its(:to_a) { is_expected.to eq [[:b, :two, :bar]] }
    end

    context "invalid position" do
      it { expect { idx.at 4 }.to raise_error IndexError }
    end

    context "invalid positions" do
      it { expect { idx.at 2, 4 }.to raise_error IndexError }
    end

    context "negative position before the start" do
      it { expect { idx.at(-5) }.to raise_error IndexError, '-5 is not a valid position.' }
    end

    context "range past the end" do
      subject { idx.at 2..9 }

      it { is_expected.to be_a described_class }
      its(:to_a) { is_expected.to eq [[:b, :two, :baz], [:b, :one, :foo]] }
    end

    [4..9, 6..9].each do |range|
      context "range #{range} starting at or past the end" do
        subject { idx.at range }

        it { is_expected.to be_a described_class }
        it { is_expected.to be_empty }
        its(:levels) { is_expected.to eq idx.levels }
      end
    end

    context "unknown position type" do
      it { expect { idx.at [:b, :one, :bar] }.to raise_error ArgumentError, 'Unknown position type.' }
    end

    context "with level names" do
      before { idx.name = %i[first second third] }

      it { expect(idx.at(0, 1).name).to eq %i[first second third] }
    end

    context "repeated position" do
      subject { idx.at 0, 0 }

      its(:to_a) { is_expected.to eq [[:b, :one, :bar], [:b, :one, :bar]] }
    end
  end

  context "#add" do
    let(:idx) do
      described_class.from_tuples [
        [:a, :one, :bar],
        [:a, :two, :bar],
        [:b, :two, :baz],
        [:b, :one, :foo]
      ]
    end

    context "single index" do
      subject { idx.add :b, :two, :baz }

      its(:to_a) { is_expected.to eq [
        [:a, :one, :bar],
        [:a, :two, :bar],
        [:b, :two, :baz],
        [:b, :one, :foo],
        [:b, :two, :baz]] }
    end
  end

  context "#valid?" do
    let(:idx) do
      described_class.from_tuples [
        [:a, :one, :bar],
        [:a, :two, :bar],
        [:b, :two, :baz],
        [:b, :one, :foo]
      ]
    end

    context "single index" do
      it { expect(idx.valid? :a, :one, :bar).to eq true }
      it { expect(idx.valid? :b, :two, :three).to eq false }
    end

    context "multiple indexes" do
      it { expect(idx.valid? :a, :one).to eq true }
      it { expect(idx.valid? :a, :three).to eq false }
    end
  end

  context '#to_df' do
    let(:idx) do
      described_class.from_tuples([
        %w[a one bar],
        %w[a two bar],
        %w[b two baz],
        %w[b one foo]
      ]).tap { |idx| idx.name = %w[col1 col2 col3] }
    end

    subject { idx.to_df }
    it { is_expected.to eq DaruLite::DataFrame.new(
           'col1' => %w[a a b b],
           'col2' => %w[one two two one],
           'col3' => %w[bar bar baz foo]
    )}
  end

  describe '#delete_at' do
    subject { index.delete_at(3)}

    let(:index) do
      DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :two], [:b, :one], [:b, :two], [:c, :one]])
    end
    let(:expected_index) do
      DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :two], [:b, :one], [:c, :one]])
    end

    it { is_expected.to eq(expected_index) }

    context 'when it deletes the only element' do
      subject { DaruLite::MultiIndex.from_tuples([[:a, :one]]).delete_at(0) }

      it { is_expected.to be_a(DaruLite::MultiIndex) }
      it { is_expected.to be_empty }
      its(:size) { is_expected.to eq(0) }
      its(:levels) { is_expected.to eq([[:a], [:one]]) }
      its(:sparse_tuples) { is_expected.to eq([]) }
    end
  end

  describe '#to_df' do
    let(:index) { DaruLite::MultiIndex.from_tuples([[:a, :one], [:b, :two]]) }

    it 'names the vectors by level position when the index has no name' do
      expect(index.to_df).to eq(DaruLite::DataFrame.new({ 0 => [:a, :b], 1 => [:one, :two] }))
    end

    it 'gives a frame with no rows and one vector per level for an empty index' do
      empty = index.reorder([])
      empty.name = %w[letter word]

      expect(empty.to_df.shape).to eq([0, 2])
      expect(empty.to_df.vectors.to_a).to eq(%w[letter word])
    end
  end

  describe '#reorder' do
    let(:index) do
      DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :two], [:b, :one]]).tap { |i| i.name = %i[l1 l2] }
    end

    [[2, 0], []].each do |positions|
      it "leaves the original's names alone when a layer of the result for #{positions} is removed" do
        index.reorder(positions).remove_layer(0)

        expect(index.name).to eq %i[l1 l2]
      end
    end

    context 'with positions' do
      subject { index.reorder([2, 0]) }

      it { is_expected.to eq(DaruLite::MultiIndex.from_tuples([[:b, :one], [:a, :one]])) }
      its(:name) { is_expected.to eq(%i[l1 l2]) }
    end

    context 'with no positions' do
      subject { index.reorder([]) }

      its(:size) { is_expected.to eq(0) }
      its(:name) { is_expected.to eq(%i[l1 l2]) }
    end
  end
end
