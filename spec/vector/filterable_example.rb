shared_examples_for 'a filterable Vector' do |dtype|
  let(:vector) do
    DaruLite::Vector.new([1, 22, 33, 45, 65, 32, 524, 656, 123, 99, 77], dtype:)
  end

  describe "#delete_if" do
    subject { vector.delete_if { |d| d % 11 == 0 } }

    it "deletes elements if block evaluates to true" do
      expect(subject).to eq(
        DaruLite::Vector.new(
          [1, 45, 65, 32, 524, 656, 123],
          index: [0, 3, 4, 5, 6, 7, 8],
          dtype:
        )
      )
    end

    it 'does not change dtype' do
      expect(subject.dtype).to eq(dtype)
    end

    it 'empties the vector when every element is deleted' do
      vector.delete_if { true }

      expect(vector.size).to eq(0)
      expect(vector.to_a).to eq([])
      expect(vector.index.to_a).to eq([])
    end

    it 'keeps a MultiIndex when every element is deleted' do
      multi = DaruLite::Vector.new([1, 2], index: DaruLite::MultiIndex.from_tuples([[:a, 1], [:a, 2]]))
      multi.delete_if { true }

      expect(multi.index).to be_a(DaruLite::MultiIndex)
      expect(multi.size).to eq(0)
    end

    it 'keeps the index type and name when some elements are kept' do
      index = DaruLite::MultiIndex.from_tuples([[:a, 1], [:a, 2], [:b, 1]])
      index.name = %w[letter number]
      multi = DaruLite::Vector.new([1, 2, 3], index: index)
      multi.delete_if(&:even?)

      expect(multi.index).to eq(DaruLite::MultiIndex.from_tuples([[:a, 1], [:b, 1]]))
      expect(multi.index.name).to eq(%w[letter number])
    end

    it 'keeps a CategoricalIndex that repeats a label' do
      categorical = DaruLite::Vector.new([1, 2, 3], index: DaruLite::CategoricalIndex.new([:x, :y, :x]))
      categorical.delete_if(&:even?)

      expect(categorical.index).to eq(DaruLite::CategoricalIndex.new([:x, :x]))
      expect(categorical.to_a).to eq([1, 3])
    end
  end

  describe "#keep_if" do
    subject { vector.keep_if { |d| d < 35 } }

    it "keeps elements if block returns true" do
      expect(subject).to eq(
        DaruLite::Vector.new(
          [1, 22, 33, 32],
          index: [0, 1, 2, 5],
          dtype:
        )
      )
    end

    it 'does not change dtype' do
      expect(subject.dtype).to eq(dtype)
    end
  end

  describe "#uniq" do
    subject { vector.uniq }

    let(:vector) do
      DaruLite::Vector.new([1, 2, 2, 2.0, 3, 3.0], index:[:a, :b, :c, :d, :e, :f])
    end

    it "keeps only unique values" do
      expect(subject).to eq(DaruLite::Vector.new [1, 2, 2.0, 3, 3.0], index: [:a, :b, :d, :e, :f])
    end

    context "with a repeated NaN" do
      let(:vector) { DaruLite::Vector.new([1.0, Float::NAN, 2.0, Float::NAN], index: [:p, :q, :r, :s]) }

      it "keeps the NaN under the label of its first position" do
        expect([subject.to_a.map { |v| v.nan? ? :nan : v }, subject.index.to_a])
          .to eq([[1.0, :nan, 2.0], [:p, :q, :r]])
      end
    end

    context "with a MultiIndex" do
      let(:vector) do
        DaruLite::Vector.new([5, 6, 5, 7], index: DaruLite::MultiIndex.from_tuples([[:a, 1], [:a, 2], [:b, 1], [:b, 2]]))
      end

      it "keeps the tuple of each first position" do
        expect([subject.to_a, subject.index.to_a]).to eq([[5, 6, 7], [[:a, 1], [:a, 2], [:b, 2]]])
      end
    end

    context "with a CategoricalIndex that repeats a label" do
      let(:index) { DaruLite::CategoricalIndex.new(%w[a b a a]).tap { |idx| idx.name = 'k' } }
      let(:vector) { DaruLite::Vector.new([5, 6, 5, 7], index: index) }

      it "keeps the index type, its labels and its name" do
        expect([subject.to_a, subject.index.class, subject.index.to_a, subject.index.name])
          .to eq([[5, 6, 7], DaruLite::CategoricalIndex, %w[a b a], 'k'])
      end
    end

    context "with a named index" do
      let(:vector) { DaruLite::Vector.new([5, 6, 5], index: DaruLite::Index.new(%i[p q r], name: 'k')) }

      it "keeps the index name" do
        expect([subject.index.to_a, subject.index.name]).to eq([%i[p q], 'k'])
      end
    end
  end

  describe '#reject_values'do
    let(:vector) do
      DaruLite::Vector.new(
        [1, nil, 3, :a, Float::NAN, nil, Float::NAN, 1],
        index: 11..18
      )
    end

    context 'reject only nils' do
      subject { vector.reject_values nil }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [1, 3, :a, Float::NAN, Float::NAN, 1] }
      its(:'index.to_a') { is_expected.to eq [11, 13, 14, 15, 17, 18] }
    end

    context 'reject only float::NAN' do
      subject { vector.reject_values Float::NAN }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [1, nil, 3, :a, nil, 1] }
      its(:'index.to_a') { is_expected.to eq [11, 12, 13, 14, 16, 18] }
    end

    context 'reject both nil and float::NAN' do
      subject { vector.reject_values nil, Float::NAN }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [1, 3, :a, 1] }
      its(:'index.to_a') { is_expected.to eq [11, 13, 14, 18] }
    end

    context 'reject any other value' do
      subject { vector.reject_values 1, 3 }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [nil, :a, Float::NAN, nil, Float::NAN] }
      its(:'index.to_a') { is_expected.to eq [12, 14, 15, 16, 17] }
    end

    context 'when resultant vector has only one value' do
      subject { vector.reject_values 1, :a, nil, Float::NAN }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [3] }
      its(:'index.to_a') { is_expected.to eq [13] }
    end

    context 'when resultant vector has no value' do
      subject { vector.reject_values 1, 3, :a, nil, Float::NAN, 5 }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [] }
      its(:'index.to_a') { is_expected.to eq [] }
    end

    context 'test caching' do
      let(:vector) { DaruLite::Vector.new [nil]*8, index: 11..18}

      before do
        vector.reject_values nil
        [1, nil, 3, :a, Float::NAN, nil, Float::NAN, 1].each_with_index do |v, pos|
          vector.set_at [pos], v
        end
      end

      context 'reject only nils' do
        subject { vector.reject_values nil }

        it { is_expected.to be_a DaruLite::Vector }
        its(:to_a) { is_expected.to eq [1, 3, :a, Float::NAN, Float::NAN, 1] }
        its(:'index.to_a') { is_expected.to eq [11, 13, 14, 15, 17, 18] }
      end

      context 'reject only float::NAN' do
        subject { vector.reject_values Float::NAN }

        it { is_expected.to be_a DaruLite::Vector }
        its(:to_a) { is_expected.to eq [1, nil, 3, :a, nil, 1] }
        its(:'index.to_a') { is_expected.to eq [11, 12, 13, 14, 16, 18] }
      end

      context 'reject both nil and float::NAN' do
        subject { vector.reject_values nil, Float::NAN }

        it { is_expected.to be_a DaruLite::Vector }
        its(:to_a) { is_expected.to eq [1, 3, :a, 1] }
        its(:'index.to_a') { is_expected.to eq [11, 13, 14, 18] }
      end

      context 'reject any other value' do
        subject { vector.reject_values 1, 3 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:to_a) { is_expected.to eq [nil, :a, Float::NAN, nil, Float::NAN] }
        its(:'index.to_a') { is_expected.to eq [12, 14, 15, 16, 17] }
      end
    end
  end

  context "#only_numerics" do
    subject { vector.only_numerics }

    let(:vector) { DaruLite::Vector.new([1, 2, nil, 3, 4, 's', 'a', nil]) }

    it "returns only numerical or missing data" do
      expect(subject).to eq(
        DaruLite::Vector.new([1, 2, nil, 3, 4, nil], index: [0, 1, 2, 3, 4, 7])
      )
    end
  end
end
