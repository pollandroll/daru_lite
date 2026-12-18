require 'spec_helper.rb'

describe DaruLite::Index do
  let(:index) { described_class.new(keys) }
  let(:keys) { ['one', 'two', 'three'] }

  context ".new" do
    it "creates an Index object if Index-like data is supplied" do
      i = DaruLite::Index.new [:one, 'one', 1, 2, :two]
      expect(i.class).to eq(DaruLite::Index)
      expect(i.to_a) .to eq([:one, 'one', 1, 2, :two])
    end

    it "creates a MultiIndex if tuples are supplied" do
      i = DaruLite::Index.new([
        [:b,:one,:bar],
        [:b,:two,:bar],
        [:b,:two,:baz],
        [:b,:one,:foo]
      ])

      expect(i.class).to eq(DaruLite::MultiIndex)
      expect(i.levels).to eq([[:b], [:one, :two], [:bar, :baz, :foo]])
      expect(i.labels).to eq([[0,0,0,0],[0,1,1,0],[0,0,1,2]])
    end

    it "creates a plain Index if date-like objects specified" do
      i = DaruLite::Index.new([
        DateTime.new(2012,2,4), DateTime.new(2012,2,5), DateTime.new(2012,2,6)])
      expect(i.class).to eq(DaruLite::Index)
      expect(i.to_a).to eq([DateTime.new(2012,2,4), DateTime.new(2012,2,5), DateTime.new(2012,2,6)])
    end

    context "create an Index with name" do
      context 'if no name is set' do
        subject { DaruLite::Index.new [:a, :b, :c]  }
        its(:name) { is_expected.to be_nil }
      end

      context 'correctly return the index name' do
        subject { DaruLite::Index.new [:a, :b, :c], name: 'index_name'  }
        its(:name) { is_expected.to eq 'index_name' }
      end

      context "set new index name" do
        subject {
          DaruLite::Index.new([:a, :b, :c], name: 'index_name') }
        before { subject.name = 'new_name'}
        its(:name) { is_expected.to eq 'new_name' }
      end
    end
  end

  describe '.from_labels' do
    it 'builds an Index of the labels' do
      expect(described_class.from_labels(keys)).to eq(described_class.new(keys))
    end

    it 'builds an empty Index from no labels' do
      expect(described_class.from_labels([])).to eq(described_class.new([]))
    end

    it 'builds a MultiIndex from tuples, like .new' do
      expect(described_class.from_labels([[:a, 1], [:b, 2]])).to eq(DaruLite::MultiIndex.from_tuples([[:a, 1], [:b, 2]]))
    end
  end

  context "#initialize" do
    it "creates an Index from Array" do
      idx = DaruLite::Index.new ['speaker', 'mic', 'guitar', 'amp']

      expect(idx.to_a).to eq(['speaker', 'mic', 'guitar', 'amp'])
    end

    it "creates an Index from Range" do
      idx = DaruLite::Index.new 1..5

      expect(idx).to eq(DaruLite::Index.new [1, 2, 3, 4, 5])
    end

    it "raises ArgumentError on invalid input type" do
      expect { DaruLite::Index.new 'foo' }.to raise_error ArgumentError
    end

    it "keeps its String labels apart from the caller's" do
      labels = [+'a', +'b']
      idx = DaruLite::Index.new(labels)
      labels.first << 'x'

      expect(idx.to_a).to eq %w[a b]
      expect(idx.to_a).to all(be_frozen)
      expect(idx['a']).to eq 0
    end

    it "accepts all sorts of objects for Indexing" do
      idx = DaruLite::Index.new [:a, 'a', :hello, '23', 23]

      expect(idx.to_a).to eq([:a, 'a', :hello, '23', 23])
    end
  end

  context '#key' do
    subject(:idx) { DaruLite::Index.new ['speaker', 'mic', 'guitar', 'amp'] }

    it 'returns key by position' do
      expect(idx.key(2)).to eq 'guitar'
    end

    it 'returns nil on too large pos' do
      expect(idx.key(20)).to be_nil
    end

    it 'returns nil on wrong arg type' do
      expect(idx.key(nil)).to be_nil
    end
  end

  context '#sort' do
    let(:asc) { index.sort }
    let(:desc) { index.sort(ascending: false) }

    it 'keeps the name' do
      index = DaruLite::Index.new [3, 1, 2], name: 'x'

      expect(index.sort.name).to eq 'x'
    end

    context 'string index' do
      let(:index) { DaruLite::Index.new ['mic', 'amp', 'guitar', 'speaker'] }
      specify { expect(asc).to eq DaruLite::Index.new ['amp', 'guitar', 'mic',
       'speaker'] }
      specify { expect(desc).to eq DaruLite::Index.new ['speaker', 'mic', 'guitar',
       'amp'] }
    end

    context 'number index' do
      let(:index) { DaruLite::Index.new [100, 99, 101, 1, 2]  }
      specify { expect(asc).to eq DaruLite::Index.new [1, 2, 99, 100, 101] }
      specify { expect(desc).to eq DaruLite::Index.new [101, 100, 99, 2, 1] }
    end
  end

  context "#size" do
    it "correctly returns the size of the index" do
      idx = DaruLite::Index.new ['speaker', 'mic', 'guitar', 'amp']

      expect(idx.size).to eq(4)
    end
  end

  context "#valid?" do
    let(:idx) { DaruLite::Index.new [:a, :b, :c] }

    context "single index" do
      it { expect(idx.valid? 2).to eq true }
      it { expect(idx.valid? :d).to eq false }
    end

    context "multiple indexes" do
      it { expect(idx.valid? :a, 1).to eq true }
      it { expect(idx.valid? :a, 3).to eq false }
    end

    context "numeric labels" do
      let(:idx) { DaruLite::Index.new [10, 20, 30] }

      it "matches a label equal to an integer one" do
        expect(idx.valid?(10.0)).to eq true
      end

      it "takes a number below the size as a position" do
        expect(idx.valid?(1)).to eq true
      end

      it "rejects a number that is neither a label nor a position" do
        expect(idx.valid?(40)).to eq false
      end

      it "matches a complex number equal to a label" do
        expect(idx.valid?(Complex(10, 0))).to eq true
      end

      it "rejects a complex number that is not a label" do
        expect(idx.valid?(Complex(1, 1))).to eq false
      end
    end
  end

  context '#inspect' do
    context 'small index' do
      subject { DaruLite::Index.new ['one', 'two', 'three']  }
      its(:inspect) { is_expected.to eq "#<DaruLite::Index(3): {one, two, three}>" }
    end

    context 'large index' do
      subject { DaruLite::Index.new ('a'..'z').to_a  }
      its(:inspect) { is_expected.to eq "#<DaruLite::Index(26): {a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q, r, s, t ... z}>" }
    end

    context 'index with name' do
      subject { DaruLite::Index.new ['one', 'two', 'three'], name: 'number'  }
      its(:inspect) { is_expected.to eq "#<DaruLite::Index(3): number {one, two, three}>" }
    end
  end

  describe "#to_a" do
    subject { index.to_a }

    it { is_expected.to eq(keys) }

    it 'the returns array is not a variable of the index' do
      expect { subject << 'four' }.not_to change { index.to_a }
    end
  end

  context "#&" do
    before :each do
      @left = DaruLite::Index.new [:miles, :geddy, :eric]
      @right = DaruLite::Index.new [:geddy, :richie, :miles]
    end

    it "intersects 2 indexes and returns an Index" do
      expect(@left & @right).to eq(DaruLite::Index.new([:miles, :geddy]))
    end

    it "intersects an Index and an Array to return an Index" do
      expect(@left & [:bob, :geddy, :richie]).to eq(DaruLite::Index.new([:geddy]))
    end
  end

  context "#|" do
    before :each do
      @left = DaruLite::Index.new [:miles, :geddy, :eric]
      @right = DaruLite::Index.new [:bob, :jimi, :richie]
    end

    it "unions 2 indexes and returns an Index" do
      expect(@left | @right).to eq(DaruLite::Index.new([:miles, :geddy, :eric, :bob, :jimi, :richie]))
    end

    it "unions an Index and an Array to return an Index" do
      expect(@left | [:bob, :jimi, :richie]).to eq(DaruLite::Index.new([:miles, :geddy, :eric,
        :bob, :jimi, :richie]))
    end
  end

  context "#[]" do
    before do
      @id = DaruLite::Index.new [:one, :two, :three, :four, :five, :six, :seven]
      @mixed_id = DaruLite::Index.new ['a','b','c',:d,:a,8,3,5]
    end

    it "works with ranges" do
      expect(@id[:two..:five]).to eq([1, 2, 3, 4])

      expect(@mixed_id['a'..'c']).to eq([0, 1, 2])

      # returns nil if a bound is not a label of an unsorted index
      expect(@mixed_id.slice('d', 5)).to be_nil
      expect(@mixed_id.slice('c', 6)).to be_nil

      # returns positions till the end without an end
      expect(@mixed_id.slice('c', nil)).to eq([2, 3, 4, 5, 6, 7])
    end

    context "with a range on an unsorted index" do
      let(:idx) { described_class.new [:a, :c, :b, :d] }

      it { expect(idx[:c..:b]).to eq [1, 2] }
      it { expect(idx[:b..:c]).to eq [] }
      it { expect(idx[:c..]).to eq [1, 2, 3] }
      it { expect(idx[..:b]).to eq [0, 1, 2] }

      it "returns nil for an unknown end" do
        expect(idx[:c..:zz]).to be_nil
      end

      it "returns nil for an unknown start" do
        expect(idx[:zz..:b]).to be_nil
        expect(idx[:zz..]).to be_nil
      end
    end

    context "with a range on a sorted index" do
      let(:idx) { described_class.new ['a', 'b', 'c', 'd'] }

      it "places an unknown end where it would sort" do
        expect(idx['b'..'zz']).to eq [1, 2, 3]
        expect(idx['a'..'bb']).to eq [0, 1]
      end

      it "places an unknown start where it would sort" do
        expect(idx['0'..'b']).to eq [0, 1]
        expect(idx['bb'..'c']).to eq [2]
        expect(idx['zz'..'c']).to eq []
      end

      it "returns nil for a bound that does not compare with the labels" do
        expect(idx[:a..:b]).to be_nil
      end
    end

    context "with a range on a descending index" do
      let(:idx) { described_class.new ['d', 'c', 'b', 'a'] }

      it "places unknown bounds where they would sort" do
        expect(idx['zz'..'b']).to eq [0, 1, 2]
        expect(idx['cc'..'bb']).to eq [1]
        expect(idx['c'..'0']).to eq [1, 2, 3]
      end
    end

    context "with an integer range on integer labels" do
      it "reads the bounds as labels" do
        idx = described_class.new [3, 2, 1, 0]

        expect(idx[2..1]).to eq [1, 2]
        expect(idx[1..2]).to eq []
      end

      it "places bounds that are not labels where they would sort" do
        idx = described_class.new [10, 20, 30]

        expect(idx[15..25]).to eq [1]
        expect(idx[0..1]).to eq []
      end
    end

    it "returns multiple keys if specified multiple indices" do
      expect(@id[:one, :two, :four, :five]).to eq([0, 1, 3, 4])
      expect(@mixed_id[0,5,3,2]).to eq([nil, 7, 6, nil])
    end

    it "returns nil for invalid indexes" do
      expect(@id[:four]).to eq(3)
      expect(@id[3]).to be_nil
    end

    it "returns correct index position for mixed index" do
      expect(@mixed_id[8]).to eq(5)
      expect(@mixed_id['c']).to eq(2)
    end
  end

  describe "#position_of" do
    let(:labelled) { described_class.new([:a, 5, 0..1, nil]) }

    it "is the position of a label" do
      expect(labelled.position_of(:a)).to eq(0)
      expect(labelled.position_of(5)).to eq(1)
      expect(labelled.position_of(0..1)).to eq(2)
      expect(labelled.position_of(nil)).to eq(3)
    end

    it "is nil for what is not a label, a position among them" do
      expect(labelled.position_of(:z)).to be_nil
      expect(labelled.position_of(0)).to be_nil
      expect(labelled.position_of(5.0)).to be_nil
      expect(labelled.position_of(1..2)).to be_nil
    end

    it "reads the labels 0...size without a table" do
      numbered = described_class.new(3)

      expect([0, 2, 3, -1, 1.0].map { |label| numbered.position_of(label) }).to eq([0, 2, nil, nil, nil])
    end
  end

  context "#pos" do
    let(:idx) { described_class.new [:a, :b, 1, 2] }

    context "single index" do
      it { expect(idx.pos :a).to eq 0 }
    end

    context "multiple indexes" do
      subject { idx.pos :a, 1 }

      it { is_expected.to be_a Array }
      its(:size) { is_expected.to eq 2 }
      it { is_expected.to eq [0, 2] }
    end

    context "single positional index" do
      it { expect(idx.pos 0).to eq 0 }
    end

    context "multiple positional index" do
      subject { idx.pos 0, 3 }

      it { is_expected.to be_a Array }
      its(:size) { is_expected.to eq 2 }
      it { is_expected.to eq [0, 3] }
    end

    context "range" do
      subject { idx.pos 1..3 }

      it { is_expected.to be_a Array }
      its(:size) { is_expected.to eq 3 }
      it { is_expected.to eq [1, 2, 3] }
    end

    context "range that covers a single label" do
      it { expect(idx.pos :b..:b).to eq [1] }
      it { expect(described_class.new(['a', 'b']).pos('a'..'ab')).to eq [0] }
    end

    context "range with an unknown label" do
      let(:idx) { described_class.new [:a, :c, :b, :d] }

      it { expect { idx.pos :c..:zz }.to raise_error(IndexError, /:zz/) }
      it { expect { idx.pos :zz..:b }.to raise_error(IndexError, /:zz/) }
      it { expect { idx.pos :zz.. }.to raise_error(IndexError, /:zz/) }
    end

    context "range with unknown labels on a sorted index" do
      let(:idx) { described_class.new [:a, :b, :c, :d] }

      it { expect(idx.pos :b..:zz).to eq [1, 2, 3] }
      it { expect(idx.pos :zz..:c).to eq [] }
    end

    context "integer range whose bounds are labels" do
      let(:idx) { described_class.new [3, 2, 1, 0] }

      it { expect(idx.pos 2..1).to eq [1, 2] }
      it { expect(idx.pos 1..2).to eq [] }
      it { expect(idx.pos 1..).to eq [2, 3] }
    end

    context "integer range whose bounds are not both labels" do
      let(:idx) { described_class.new [10, 20, 30] }

      it { expect(idx.pos 0..1).to eq [0, 1] }
      it { expect(idx.pos 10..20).to eq [0, 1] }
      it { expect(idx.pos 1..).to eq [1, 2] }
      it { expect(idx.pos 5..9).to eq [] }
    end
  end

  context "#subset" do
    let(:idx) { described_class.new [:a, :b, 1, 2] }

    context "multiple indexes" do
      subject { idx.subset :a, 1 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [:a, 1] }
    end

    context "multiple positional indexes" do
      subject { idx.subset 0, 3 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [:a, 2] }
    end

    context "range" do
      subject { idx.subset 1..3 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 3 }
      its(:to_a) { is_expected.to eq [:b, 1, 2] }
    end
  end

  describe "#subset_slice" do
    let(:idx) { described_class.new [:a, :b, :c, :d] }

    it { expect(idx.subset_slice(:b, :c).to_a).to eq [:b, :c] }
    it { expect(idx.subset_slice(1, 2).to_a).to eq [:b, :c] }

    context "without an end" do
      it { expect(idx.subset_slice(:b).to_a).to eq [:b, :c, :d] }
    end

    context "with an unknown label on an unsorted index" do
      let(:idx) { described_class.new [:a, :c, :b, :d] }

      it { expect { idx.subset_slice(:c, :zz) }.to raise_error(IndexError, /:zz/) }
      it { expect { idx.subset_slice(:zz, :b) }.to raise_error(IndexError, /:zz/) }
    end

    context "with integer labels" do
      let(:idx) { described_class.new [3, 2, 1, 0] }

      it { expect(idx.subset_slice(2, 1).to_a).to eq [2, 1] }
      it { expect(idx.subset_slice(1, 2).to_a).to eq [] }
    end
  end

  context "#at" do
    let(:idx) { described_class.new [:a, :b, 1 ] }

    context "single position" do
      it { expect(idx.at 1).to eq :b }
    end

    context "multiple positions" do
      subject { idx.at 1, 2 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [:b, 1] }
    end

    context "range" do
      subject { idx.at 1..2 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [:b, 1] }
    end

    context "range with negative integer" do
      subject { idx.at 1..-1 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 2 }
      its(:to_a) { is_expected.to eq [:b, 1] }
    end

    context "rangle with single element" do
      subject { idx.at 1..1 }

      it { is_expected.to be_a described_class }
      its(:size) { is_expected.to eq 1 }
      its(:to_a) { is_expected.to eq [:b] }
    end

    context "invalid position" do
      it { expect { idx.at 3 }.to raise_error IndexError }
    end

    context "invalid positions" do
      it { expect { idx.at 2, 3 }.to raise_error IndexError }
    end

    context "negative position before the start" do
      it { expect { idx.at(-4) }.to raise_error IndexError, '-4 is not a valid position.' }
    end

    context "range past the end" do
      subject { idx.at 1..9 }

      it { is_expected.to eq described_class.new([:b, 1]) }
    end

    context "range starting past the end" do
      subject { idx.at 5..9 }

      it { is_expected.to be_a described_class }
      it { is_expected.to be_empty }
    end

    context "unknown position type" do
      it { expect { idx.at :a }.to raise_error ArgumentError, 'Unknown position type.' }
    end

    context "with a name" do
      before { idx.name = :letters }

      it { expect(idx.at(0, 1).name).to eq :letters }
    end

    context "range starting before the start" do
      subject { idx.at(-5..1) }

      it { is_expected.to eq described_class.new([:a, :b]) }
    end

    context "repeated position" do
      it 'raises because an Index cannot repeat a label' do
        expect { idx.at(0, 1, -3) }.to raise_error ArgumentError, /position 0 is given more than once/
      end
    end
  end

  describe "#normalize_positions" do
    let(:idx) { described_class.new [:a, :b, 1] }

    it { expect(idx.normalize_positions(1)).to eq 1 }
    it { expect(idx.normalize_positions(-3)).to eq 0 }
    it { expect(idx.normalize_positions(0, -1)).to eq [0, 2] }
    it { expect(idx.normalize_positions(1..-1)).to eq [1, 2] }
    it { expect(idx.normalize_positions(1..9)).to eq [1, 2] }
    it { expect(idx.normalize_positions(5..9)).to eq [] }
    it { expect(idx.normalize_positions(-5..1)).to eq [0, 1] }
    it { expect(idx.normalize_positions(-99..-50)).to eq [] }
    it { expect(idx.normalize_positions(0..-9)).to eq [] }
    it { expect(idx.normalize_positions(0...2)).to eq [0, 1] }
    it { expect(idx.normalize_positions(1..)).to eq [1, 2] }
    it { expect(idx.normalize_positions(..1)).to eq [0, 1] }
    it { expect(idx.normalize_positions(-2...)).to eq [1, 2] }
    it { expect(idx.normalize_positions).to eq [] }
    it { expect { idx.normalize_positions(3) }.to raise_error IndexError, '3 is not a valid position.' }
    it { expect { idx.normalize_positions(-4) }.to raise_error IndexError, '-4 is not a valid position.' }
    it { expect { idx.normalize_positions(0, -4) }.to raise_error IndexError, '-4 is not a valid position.' }
    it { expect { idx.normalize_positions(:a) }.to raise_error ArgumentError, 'Unknown position type.' }
    it { expect { idx.normalize_positions(:a..:b) }.to raise_error ArgumentError, 'Unknown position type.' }
    it { expect { idx.normalize_positions(0.5, 1) }.to raise_error ArgumentError, 'Unknown position type.' }
    it { expect { idx.normalize_positions(:x, :y) }.to raise_error ArgumentError, 'Unknown position type.' }
    it { expect { idx.normalize_positions(nil, 0) }.to raise_error ArgumentError, 'Unknown position type.' }
    it { expect { idx.normalize_positions(0..1, 2) }.to raise_error ArgumentError, 'Unknown position type.' }
  end

  describe "#normalize_position_list" do
    let(:idx) { described_class.new [:a, :b, 1] }

    it { expect(idx.normalize_position_list([1])).to eq [1] }
    it { expect(idx.normalize_position_list([0, -1])).to eq [0, 2] }
    it { expect(idx.normalize_position_list(-1)).to eq [2] }
    it { expect(idx.normalize_position_list(1..9)).to eq [1, 2] }
    it { expect(idx.normalize_position_list(0..-1)).to eq [0, 1, 2] }
    it { expect(idx.normalize_position_list([0..1])).to eq [0, 1] }
    it { expect(idx.normalize_position_list([])).to eq [] }
    it { expect { idx.normalize_position_list([3]) }.to raise_error IndexError, '3 is not a valid position.' }
  end

  # This context validate DaruLite::Index is like an enumerable.
  # #map and #select are samples and we do not need tests all
  # enumerable methods.
  context "Enumerable" do
    let(:idx) { DaruLite::Index.new ['speaker', 'mic', 'guitar', 'amp'] }

    context "#map" do
      it { expect(idx.map(&:upcase)).to eq(['SPEAKER', 'MIC', 'GUITAR', 'AMP']) }
    end

    context "select" do
      it { expect(idx.select {|w| w[0] == 'g' }).to eq(['guitar']) }
    end
  end

  context "#is_values" do
    let(:klass) { DaruLite::Vector }
    let(:idx) { described_class.new [:one, 'one', 1, 2, 'two', nil, [1, 2]] }

    context "no arguments" do
      let(:answer) { [false, false, false, false, false, false, false] }
      it { expect(idx.is_values).to eq klass.new(answer) }
    end

    context "single arguments" do
      let(:answer) { [false, true, false, false, false, false, false] }
      it { expect(idx.is_values 'one').to eq klass.new(answer) }
    end

    context "multiple arguments" do
      context "symbol and number as argument" do
        subject { idx.is_values 2, :one }
        let(:answer) { [true, false, false, true, false, false, false] }
        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 7 }
        it { is_expected.to eq klass.new(answer) }
      end

      context "string and number as argument" do
        subject { idx.is_values('one', 1)}
        let(:answer) { [false, true, true, false, false, false, false] }
        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 7 }
        it { is_expected.to eq klass.new(answer) }
      end

      context "nil is present in arguments" do
        subject { idx.is_values('two', nil)}
        let(:answer) { [false, false, false, false, true, true, false] }
        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 7 }
        it { is_expected.to eq klass.new(answer) }
      end

      context "subarray is present in arguments" do
        subject { idx.is_values([1, 2])}
        let(:answer) { [false, false, false, false, false, false, true] }
        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 7 }
        it { is_expected.to eq klass.new(answer) }
      end
    end

  end

  describe '#delete_at' do
    subject { index.delete_at(1) }

    let(:index) { described_class.new([:a, :b, 1, 2]) }

    it { is_expected.to eq(described_class.new([:a, 1, 2])) }
  end

  describe '#reorder' do
    subject { index.reorder([2, 0]) }

    let(:index) { described_class.new([:a, :b, :c], name: :letters) }

    it { is_expected.to eq(described_class.new([:c, :a])) }
    its(:name) { is_expected.to eq(:letters) }
    it 'takes the positions as a Range' do
      expect(index.reorder(1..2)).to eq(described_class.new([:b, :c]))
    end

    it 'takes the positions as an Enumerator' do
      expect(index.reorder((0..2).reverse_each)).to eq(described_class.new([:c, :b, :a]))
    end
  end

  describe '#add' do
    let(:index) { described_class.new([:a, :b, :c]) }

    it { expect(index.add(:d)).to eq(described_class.new([:a, :b, :c, :d])) }
    it { expect(index.add(:d, :e)).to eq(described_class.new([:a, :b, :c, :d, :e])) }
    it { expect { index.add(:d) }.not_to(change(index, :to_a)) }
    it { expect(described_class.new(%i[a b], name: :n).add(:c).name).to eq :n }

    it 'makes an empty named index a MultiIndex for a tuple' do
      index = described_class.new([], name: :n)
      expect(index.add([:a, 1])).to be_a DaruLite::MultiIndex
    end
  end

  context '#to_df' do
    let(:idx) do
      DaruLite::Index.new(['speaker', 'mic', 'guitar', 'amp'],
                      name: 'instruments')
    end
    subject { idx.to_df }

    it { is_expected.to eq DaruLite::DataFrame.new(
           'instruments' => ['speaker', 'mic', 'guitar', 'amp']
         )
    }
  end

  context "#dup" do
    let(:idx) do
      DaruLite::Index.new(['speaker', 'mic', 'guitar', 'amp'],
                      name: 'instruments')
    end
    subject { idx.dup }

    it { is_expected.to eq idx }
    it 'have same names' do
      expect(subject.name).to eq idx.name
    end

    it 'shares the lookup tables' do
      expect(subject.relation_hash).to equal idx.relation_hash
    end

    it 'renames independently' do
      subject.name = 'gear'
      expect(idx.name).to eq 'instruments'
    end

    it 'returns a copy of its labels that can be changed without touching the original' do
      expect { subject.to_a << 'drums' }.not_to change(idx, :to_a)
    end
  end

  describe "#==" do
    let(:idx) { DaruLite::Index.new(%i[a b c]) }

    it { expect(idx == idx).to be true }
    it { expect(idx == DaruLite::Index.new(%i[a b c])).to be true }
    it { expect(idx == DaruLite::Index.new(%i[a c b])).to be false }
    it { expect(DaruLite::Index.new(%i[a b a]) == DaruLite::Index.new(%i[a b a])).to be true }
    it { expect(DaruLite::Index.new(%i[a b a]) == DaruLite::Index.new(%i[a b])).to be false }
    it { expect(DaruLite::Index.new(%i[a b]) == DaruLite::Index.new(%i[a b a])).to be false }
  end

  describe 'label lookup' do
    let(:idx) { DaruLite::Index.new(%w[a b c d]) }

    it 'is not built with the index' do
      expect(idx).not_to have_built_label_lookup
    end

    it 'is not built by positional operations' do
      idx.at(1..2)
      idx.at(0)
      idx.reorder([3, 0])
      idx.key(2)
      idx.each { |label| label }
      idx == DaruLite::Index.new(%w[a b c d])
      idx.dup

      expect(idx).not_to have_built_label_lookup
    end

    it 'is built on the first label lookup' do
      expect(idx['c']).to eq 2
      expect(idx).to have_built_label_lookup
    end

    it 'is built once for all copies, even ones made before it was built' do
      copy = idx.dup
      idx.pos('b')
      expect(copy).to have_built_label_lookup
      expect(idx.relation_hash).to be_frozen
    end

    it 'is never built for labels that are the positions' do
      index = DaruLite::Index.new(4)
      expect(index[2]).to eq 2
      expect(index.pos(3, 0)).to eq [3, 0]
      expect(index.include?(4)).to be false
      expect(index.include?(1.0)).to be false
      expect(index.slice(1, 2)).to eq [1, 2]

      expect(index).not_to have_built_label_lookup
    end

    it 'finds out that labels given as an Array are the positions' do
      index = DaruLite::Index.new(4).at(0..2)
      expect(index.include?(2)).to be true
      expect(index.include?(3)).to be false
      expect(index).not_to have_built_label_lookup
    end

    it 'gives the same positions as the Hash for labels that are not the positions' do
      index = DaruLite::Index.new([1, 0, 2])
      expect(index.pos(0, 1, 2)).to eq [1, 0, 2]
      expect(index.relation_hash).to eq(1 => 0, 0 => 1, 2 => 2)
    end

    context 'with repeated labels' do
      let(:idx) { DaruLite::Index.new(%i[a b a]) }

      it 'keeps each label once, at its first place, and finds it at its last position' do
        expect(idx.to_a).to eq %i[a b]
        expect(idx.size).to eq 2
        expect(idx.relation_hash).to eq(a: 2, b: 1)
        expect(idx[:a]).to eq 2
      end
    end
  end

  describe 'Marshal' do
    let(:idx) { DaruLite::Index.new(%w[a b c]) }

    it 'round-trips without building the label lookup' do
      expect(Marshal.load(Marshal.dump(idx))).to eq idx
      expect(idx).not_to have_built_label_lookup
    end

    it 'loads a dump that holds the whole Hash' do
      expect(DaruLite::Index._load(Marshal.dump(relation_hash: { 'a' => 0, 'b' => 1 }))).to eq DaruLite::Index.new(%w[a b])
    end
  end
end
