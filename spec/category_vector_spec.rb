describe DaruLite::CategoryVector do
  context "initialize" do
    it "reads a vector's values by position, not by its labels" do
      dv = DaruLite::Vector.new(DaruLite::Vector.new(%w[x y x], index: %i[p q r]), type: :category, index: %i[p q r])

      expect(dv.index_of('x')).to eq(:p)
    end

    it "keeps the index of a Vector it is built from" do
      dv = DaruLite::Vector.new(DaruLite::Vector.new(%w[x y x], index: %i[p q r]), type: :category)

      expect([dv.to_a, dv.index.to_a]).to eq([%w[x y x], %i[p q r]])
    end

    it "takes a Hash's keys as its index and its values as its data" do
      dv = DaruLite::Vector.new({ p: 'x', q: 'y' }, type: :category)

      expect([dv.to_a, dv.index.to_a]).to eq([%w[x y], %i[p q]])
    end

    context "default parameters" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
      subject { dv }

      it { is_expected.to be_a DaruLite::Vector }
      it { is_expected.to be_an_instance_of described_class }
      its(:size) { is_expected.to eq 5 }
      its(:type) { is_expected.to eq :category }
      its(:ordered?) { is_expected.to eq false }
      its(:to_a) { is_expected.to eq [:a, 1, :a, 1, :c] }
      its(:base_category) { is_expected.to eq :a }
      its(:coding_scheme) { is_expected.to eq :dummy }
      its(:index) { is_expected.to be_a DaruLite::Index }
      its(:'index.to_a') { is_expected.to eq [0, 1, 2, 3, 4] }
    end

    context "with index" do
      context "as array" do
        let(:dv) do
          DaruLite::Vector.new [:a, 1, :a, 1, :c],
            type: :category,
            index: ['a', 'b', 'c', 'd', 'e']
        end
        subject { dv }

        its(:index) { is_expected.to be_a DaruLite::Index }
        its(:'index.to_a') { is_expected.to eq ['a', 'b', 'c', 'd', 'e'] }
      end

      context "as range" do
        let(:dv) do
          DaruLite::Vector.new [:a, 1, :a, 1, :c],
            type: :category,
            index: 'a'..'e'
        end
        subject { dv }

        its(:index) { is_expected.to be_a DaruLite::Index }
        its(:'index.to_a') { is_expected.to eq ['a', 'b', 'c', 'd', 'e'] }
      end

      context "as index object" do
        let(:tuples) do
          [
            [:one, :tin, :bar],
            [:one, :pin, :bar],
            [:two, :pin, :bar],
            [:two, :tin, :bar],
            [:thr, :pin, :foo]
          ]
        end
        let(:idx) { DaruLite::MultiIndex.from_tuples tuples }
        let(:dv) do
          DaruLite::Vector.new [:a, 1, :a, 1, :c],
            type: :category,
            index: idx
        end
        subject { dv }

        its(:index) { is_expected.to be_a DaruLite::MultiIndex }
        its(:'index.to_a') { is_expected.to eq tuples }
      end

      context "invalid index" do
        it { expect { DaruLite::Vector.new [1, 1, 2],
          type: :category,
          index: [1, 2]
        }.to raise_error ArgumentError }
      end
    end

    context '#category?' do
      let(:non_cat) { DaruLite::Vector.new [1, 2, 3] }
      let(:cat) { DaruLite::Vector.new [1, 2, 3], type: :category }
      it { expect(non_cat.category?).to eq false }
      it { expect(cat.category?).to eq true }
    end

    context "class" do
      it { expect(DaruLite::Vector.new([1, 2])).to be_an_instance_of DaruLite::Vector }
      it { expect(DaruLite::Vector.new([1, 2], type: :category)).to be_an_instance_of described_class }
      it { expect(DaruLite::Vector.new([1, 2], type: :category)).not_to be_an_instance_of DaruLite::Vector }
      it { expect(described_class.new([1, 2], index: [:a, :b]).index.to_a).to eq [:a, :b] }
      it { expect(DaruLite::Vector.new([1, 2]).to_category).to be_an_instance_of described_class }
      it { expect(DaruLite::Vector.new([1, 2], type: :category).to_non_category).to be_an_instance_of DaruLite::Vector }
      it { expect(DaruLite::Vector.new([1, 2], type: :category).dup).to be_an_instance_of described_class }
      it { expect { DaruLite::Vector.new }.to raise_error ArgumentError }
      it { expect(described_class.new_with_size(2, value: :a)).to be_an_instance_of described_class }
      it { expect(described_class.new_with_size(2, value: :a).to_a).to eq %i[a a] }
      it { expect(described_class[:a, %i[b c]]).to be_an_instance_of described_class }
      it { expect(described_class[:a, %i[b c]].to_a).to eq %i[a b c] }
      it { expect(DaruLite::Vector.new_with_size(2, value: :a, type: :category)).to be_an_instance_of described_class }

      context 'a subclass' do
        let(:subclass) { Class.new(described_class) }

        it { expect(subclass.new([:a])).to be_an_instance_of subclass }
        it { expect(subclass.new([:a], type: :category)).to be_an_instance_of subclass }
      end

      context 'a subclass of DaruLite::Vector' do
        let(:subclass) { Class.new(DaruLite::Vector) }

        it { expect(subclass.new([:a])).to be_an_instance_of subclass }
        it { expect(subclass.new_with_size(1, value: :a)).to be_an_instance_of subclass }
        it { expect(subclass[:a]).to be_an_instance_of subclass }

        it 'refuses type: :category, as it is not a category vector' do
          expect { subclass.new([:a], type: :category) }.to raise_error ArgumentError, /type: :category/
        end
      end

      context 'with a :dtype', :deprecation_warnings do
        let(:subclass) { Class.new(DaruLite::Vector) }

        it { expect { described_class.new([:a], dtype: :array) }.to output(/DEPRECATION: The :dtype option/).to_stderr }
        it { expect { described_class.new([:a], dtype: :foo) }.to raise_error ArgumentError, /Unknown dtype/ }
        it { expect { subclass.new([:a], dtype: :array) }.to output(/DEPRECATION: The :dtype option/).to_stderr }
        it { expect { subclass.new([:a], dtype: :foo) }.to raise_error ArgumentError, /Unknown dtype/ }

        it 'points the warning at the caller' do
          line = __LINE__ + 1
          expect { DaruLite::Vector.new([:a], type: :category, dtype: :array) }.to output(/#{Regexp.escape(__FILE__)}:#{line}:/).to_stderr
          line = __LINE__ + 1
          expect { described_class.new([:a], dtype: :array) }.to output(/#{Regexp.escape(__FILE__)}:#{line}:/).to_stderr
          line = __LINE__ + 1
          expect { DaruLite::Vector.new([:a], dtype: :array) }.to output(/#{Regexp.escape(__FILE__)}:#{line}:/).to_stderr
          line = __LINE__ + 1
          expect { subclass.new([:a], dtype: :array) }.to output(/#{Regexp.escape(__FILE__)}:#{line}:/).to_stderr
        end
      end
    end

    context "with categories" do
      context "extra categories" do
        subject { DaruLite::Vector.new [:a, 1, :a, 1, :c],
          type: :category, categories: [:a, :b, :c, 1] }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 5 }
        its(:order) { is_expected.to eq [:a, :b, :c, 1] }
        its(:categories) { is_expected.to eq [:a, :b, :c, 1] }
      end

      context "incomplete" do
        it do
          expect { DaruLite::Vector.new [:a, 1, :a, 1, :c],
            type: :category, categories: [:b, :c, 1] }.
            to raise_error ArgumentError
        end
      end
    end
  end

  context "#rename" do
    let(:dv) { DaruLite::Vector.new [1, 2, 1], type: :category }
    subject { dv.rename 'hello' }

    it { is_expected.to be_a DaruLite::Vector }
    its(:name) { is_expected.to eq 'hello' }
  end

  context '#index=' do
    context DaruLite::Index do
      let(:idx) { DaruLite::Index.new [1, 2, 3] }
      let(:dv) { DaruLite::Vector.new ['a', 'b', 'c'], type: :category }
      before { dv.index = idx }
      subject { dv }

      it { is_expected.to be_a DaruLite::Vector }
      its(:index) { is_expected.to be_a DaruLite::Index }
      its(:'index.to_a') { is_expected.to eq [1, 2, 3] }
    end

    context Range do
      let(:dv) { DaruLite::Vector.new ['a', 'b', 'c'], type: :category }
      before { dv.index = 1..3 }
      subject { dv }

      it { is_expected.to be_a DaruLite::Vector }
      its(:index) { is_expected.to be_a DaruLite::Index }
      its(:'index.to_a') { is_expected.to eq [1, 2, 3] }
    end

    context DaruLite::MultiIndex do
      let(:idx) { DaruLite::MultiIndex.from_tuples [[:a, :one], [:a, :two], [:b, :one]] }
      let(:dv) { DaruLite::Vector.new ['a', 'b', 'c'], type: :category }
      before { dv.index = idx }
      subject { dv }

      it { is_expected.to be_a DaruLite::Vector }
      its(:index) { is_expected.to be_a DaruLite::MultiIndex }
      its(:'index.to_a') { is_expected.to eq [[:a, :one], [:a, :two], [:b, :one]] }
    end
  end

  context "#cut" do
    context "close at right end" do
      let(:dv) { DaruLite::Vector.new [1, 2, 5, 14] }
      subject { dv.cut (0..20).step(5) }

      it { is_expected.to be_a DaruLite::Vector }
      its(:type) { is_expected.to eq :category }
      its(:size) { is_expected.to eq 4 }
      its(:categories) { is_expected.to eq ['0-4', '5-9', '10-14', '15-19'] }
      its(:to_a) { is_expected.to eq ['0-4', '0-4', '5-9', '10-14'] }
    end

    context "close at left end" do
      let(:dv) { DaruLite::Vector.new [1, 2, 5, 14] }
      subject { dv.cut (0..20).step(5), close_at: :left }

      it { is_expected.to be_a DaruLite::Vector }
      its(:type) { is_expected.to eq :category }
      its(:size) { is_expected.to eq 4 }
      its(:categories) { is_expected.to eq ['1-5', '6-10', '11-15', '16-20'] }
      its(:to_a) { is_expected.to eq ['1-5', '1-5', '1-5', '11-15'] }
    end

    context "labels" do
      let(:dv) { DaruLite::Vector.new [1, 2, 5, 14] }
      subject { dv.cut (0..20).step(5), close_at: :left, labels: [:a, :b, :c, :d] }

      it { is_expected.to be_a DaruLite::Vector }
      its(:type) { is_expected.to eq :category }
      its(:size) { is_expected.to eq 4 }
      its(:categories) { is_expected.to eq [:a, :b, :c, :d] }
      its(:to_a) { is_expected.to eq [:a, :a, :a, :c] }
    end
  end

  context "#each" do
    let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c] }
    subject { dv.each }

    it { is_expected.to be_a Enumerator }
    its(:to_a) { is_expected.to eq [:a, 1, :a, 1, :c] }
  end

  context "#to_a" do
    let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c] }
    subject { dv.to_a }

    it { is_expected.to be_a Array }
    its(:size) { is_expected.to eq 5 }
    it { is_expected.to eq [:a, 1, :a, 1, :c] }
  end

  context "#dup" do
    let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
    before do
      dv.categories = [:a, :b, :c, 1]
      dv.name = 'daru'
      dv.ordered = true
    end
    subject { dv.dup }

    its(:type) { is_expected.to eq :category }
    its(:ordered?) { is_expected.to eq true }
    its(:categories) { is_expected.to eq [:a, :b, :c, 1] }
    its(:name) { is_expected.to eq 'daru' }

    context 'with a base category and a coding scheme' do
      before do
        dv.base_category = :c
        dv.coding_scheme = :helmert
      end

      its(:base_category) { is_expected.to eq :c }
      its(:coding_scheme) { is_expected.to eq :helmert }
    end
  end

  context "#add_category" do
    context "single category" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
      subject { dv }
      before { dv.add_category :b }

      its(:categories) { is_expected.to eq [:a, 1, :c, :b] }
      its(:order) { is_expected.to eq [:a, 1, :c, :b] }
    end

    context "multiple categories" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
      subject { dv }
      before { dv.add_category :b, :d }

      its(:categories) { is_expected.to eq [:a, 1, :c, :b, :d] }
      its(:order) { is_expected.to eq [:a, 1, :c, :b, :d] }
    end
  end

  context '#remove_unused_categories' do
    context 'base category not removed' do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
      before do
        dv.categories = [:a, :b, :c, 1]
        dv.base_category = 1
        dv.remove_unused_categories
      end
      subject { dv }

      its(:categories) { is_expected.to eq [:a, :c, 1] }
      its(:to_a) { is_expected.to eq [:a, 1, :a, 1, :c] }
      its(:base_category) { is_expected.to eq 1 }
    end

    context 'base category removed' do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
      before do
        dv.categories = [:a, :b, :c, 1]
        dv.base_category = :b
        dv.remove_unused_categories
      end
      subject { dv }

      its(:to_a) { is_expected.to eq [:a, 1, :a, 1, :c] }
      its(:categories) { is_expected.to eq [:a, :c, 1] }
      its(:base_category) { is_expected.to eq :a }
    end
  end

  context "count" do
    context "existant category" do
      context "more than 0" do
        subject(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }

        it { expect(dv.count :a).to eq 2 }
      end

      context "equal to 0" do
        subject(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
        before { dv.add_category :b }

        it { expect(dv.count :b).to eq 0 }
      end
    end

    context "non existant category" do
      subject(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }

      it { expect { dv.count :k }.to raise_error ArgumentError }
    end
  end

  context "#frequencies" do
    let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c],
      type: :category,
      name: :hello,
      categories: [:a, :b, :c, :d, 1] }
    context "counts" do
      subject { dv.frequencies }

      its(:'index.to_a') { is_expected.to eq [:a, :b, :c, :d, 1] }
      its(:to_a) { is_expected.to eq [2, 0, 1, 0, 2] }
      its(:name) { is_expected.to eq :hello }
    end
    context "percentage" do
      subject { dv.frequencies :percentage }

      its(:'index.to_a') { is_expected.to eq [:a, :b, :c, :d, 1] }
      its(:to_a) { is_expected.to eq [40, 0, 20, 0, 40] }
    end
    context "fraction" do
      subject { dv.frequencies :fraction }

      its(:'index.to_a') { is_expected.to eq [:a, :b, :c, :d, 1] }
      its(:to_a) { is_expected.to eq [0.4, 0, 0.2, 0, 0.4] }
    end
    context "invalid argument" do
      it { expect { dv.frequencies :hash }.to raise_error ArgumentError  }
    end
  end

  context "#to_category" do
    let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], index: 1..5 }
    subject { dv.to_category ordered: true, categories: [:a, :b, :c, 1] }

    it { is_expected.to be_a DaruLite::Vector }
    its(:size) { is_expected.to eq 5 }
    its(:type) { is_expected.to eq :category }
    its(:'index.to_a') { is_expected.to eq [1, 2, 3, 4, 5] }
    its(:ordered?) { is_expected.to eq true }
    its(:to_a) { is_expected.to eq [:a, 1, :a, 1, :c] }
    its(:categories) { is_expected.to eq [:a, :b, :c, 1] }
  end

  context "#categories" do
    let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
    subject { dv.categories }

    it { is_expected.to be_a Array }
    its(:size) { is_expected.to eq 3 }
    its(:'to_a') { is_expected.to eq [:a, 1, :c] }
  end

  context "#categories=" do
    context "extra categories" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c],
        type: :category }
      before { dv.categories = [:c, :b, :a, 1] }
      subject { dv }

      it { is_expected.to be_a DaruLite::Vector }
      its(:type) { is_expected.to eq :category }
      its(:categories) { is_expected.to eq [:c, :b, :a, 1] }
      its(:to_a) { is_expected.to eq [:a, 1, :a, 1, :c] }
      its(:base_category) { is_expected.to eq :a }
    end

    context "incomplete" do
      subject { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }

      it do
        expect { subject.categories = [:b, :c, 1] }.
          to raise_error ArgumentError
      end
    end
  end

  context "#base_category" do
    let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
    subject { dv }
    before { dv.base_category = 1 }

    its(:base_category) { is_expected.to eq 1 }
  end

  context "#coding_scheme" do
    context "valid coding scheme" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }
      subject { dv }
      before { dv.coding_scheme = :deviation }

      its(:coding_scheme) { is_expected.to eq :deviation }
    end

    context "invalid coding scheme" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }

      it { expect { dv.coding_scheme = :foo }.to raise_error ArgumentError }
    end
  end

  context "#rename_categories" do
    context 'rename base category' do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category,
        categories: [:a, :x, :y, :c, :b, 1]}
      subject { dv.rename_categories :a => 1, 1 => 2 }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [1, 2, 1, 2, :c] }
      its(:categories) { is_expected.to eq [:x, :y, :c, :b, 1, 2] }
      its(:base_category) { is_expected.to eq 1 }
    end

    context 'rename non-base category' do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category,
        categories: [:a, :b, :c, 1] }
      subject { dv.rename_categories 1 => 2 }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [:a, 2, :a, 2, :c] }
      its(:categories) { is_expected.to eq [:a, :b, :c, 2] }
      its(:base_category) { is_expected.to eq :a }
    end

    context 'merge' do
      let(:dv) { DaruLite::Vector.new [:a, :b, :c, :b, :e], type: :category }
      before { dv.categories = [:a, :b, :c, :d, :e, :f] }
      subject { dv.rename_categories :d => :a, :c => 1, :e => 1 }

      it { is_expected.to be_a DaruLite::Vector }
      its(:categories) { is_expected.to eq [:a, :b, :f, 1] }
      its(:to_a) { is_expected.to eq [:a, :b, 1, :b, 1] }
    end
  end

  context '#to_non_category' do
    let(:dv) { DaruLite::Vector.new [1, 2, 3], type: :category,
      index: [:a, :b, :c], name: :hello }
    subject { dv.to_non_category }

    it { is_expected.to be_a DaruLite::Vector }
    its(:type) { is_expected.not_to eq :category }
    its(:to_a) { is_expected.to eq [1, 2, 3] }
    its(:'index.to_a') { is_expected.to eq [:a, :b, :c] }
    its(:name) { is_expected.to eq :hello }
  end

  context '#to_category' do
    let(:dv) { DaruLite::Vector.new [1, 2, 3], type: :category }
    it { expect(dv.to_category).to eq dv }
  end

  context '#reindex!' do
    context DaruLite::Index do
      let(:dv) { DaruLite::Vector.new [3, 2, 1, 3, 2, 1],
        index: 'a'..'f', type: :category, categories: [1, 2, 3, 4] }
      before { dv.reindex! ['e', 'f', 'a', 'b', 'c', 'd'] }
      subject { dv }

      it { is_expected.to be_a DaruLite::Vector }
      its(:categories) { is_expected.to eq [1, 2, 3, 4] }
      its(:to_a) { is_expected.to eq [2, 1, 3, 2, 1, 3] }
    end

    context DaruLite::MultiIndex do
      let(:tuples) do
        [
          [:a,:one,:baz],
          [:a,:two,:bar],
          [:a,:two,:baz],
          [:b,:one,:bar],
          [:b,:two,:bar],
          [:b,:two,:baz]
        ]
      end
      let(:idx) { DaruLite::MultiIndex.from_tuples tuples }
      let(:dv) { DaruLite::Vector.new [3, 2, 1, 3, 2, 1],
        index: idx, type: :category, categories: [1, 2, 3, 4] }
      before { dv.reindex! [4, 5, 0, 1, 2, 3].map { |i| tuples[i] } }
      subject { dv }

      it { is_expected.to be_a DaruLite::Vector }
      its(:categories) { is_expected.to eq [1, 2, 3, 4] }
      its(:to_a) { is_expected.to eq [2, 1, 3, 2, 1, 3] }
      its(:'index.to_a') { is_expected.to eq [4, 5, 0, 1, 2, 3]
        .map { |i| tuples[i] } }
    end

    context 'invalid index' do
      let(:dv) { DaruLite::Vector.new [1, 2, 3], type: :category }

      it { expect { dv.reindex! [1, 1, 1] }.to raise_error ArgumentError }
    end
  end

  context '#reorder!' do
    context 'valid order' do
      let(:dv) { DaruLite::Vector.new [3, 2, 1, 3, 2, 1], index: 'a'..'f', type: :category }
      before { dv.reorder! [5, 4, 3, 2, 1, 0] }
      subject { dv }

      it { is_expected.to be_a DaruLite::Vector }
      its(:categories) { is_expected.to eq [3, 2, 1] }
      its(:to_a) { is_expected.to eq [1, 2, 3, 1, 2, 3] }
      its(:'index.to_a') { is_expected.to eq %w[f e d c b a] }
    end

    context 'order as an Enumerator' do
      let(:dv) { DaruLite::Vector.new [3, 1, 2], index: %i[a b c], type: :category }

      it 'reorders' do
        dv.reorder!((0..2).reverse_each)
        expect(dv.to_a).to eq [2, 1, 3]
        expect(dv.index.to_a).to eq %i[c b a]
      end
    end

    context 'invalid order' do
      let(:dv) { DaruLite::Vector.new [1, 2, 3], type: :category }

      it { expect { dv.reorder! [1, 1, 1] }.to raise_error ArgumentError }
    end
  end

  context "#min" do
    context "ordered" do
      context "default ordering" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, ordered: true }

        it { expect(dv.min).to eq :a }
      end

      context "reorder" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, ordered: true }
        before { dv.categories = [1, :a, :c] }

        it { expect(dv.min).to eq 1 }
      end
    end

    context "unordered" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category }

      it { expect { dv.min }.to raise_error ArgumentError }
    end
  end

  context "#max" do
    context "ordered" do
      context "default ordering" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, ordered: true }

        it { expect(dv.max).to eq :c }
      end

      context "reorder" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, ordered: true }
        before { dv.categories = [1, :c, :a] }

        it { expect(dv.max).to eq :a }
      end
    end

    context "unordered" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c, :a], type: :category }

      it { expect { dv.max }.to raise_error ArgumentError }
    end
  end

  context "summary" do
    let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c, :a], type: :category }
    subject { dv.describe }

    it { is_expected.to be_a DaruLite::Vector }
    its(:categories) { is_expected.to eq 3 }
    its(:max_freq) { is_expected.to eq 3 }
    its(:max_category) { is_expected.to eq :a }
    its(:min_freq) { is_expected.to eq 1 }
    its(:min_category) { is_expected.to eq :c }
  end

  context "#sort!" do
    let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, ordered: true }
    subject { dv }
    before { dv.categories = [:c, :a, 1]; dv.sort! }

    it { is_expected.to be_a DaruLite::Vector }
    its(:size) { is_expected.to eq 5 }
    its(:to_a) { is_expected.to eq [:c, :a, :a, 1, 1] }
    its(:'index.to_a') { is_expected.to eq [4, 0, 2, 1, 3] }

    context "with a MultiIndex" do
      let(:index) { DaruLite::MultiIndex.from_tuples([[:x, 1], [:x, 2], [:y, 1], [:y, 2], [:z, 1]]) }
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, ordered: true, index: index }

      its(:to_a) { is_expected.to eq [:c, :a, :a, 1, 1] }
      its(:index) { is_expected.to be_a DaruLite::MultiIndex }
      its(:'index.to_a') { is_expected.to eq [[:z, 1], [:x, 1], [:y, 1], [:x, 2], [:y, 2]] }
    end
  end

  context "#sort" do
    context 'return sorted vector' do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, ordered: true }
      subject { dv.sort }
      before { dv.categories = [:c, :a, 1] }

      it { is_expected.to be_a DaruLite::Vector }
      its(:size) { is_expected.to eq 5 }
      its(:to_a) { is_expected.to eq [:c, :a, :a, 1, 1] }
      its(:'index.to_a') { is_expected.to eq [4, 0, 2, 1, 3] }
    end

    context 'original vector unaffected' do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, ordered: true }
      subject { dv }
      before { dv.categories = [:c, :a, 1]; dv.sort }

      it { is_expected.to be_a DaruLite::Vector }
      its(:size) { is_expected.to eq 5 }
      its(:to_a) { is_expected.to eq [:a, 1, :a, 1, :c] }
      its(:'index.to_a') { is_expected.to eq [0, 1, 2, 3, 4] }
    end
  end

  context "#[]" do
    context DaruLite::Index do
      before :each do
        @dv = DaruLite::Vector.new [1,2,3,4,5], name: :yoga,
          index: [:yoda, :anakin, :obi, :padme, :r2d2], type: :category
      end

      it "returns an element after passing an index" do
        expect(@dv[:yoda]).to eq(1)
      end

      it "returns an element after passing a numeric index" do
        expect(@dv[0]).to eq(1)
      end

      it "returns a vector with given indices for multiple indices" do
        expect(@dv[:yoda, :anakin]).to eq(DaruLite::Vector.new([1,2], name: :yoda,
          index: [:yoda, :anakin], type: :category))
      end

      it "returns a vector with given indices for multiple numeric indices" do
        expect(@dv[0,1]).to eq(DaruLite::Vector.new([1,2], name: :yoda,
          index: [:yoda, :anakin], type: :category))
      end

      it "returns a vector when specified symbol Range" do
        expect(@dv[:yoda..:anakin]).to eq(DaruLite::Vector.new([1,2],
          index: [:yoda, :anakin], name: :yoga, type: :category))
      end

      it "returns a vector when specified numeric Range" do
        expect(@dv[3..4]).to eq(DaruLite::Vector.new([4,5], name: :yoga,
          index: [:padme, :r2d2], type: :category))
      end

      it "returns correct results for index of multiple index" do
        v = DaruLite::Vector.new([1,2,3,4], index: ['a','c',1,:a], type: :category)
        expect(v['a']).to eq(1)
        expect(v[:a]).to eq(4)
        expect(v[1]).to eq(3)
        expect(v[0]).to eq(1)
      end

      it "raises exception for invalid index" do
        expect { @dv[:foo] }.to raise_error(IndexError)
        expect { @dv[:obi, :foo] }.to raise_error(IndexError)
      end

      context "preserves old categories" do
        let(:dv) do
          DaruLite::Vector.new [:a, :a, :b, :c, :b],
            type: :category,
            categories: [:c, :b, :a, :e]
        end
        subject { dv[0, 1, 4] }

        it { is_expected.to be_a DaruLite::Vector }
        its(:categories) { is_expected.to eq [:c, :b, :a, :e] }
        its(:to_a) { is_expected.to eq [:a, :a, :b] }
      end
    end

    context DaruLite::MultiIndex do
      before do
        @tuples = [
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
          [:c,:two,:bar],
          [:d,:one,:foo]
        ]
        @multi_index = DaruLite::MultiIndex.from_tuples(@tuples)
        @vector = DaruLite::Vector.new(
          Array.new(13) { |i| i }, index: @multi_index,
          name: :mi_vector, type: :category)
      end

      it "returns a single element when passed a row number" do
        expect(@vector[1]).to eq(1)
      end

      it "returns a single element when passed the full tuple" do
        expect(@vector[:a, :one, :baz]).to eq(1)
      end

      it "returns sub vector when passed first layer of tuple" do
        mi = DaruLite::MultiIndex.from_tuples([
          [:one,:bar],
          [:one,:baz],
          [:two,:bar],
          [:two,:baz]])
        expect(@vector[:a]).to eq(DaruLite::Vector.new([0,1,2,3], index: mi,
          name: :sub_vector, type: :category))
      end

      it "returns sub vector when passed first and second layer of tuple" do
        mi = DaruLite::MultiIndex.from_tuples([
          [:foo],
          [:bar]])
        expect(@vector[:c,:two]).to eq(DaruLite::Vector.new([10,11], index: mi,
          name: :sub_sub_vector, type: :category))
      end

      it "returns sub vector not a single element when passed the partial tuple" do
        mi = DaruLite::MultiIndex.from_tuples([[:foo]])
        expect(@vector[:d, :one]).to eq(DaruLite::Vector.new([12], index: mi,
          name: :sub_sub_vector, type: :category))
      end

      it "returns a vector with corresponding MultiIndex when specified numeric Range" do
        mi = DaruLite::MultiIndex.from_tuples([
          [:a,:two,:baz],
          [:b,:one,:bar],
          [:b,:two,:bar],
          [:b,:two,:baz],
          [:b,:one,:foo],
          [:c,:one,:bar],
          [:c,:one,:baz]
        ])
        expect(@vector[3..9]).to eq(DaruLite::Vector.new([3,4,5,6,7,8,9], index: mi,
          name: :slice, type: :category))
      end

      it "raises exception for invalid index" do
        expect { @vector[:foo] }.to raise_error(IndexError)
        expect { @vector[:a, :two, :foo] }.to raise_error(IndexError)
        expect { @vector[:x, :one] }.to raise_error(IndexError)
      end
    end

    context DaruLite::CategoricalIndex do
      context "non-numerical index" do
        let (:idx) { DaruLite::CategoricalIndex.new [:a, :b, :a, :a, :c] }
        let (:dv)  { DaruLite::Vector.new 'a'..'e', index: idx, type: :category }

        context "single category" do
          context "multiple instances" do
            subject { dv[:a] }

            it { is_expected.to be_a DaruLite::Vector }
            its(:type) { is_expected.to eq :category }
            its(:size) { is_expected.to eq 3 }
            its(:to_a) { is_expected.to eq  ['a', 'c', 'd'] }
            its(:index) { is_expected.to eq(
              DaruLite::CategoricalIndex.new([:a, :a, :a])) }
          end

          context "single instance" do
            subject { dv[:c] }

            it { is_expected.to eq 'e' }
          end
        end

        context "multiple categories" do
          subject { dv[:a, :c] }

          it { is_expected.to be_a DaruLite::Vector }
          its(:type) { is_expected.to eq :category }
          its(:size) { is_expected.to eq 4 }
          its(:to_a) { is_expected.to eq  ['a', 'c', 'd', 'e'] }
          its(:index) { is_expected.to eq(
            DaruLite::CategoricalIndex.new([:a, :a, :a, :c])) }
        end

        context "multiple positional indexes" do
          subject { dv[0, 1, 2] }

          it { is_expected.to be_a DaruLite::Vector }
          its(:type) { is_expected.to eq :category }
          its(:size) { is_expected.to eq 3 }
          its(:to_a) { is_expected.to eq ['a', 'b', 'c'] }
          its(:index) { is_expected.to eq(
            DaruLite::CategoricalIndex.new([:a, :b, :a])) }
        end

        context "single positional index" do
          subject { dv[1] }

          it { is_expected.to eq 'b' }
        end

        context "invalid category" do
          it { expect { dv[:x] }.to raise_error IndexError }
        end

        context "invalid positional index" do
          it { expect { dv[30] }.to raise_error IndexError }
        end
      end

      context "numerical index" do
        let (:idx) { DaruLite::CategoricalIndex.new [1, 1, 2, 2, 3] }
        let (:dv)  { DaruLite::Vector.new 'a'..'e', index: idx, type: :category }

        context "single category" do
          context "multiple instances" do
            subject { dv[1] }

            it { is_expected.to be_a DaruLite::Vector }
            its(:type) { is_expected.to eq :category }
            its(:size) { is_expected.to eq 2 }
            its(:to_a) { is_expected.to eq  ['a', 'b'] }
            its(:index) { is_expected.to eq(
              DaruLite::CategoricalIndex.new([1, 1])) }
          end

          context "single instance" do
            subject { dv[3] }

            it { is_expected.to eq 'e' }
          end
        end
      end
    end
  end

  context "#[]=" do
    context DaruLite::Index do
      before :each do
        @dv = DaruLite::Vector.new [1,2,3,4,5], name: :yoga,
          index: [:yoda, :anakin, :obi, :padme, :r2d2], type: :category
        @dv.add_category 666
      end

      it "assigns at the specified index" do
        @dv[:yoda] = 666
        expect(@dv[:yoda]).to eq(666)
      end

      it "assigns at the specified Integer index" do
        @dv[0] = 666
        expect(@dv[:yoda]).to eq(666)
      end

      it "assigns correctly for a mixed index Vector" do
        v = DaruLite::Vector.new [1,2,3,4], index: ['a',:a,0,66], type: :category
        v.add_category 666
        v['a'] = 666
        expect(v['a']).to eq(666)

        v[0] = 666
        expect(v[0]).to eq(666)

        v[3] = 666
        expect(v[3]).to eq(666)

        expect(v).to eq(DaruLite::Vector.new([666,2,666,666],
          index: ['a',:a,0,66], type: :category))
      end
    end

    context DaruLite::MultiIndex do
      before :each do
        @tuples = [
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
        @multi_index = DaruLite::MultiIndex.from_tuples(@tuples)
        @vector = DaruLite::Vector.new Array.new(12) { |i| i }, index: @multi_index,
          type: :category, name: :mi_vector
        @vector.add_category 69
      end

      it "assigns all lower layer indices when specified a first layer index" do
        @vector[:b] = 69
        expect(@vector).to eq(DaruLite::Vector.new([0,1,2,3,69,69,69,69,8,9,10,11],
          index: @multi_index, name: :top_layer_assignment, type: :category
          ))
      end

      it "assigns all lower indices when specified first and second layer index" do
        @vector[:b, :one] = 69
        expect(@vector).to eq(DaruLite::Vector.new([0,1,2,3,69,5,6,69,8,9,10,11],
          index: @multi_index, name: :second_layer_assignment, type: :category))
      end

      it "assigns just the precise value when specified complete tuple" do
        @vector[:b, :one, :foo] = 69
        expect(@vector).to eq(DaruLite::Vector.new([0,1,2,3,4,5,6,69,8,9,10,11],
          index: @multi_index, name: :precise_assignment, type: :category))
      end

      it "assigns correctly when numeric index" do
        @vector[7] = 69
        expect(@vector).to eq(DaruLite::Vector.new([0,1,2,3,4,5,6,69,8,9,10,11],
          index: @multi_index, name: :precise_assignment, type: :category))
      end

      it "fails predictably on unknown index" do
        expect { @vector[:d] = 69 }.to raise_error(IndexError)
        expect { @vector[:b, :three] = 69 }.to raise_error(IndexError)
        expect { @vector[:b, :two, :test] = 69 }.to raise_error(IndexError)
      end
    end

    context DaruLite::CategoricalIndex do
      context "non-numerical index" do
        let (:idx) { DaruLite::CategoricalIndex.new [:a, :b, :a, :a, :c] }
        let (:dv)  { DaruLite::Vector.new 'a'..'e', index: idx, type: :category }
        before { dv.add_category 'x' }

        context "single category" do
          context "multiple instances" do
            subject { dv }
            before { dv[:a] = 'x' }

            its(:size) { is_expected.to eq 5 }
            its(:to_a) { is_expected.to eq  ['x', 'b', 'x', 'x', 'e'] }
            its(:index) { is_expected.to eq idx }
          end

          context "single instance" do
            subject { dv }
            before { dv[:b] = 'x' }

            its(:size) { is_expected.to eq 5 }
            its(:to_a) { is_expected.to eq  ['a', 'x', 'c', 'd', 'e'] }
            its(:index) { is_expected.to eq idx }
          end
        end

        context "multiple categories" do
          subject { dv }
          before { dv[:a, :c] = 'x' }

          its(:size) { is_expected.to eq 5 }
          its(:to_a) { is_expected.to eq  ['x', 'b', 'x', 'x', 'x'] }
          its(:index) { is_expected.to eq idx }
        end

        context "multiple positional indexes" do
          subject { dv }
          before { dv[0, 1, 2] = 'x' }

          its(:size) { is_expected.to eq 5 }
          its(:to_a) { is_expected.to eq ['x', 'x', 'x', 'd', 'e'] }
          its(:index) { is_expected.to eq idx }
        end

        context "single positional index" do
          subject { dv }
          before { dv[1] = 'x' }

          its(:size) { is_expected.to eq 5 }
          its(:to_a) { is_expected.to eq ['a', 'x', 'c', 'd', 'e'] }
          its(:index) { is_expected.to eq idx }
        end

        context "invalid category" do
          it { expect { dv[:x] = 'x' }.to raise_error IndexError }
        end

        context "invalid positional index" do
          it { expect { dv[30] = 'x'}.to raise_error IndexError }
        end
      end

      context "numerical index" do
        let (:idx) { DaruLite::CategoricalIndex.new [1, 1, 2, 2, 3] }
        let (:dv)  { DaruLite::Vector.new 'a'..'e', index: idx, type: :category }
        before { dv.add_category 'x' }

        context "single category" do
          subject { dv }
          before { dv[1] = 'x' }

          its(:size) { is_expected.to eq 5 }
          its(:to_a) { is_expected.to eq ['x', 'x', 'c', 'd', 'e'] }
          its(:index) { is_expected.to eq idx }
        end

        context "multiple categories" do
          subject { dv }
          before { dv[1, 2] = 'x' }

          its(:size) { is_expected.to eq 5 }
          its(:to_a) { is_expected.to eq ['x', 'x', 'x', 'x', 'e'] }
          its(:index) { is_expected.to eq idx }
        end
      end
    end
  end

  context "#at" do
    context DaruLite::Index do
      let (:idx) { DaruLite::Index.new [1, 0, :c] }
      let (:dv) { DaruLite::Vector.new ['a', 'b', 'c'], index: idx, type: :category }

      context "single position" do
        it { expect(dv.at 1).to eq 'b' }
      end

      context "multiple positions" do
        subject { dv.at 0, 2 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 2 }
        its(:to_a) { is_expected.to eq ['a', 'c'] }
        its(:'index.to_a') { is_expected.to eq [1, :c] }
      end

      context "invalid position" do
        it { expect { dv.at 3 }.to raise_error IndexError }
      end

      context "invalid positions" do
        it { expect { dv.at 2, 3 }.to raise_error IndexError }
      end

      context "range" do
        subject { dv.at 0..1 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 2 }
        its(:to_a) { is_expected.to eq ['a', 'b'] }
        its(:'index.to_a') { is_expected.to eq [1, 0] }
      end

      context "range with negative end" do
        subject { dv.at 0..-2 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 2 }
        its(:to_a) { is_expected.to eq ['a', 'b'] }
        its(:'index.to_a') { is_expected.to eq [1, 0] }
      end

      context "range with single element" do
        subject { dv.at 0..0 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 1 }
        its(:to_a) { is_expected.to eq ['a'] }
        its(:'index.to_a') { is_expected.to eq [1] }
      end

      context "negative position before the start" do
        it { expect { dv.at(-4) }.to raise_error IndexError, '-4 is not a valid position.' }
      end

      context "negative positions before the start" do
        it { expect { dv.at(0, -4) }.to raise_error IndexError, '-4 is not a valid position.' }
      end

      context "range past the end" do
        subject { dv.at 1..9 }

        its(:type) { is_expected.to eq :category }
        its(:to_a) { is_expected.to eq ['b', 'c'] }
        its(:'index.to_a') { is_expected.to eq [0, :c] }
      end

      context "range starting past the end" do
        subject { dv.at 5..9 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        it { is_expected.to be_empty }
      end

      context "unknown position type" do
        it { expect { dv.at :c }.to raise_error ArgumentError, 'Unknown position type.' }
      end

      context "preserves old categories" do
        let(:dv) do
          DaruLite::Vector.new [:a, :a, :b, :c, :b],
            type: :category,
            categories: [:c, :b, :a, :e]
        end
        subject { dv.at 0, 1, 4 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:categories) { is_expected.to eq [:c, :b, :a, :e] }
        its(:to_a) { is_expected.to eq [:a, :a, :b] }
      end
    end

    context DaruLite::MultiIndex do
      let (:idx) do
        DaruLite::MultiIndex.from_tuples [
          [:a,:one,:bar],
          [:a,:one,:baz],
          [:b,:two,:bar],
          [:a,:two,:baz],
        ]
      end
      let (:dv) { DaruLite::Vector.new 1..4, index: idx, type: :category }

      context "single position" do
        it { expect(dv.at 1).to eq 2 }
      end

      context "multiple positions" do
        subject { dv.at 2, 3 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 2 }
        its(:to_a) { is_expected.to eq [3, 4] }
        its(:'index.to_a') { is_expected.to eq [[:b, :two, :bar],
          [:a, :two, :baz]] }
      end

      context "invalid position" do
        it { expect { dv.at 4 }.to raise_error IndexError }
      end

      context "invalid positions" do
        it { expect { dv.at 2, 4 }.to raise_error IndexError }
      end

      context "range" do
        subject { dv.at 2..3 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 2 }
        its(:to_a) { is_expected.to eq [3, 4] }
        its(:'index.to_a') { is_expected.to eq [[:b, :two, :bar],
          [:a, :two, :baz]] }
      end

      context "range with negative end" do
        subject { dv.at 2..-1 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 2 }
        its(:to_a) { is_expected.to eq [3, 4] }
        its(:'index.to_a') { is_expected.to eq [[:b, :two, :bar],
          [:a, :two, :baz]] }
      end

      context "range with single element" do
        subject { dv.at 2..2 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 1 }
        its(:to_a) { is_expected.to eq [3] }
        its(:'index.to_a') { is_expected.to eq [[:b, :two, :bar]] }
      end
    end

    context DaruLite::CategoricalIndex do
      let (:idx) { DaruLite::CategoricalIndex.new [:a, 1, 1, :a, :c] }
      let (:dv)  { DaruLite::Vector.new 'a'..'e', index: idx, type: :category }

      context "multiple positional indexes" do
        subject { dv.at 0, 1, 2 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 3 }
        its(:to_a) { is_expected.to eq ['a', 'b', 'c'] }
        its(:index) { is_expected.to eq(
          DaruLite::CategoricalIndex.new([:a, 1, 1])) }
      end

      context "single positional index" do
        subject { dv.at 1 }

        it { is_expected.to eq 'b' }
      end

      context "invalid position" do
        it { expect { dv.at 5 }.to raise_error IndexError }
      end

      context "invalid positions" do
        it { expect { dv.at 2, 5 }.to raise_error IndexError }
      end

      context "range" do
        subject { dv.at 0..2 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 3 }
        its(:to_a) { is_expected.to eq ['a', 'b', 'c'] }
        its(:index) { is_expected.to eq(
          DaruLite::CategoricalIndex.new([:a, 1, 1])) }
      end

      context "range with negative end" do
        subject { dv.at 0..-3 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 3 }
        its(:to_a) { is_expected.to eq ['a', 'b', 'c'] }
        its(:index) { is_expected.to eq(
          DaruLite::CategoricalIndex.new([:a, 1, 1])) }
      end

      context "range with single element" do
        subject { dv.at 0..0 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:type) { is_expected.to eq :category }
        its(:size) { is_expected.to eq 1 }
        its(:to_a) { is_expected.to eq ['a'] }
        its(:index) { is_expected.to eq(
          DaruLite::CategoricalIndex.new([:a])) }
      end
    end
  end

  context "positional slicing on a CategoricalIndex-backed Vector" do
    let(:dv) do
      DaruLite::Vector.new(
        [10, 20, 30, 40, 50],
        index: DaruLite::CategoricalIndex.new([:a, :b, :a, :a, :c])
      )
    end

    context "#head" do
      it { expect(dv.head(2).to_a).to eq [10, 20] }
      it { expect(dv.head(99).to_a).to eq [10, 20, 30, 40, 50] }
    end

    context "#tail" do
      it { expect(dv.tail(2).to_a).to eq [40, 50] }
    end

    context "#last" do
      it { expect(dv.last(2).to_a).to eq [40, 50] }
    end

    context "positional range" do
      it { expect(dv[0..2].to_a).to eq [10, 20, 30] }
    end
  end

  context "#set_at" do
    context DaruLite::Index do
      let (:idx) { DaruLite::Index.new [1, 0, :c] }
      let (:dv) { DaruLite::Vector.new ['a', 'b', 'c'], index: idx, type: :category }
      before { dv.add_category 'x' }

      context "single position" do
        subject { dv }
        before { dv.set_at [1], 'x' }

        its(:to_a) { is_expected.to eq ['a', 'x', 'c'] }
      end

      context "multiple positions" do
        subject { dv }
        before { dv.set_at [0, 2], 'x' }

        its(:to_a) { is_expected.to eq ['x', 'b', 'x'] }
      end

      context "invalid position" do
        it { expect { dv.set_at [3], 'x' }.to raise_error IndexError }
      end

      context "invalid positions" do
        it { expect { dv.set_at [2, 3], 'x' }.to raise_error IndexError }
      end

      context "negative position before the start" do
        it { expect { dv.set_at [-4], 'x' }.to raise_error IndexError, '-4 is not a valid position.' }
      end

      context "negative position" do
        subject { dv }
        before { dv.set_at [-1], 'a' }

        its(:to_a) { is_expected.to eq ['a', 'b', 'a'] }
        it { expect(dv.count('a')).to eq 2 }
        it { expect(dv.count('c')).to eq 0 }
      end

      context "bare range" do
        subject { dv }
        before { dv.set_at 1..9, 'x' }

        its(:to_a) { is_expected.to eq ['a', 'x', 'x'] }
        it { expect(dv.count('x')).to eq 2 }
      end
    end

    context DaruLite::MultiIndex do
      let(:idx) do
        DaruLite::MultiIndex.from_tuples [
          [:a,:one,:bar],
          [:a,:one,:baz],
          [:b,:two,:bar],
          [:a,:two,:baz],
        ]
      end
      let(:dv) { DaruLite::Vector.new 1..4, index: idx, type: :category }
      before { dv.add_category 'x' }

      context "single position" do
        subject { dv }
        before { dv.set_at [1], 'x' }

        its(:to_a) { is_expected.to eq [1, 'x', 3, 4] }
      end

      context "multiple positions" do
        subject { dv }
        before { dv.set_at [2, 3], 'x' }

        its(:to_a) { is_expected.to eq [1, 2, 'x', 'x'] }
      end

      context "invalid position" do
        it { expect { dv.set_at [4], 'x' }.to raise_error IndexError }
      end

      context "invalid positions" do
        it { expect { dv.set_at [2, 4], 'x' }.to raise_error IndexError }
      end
    end

    context DaruLite::CategoricalIndex do
      let (:idx) { DaruLite::CategoricalIndex.new [:a, 1, 1, :a, :c] }
      let (:dv)  { DaruLite::Vector.new 'a'..'e', index: idx, type: :category }
      before { dv.add_category 'x' }

      context "multiple positional indexes" do
        subject { dv }
        before { dv.set_at [0, 1, 2], 'x' }

        its(:to_a) { is_expected.to eq ['x', 'x', 'x', 'd', 'e'] }
      end

      context "single positional index" do
        subject { dv }
        before { dv.set_at [1], 'x' }

        its(:to_a) { is_expected.to eq ['a', 'x', 'c', 'd', 'e'] }
      end

      context "invalid position" do
        it { expect { dv.set_at [5], 'x' }.to raise_error IndexError }
      end

      context "invalid positions" do
        it { expect { dv.set_at [2, 5], 'x' }.to raise_error IndexError }
      end
    end
  end

  context "#contrast_code" do
    context "dummy coding" do
      context "default base category" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, name: :abc }
        subject { dv.contrast_code }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [5, 2] }
        its(:'abc_1.to_a') { is_expected.to eq [0, 1, 0, 1, 0] }
        its(:'abc_c.to_a') { is_expected.to eq [0, 0, 0, 0, 1] }
      end

      context "manual base category" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, name: :abc }
        before { dv.base_category = :c }
        subject { dv.contrast_code }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [5, 2] }
        its(:'abc_a.to_a') { is_expected.to eq [1, 0, 1, 0, 0] }
        its(:'abc_1.to_a') { is_expected.to eq [0, 1, 0, 1, 0] }
      end
    end

    context "simple coding" do
      context "default base category" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, name: :abc }
        subject { dv.contrast_code }
        before { dv.coding_scheme = :simple }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [5, 2] }
        its(:'abc_1.to_a') { is_expected.to eq [-1/3.0, 2/3.0, -1/3.0, 2/3.0, -1/3.0] }
        its(:'abc_c.to_a') { is_expected.to eq [-1/3.0, -1/3.0, -1/3.0, -1/3.0, 2/3.0] }
      end

      context "manual base category" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, name: :abc }
        subject { dv.contrast_code }
        before do
          dv.coding_scheme = :simple
          dv.base_category = :c
        end

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [5, 2] }
        its(:'abc_a.to_a') { is_expected.to eq [2/3.0, -1/3.0, 2/3.0, -1/3.0, -1/3.0] }
        its(:'abc_1.to_a') { is_expected.to eq [-1/3.0, 2/3.0, -1/3.0, 2/3.0, -1/3.0] }
      end
    end

    context "helmert coding" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, name: :abc }
      subject { dv.contrast_code }
      before { dv.coding_scheme = :helmert }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:shape) { is_expected.to eq [5, 2] }
      its(:'abc_a.to_a') { is_expected.to eq [2/3.0, -1/3.0, 2/3.0, -1/3.0, -1/3.0] }
      its(:'abc_1.to_a') { is_expected.to eq [0, 1/2.0, 0, 1/2.0, -1/2.0] }
    end

    context "deviation coding" do
      let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, name: :abc }
      subject { dv.contrast_code }
      before { dv.coding_scheme = :deviation }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:shape) { is_expected.to eq [5, 2] }
      its(:'abc_a.to_a') { is_expected.to eq [1, 0, 1, 0, -1] }
      its(:'abc_1.to_a') { is_expected.to eq [0, 1, 0, 1, -1] }
    end

    context "user-defined coding" do
      let(:df) do
        DaruLite::DataFrame.new({
          rank_level1: [1, -2, -3],
          rank_level2: [-4, 2, -1],
          rank_level3: [-3, -1, 5]
        }, index: ['I', 'II', 'III'])
      end
      let(:dv) { DaruLite::Vector.new ['III', 'II', 'I', 'II', 'II'],
        name: :rank, type: :category }
      subject { dv.contrast_code user_defined: df }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:shape) { is_expected.to eq [5, 3] }
      its(:'rank_level1.to_a') { is_expected.to eq [-3, -2, 1, -2, -2] }
      its(:'rank_level2.to_a') { is_expected.to eq [-1, 2, -4, 2, 2] }
      its(:'rank_level3.to_a') { is_expected.to eq [5, -1, -3, -1, -1] }
    end

    context 'naming' do
      context "string" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, name: 'abc' }
        subject { dv.contrast_code }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:'vectors.to_a') { is_expected.to eq ['abc_1', 'abc_c'] }
      end

      context "symbol" do
        let(:dv) { DaruLite::Vector.new [:a, 1, :a, 1, :c], type: :category, name: :abc }
        subject { dv.contrast_code }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:'vectors.to_a') { is_expected.to eq [:abc_1, :abc_c] }
      end
    end
  end

  context '#reject_values'do
    let(:dv) { DaruLite::Vector.new [1, nil, 3, :a, Float::NAN, nil, Float::NAN, 1],
      index: 11..18, type: :category }
    context 'reject only nils' do
      subject { dv.reject_values nil }

      it { is_expected.to be_a DaruLite::Vector }
      its(:type) { is_expected.to eq :category }
      its(:to_a) { is_expected.to eq [1, 3, :a, Float::NAN, Float::NAN, 1] }
      its(:'index.to_a') { is_expected.to eq [11, 13, 14, 15, 17, 18] }
    end

    context 'reject only float::NAN' do
      subject { dv.reject_values Float::NAN }

      it { is_expected.to be_a DaruLite::Vector }
      its(:type) { is_expected.to eq :category }
      its(:to_a) { is_expected.to eq [1, nil, 3, :a, nil, 1] }
      its(:'index.to_a') { is_expected.to eq [11, 12, 13, 14, 16, 18] }
    end

    context 'reject both nil and float::NAN' do
      subject { dv.reject_values nil, Float::NAN }

      it { is_expected.to be_a DaruLite::Vector }
      its(:type) { is_expected.to eq :category }
      its(:to_a) { is_expected.to eq [1, 3, :a, 1] }
      its(:'index.to_a') { is_expected.to eq [11, 13, 14, 18] }
    end

    context 'reject any other value' do
      subject { dv.reject_values 1, 3, 20 }

      it { is_expected.to be_a DaruLite::Vector }
      its(:type) { is_expected.to eq :category }
      its(:to_a) { is_expected.to eq [nil, :a, Float::NAN, nil, Float::NAN] }
      its(:'index.to_a') { is_expected.to eq [12, 14, 15, 16, 17] }
    end

    context 'when resultant vector has only one value' do
      subject { dv.reject_values 1, :a, nil, Float::NAN }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [3] }
      its(:'index.to_a') { is_expected.to eq [13] }
    end

    context 'when resultant vector has no value' do
      subject { dv.reject_values 1, 3, :a, nil, Float::NAN, 5 }

      it { is_expected.to be_a DaruLite::Vector }
      its(:to_a) { is_expected.to eq [] }
      its(:'index.to_a') { is_expected.to eq [] }
    end
  end

  context '#include_values?' do
    context 'only nils' do
      context 'true' do
        let(:dv) { DaruLite::Vector.new [1, 2, 3, :a, 'Unknown', nil],
          type: :category }
        it { expect(dv.include_values? nil).to eq true }
      end

      context 'false' do
        let(:dv) { DaruLite::Vector.new [1, 2, 3, :a, 'Unknown'],
          type: :category }
        it { expect(dv.include_values? nil).to eq false }
      end
    end

    context 'only Float::NAN' do
      context 'true' do
        let(:dv) { DaruLite::Vector.new [1, nil, 2, 3, Float::NAN],
          type: :category}
        it { expect(dv.include_values? Float::NAN).to eq true }
      end

      context 'false' do
        let(:dv) { DaruLite::Vector.new [1, nil, 2, 3],
          type: :category }
        it { expect(dv.include_values? Float::NAN).to eq false }
      end
    end

    context 'both nil and Float::NAN' do
      context 'true with only nil' do
        let(:dv) { DaruLite::Vector.new [1, Float::NAN, 2, 3],
          type: :category}
        it { expect(dv.include_values? nil, Float::NAN).to eq true }
      end

      context 'true with only Float::NAN' do
        let(:dv) { DaruLite::Vector.new [1, nil, 2, 3],
          type: :category}
        it { expect(dv.include_values? nil, Float::NAN).to eq true }
      end

      context 'false' do
        let(:dv) { DaruLite::Vector.new [1, 2, 3],
          type: :category}
        it { expect(dv.include_values? nil, Float::NAN).to eq false }
      end
    end

    context 'any other value' do
      context 'true' do
        let(:dv) { DaruLite::Vector.new [1, 2, 3, 4, nil],
          type: :category }
        it { expect(dv.include_values? 1, 2, 3, 5).to eq true }
      end

      context 'false' do
        let(:dv) { DaruLite::Vector.new [1, 2, 3, 4, nil],
          type: :category }
        it { expect(dv.include_values? 5, 6).to eq false }
      end
    end
  end

  context '#count_values' do
    let(:dv) { DaruLite::Vector.new [1, 2, 3, 1, 2, nil, nil], type: :category }
    it { expect(dv.count_values 1, 2).to eq 4 }
    it { expect(dv.count_values nil).to eq 2 }
    it { expect(dv.count_values 3, Float::NAN).to eq 1 }
    it { expect(dv.count_values 4).to eq 0 }
  end

  context '#indexes' do
    context DaruLite::Index do
      let(:dv) { DaruLite::Vector.new [1, 2, 1, 2, 3, nil, nil, Float::NAN],
        index: 11..18, type: :category }

      subject { dv.indexes 1, 2, nil, Float::NAN }
      it { is_expected.to be_a Array }
      it { is_expected.to eq [11, 12, 13, 14, 16, 17, 18] }
    end

    context DaruLite::MultiIndex do
      let(:mi) do
        DaruLite::MultiIndex.from_tuples([
          ['M', 2000],
          ['M', 2001],
          ['M', 2002],
          ['M', 2003],
          ['F', 2000],
          ['F', 2001],
          ['F', 2002],
          ['F', 2003]
        ])
      end
      let(:dv) { DaruLite::Vector.new [1, 2, 1, 2, 3, nil, nil, Float::NAN],
        index: mi, type: :category }

      subject { dv.indexes 1, 2, Float::NAN }
      it { is_expected.to be_a Array }
      it { is_expected.to eq(
        [
          ['M', 2000],
          ['M', 2001],
          ['M', 2002],
          ['M', 2003],
          ['F', 2003]
        ]) }
    end
  end

  context '#replace_values' do
    subject do
      DaruLite::Vector.new(
        [1, 2, 1, 4, nil, Float::NAN, nil, Float::NAN],
        index: 11..18, type: :category
      )
    end

    context 'replace nils and NaNs' do
      before { subject.replace_values [nil, Float::NAN], 10 }
      its(:type) { is_expected.to eq :category }
      its(:to_a) { is_expected.to eq [1, 2, 1, 4, 10, 10, 10, 10] }
    end

    context 'replace arbitrary values' do
      before { subject.replace_values [1, 2], 10 }
      its(:type) { is_expected.to eq :category }
      its(:to_a) { is_expected.to eq(
        [10, 10, 10, 4, nil, Float::NAN, nil, Float::NAN]) }
    end

    context 'works for single value' do
      before { subject.replace_values nil, 10 }
      its(:type) { is_expected.to eq :category }
      its(:to_a) { is_expected.to eq(
        [1, 2, 1, 4, 10, Float::NAN, 10, Float::NAN]) }
    end
  end

  context '#index_of' do
    let(:dv) { DaruLite::Vector.new %w[a b a], type: :category, index: %i[x y z], categories: %w[a b c] }

    it 'returns the label of the first value equal to the element' do
      expect(dv.index_of('a')).to eq :x
      expect(dv.index_of('b')).to eq :y
    end

    it 'returns nil for a category no value uses or a value that is not a category' do
      expect(dv.index_of('c')).to be_nil
      expect(dv.index_of('d')).to be_nil
    end
  end

  context '#each_with_index' do
    let(:dv) { DaruLite::Vector.new %w[a b], type: :category, index: %i[x y] }

    it { expect(dv.each_with_index.to_a).to eq [['a', :x], ['b', :y]] }
  end

  context '#in' do
    let(:dv) { DaruLite::Vector.new %w[a b c], type: :category }

    it { expect(dv.in(%w[a c]).to_a).to eq [true, false, true] }
  end

  context '#db_type' do
    it { expect(DaruLite::Vector.new(%w[a b], type: :category).db_type).to eq 'VARCHAR (255)' }
  end

  context '#to_df' do
    let(:dv) do
      DaruLite::Vector.new %w[a b a], type: :category, name: :c, index: %i[x y z], categories: %w[b a c], ordered: true
    end
    subject { dv.to_df }

    its(:'vectors.to_a') { is_expected.to eq [:c] }
    its(:'index.to_a') { is_expected.to eq %i[x y z] }
    its(:'c.to_a') { is_expected.to eq %w[a b a] }
    its(:'c.categories') { is_expected.to eq %w[b a c] }
    its(:'c.ordered?') { is_expected.to be true }
  end

  context '#uniq' do
    let(:dv) do
      DaruLite::Vector.new ['b', 'a', nil, 'b', 'a'], type: :category, name: :c, index: 11..15, categories: ['a', 'b', 'z']
    end
    subject { dv.uniq }

    its(:type) { is_expected.to eq :category }
    its(:to_a) { is_expected.to eq ['b', 'a', nil] }
    its(:'index.to_a') { is_expected.to eq [11, 12, 13] }
    its(:categories) { is_expected.to eq ['a', 'b', 'z'] }
    its(:name) { is_expected.to eq :c }
  end

  context '#concat' do
    let(:dv) { DaruLite::Vector.new %w[a b], type: :category, index: %i[x y], categories: %w[b a] }

    context 'with a value that is a category' do
      before { dv.concat 'b', :z }

      it 'appends the value with the new label' do
        expect(dv.to_a).to eq %w[a b b]
        expect(dv.index.to_a).to eq %i[x y z]
        expect(dv.categories).to eq %w[b a]
        expect(dv.count('b')).to eq 2
      end
    end

    context 'with a value that is not a category' do
      before { dv.concat 'c', :z }

      it 'adds the value as a category after the others' do
        expect(dv.to_a).to eq %w[a b c]
        expect(dv.categories).to eq %w[b a c]
        expect(dv.positions('c')).to eq [2]
      end
    end

    context 'with a label that already exists' do
      it { expect { dv.concat 'a', :x }.to raise_error IndexError }
    end
  end

  context '#set' do
    let(:dv) { DaruLite::Vector.new %w[a b a], type: :category, index: %i[x y z] }

    it 'changes the value at an existing label' do
      dv.send(:set, [:y], 'a')
      expect(dv.to_a).to eq %w[a a a]
      expect(dv.count('b')).to eq 0
    end

    it 'refuses a value that is not a category at an existing label, like #[]=' do
      expect { dv.send(:set, [:y], 'c') }
        .to raise_error(ArgumentError, 'Cannot set a value that is not a category ("c"): add it with #add_category first')
      expect(dv.to_a).to eq %w[a b a]
    end

    it 'appends the value, a new category included, at a new label' do
      dv.send(:set, [:w], 'c')
      expect(dv.to_a).to eq %w[a b a c]
      expect(dv.index.to_a).to eq %i[x y z w]
      expect(dv.categories).to eq %w[a b c]
    end
  end

  context '#[]= with a missing value' do
    let(:dv) { DaruLite::Vector.new %w[a b a], type: :category }

    it 'stores it without making it a category of the contrast coding' do
      dv[1] = nil
      expect(dv.to_a).to eq ['a', nil, 'a']
      expect(dv.contrast_code(full: true).vectors.to_a).to eq %w[_a _b]
    end
  end

  context '#delete_at' do
    let(:dv) { DaruLite::Vector.new %w[a b c], type: :category, index: %i[x y z], categories: %w[c b a], ordered: true }
    before { dv.delete_at :y }
    subject { dv }

    its(:to_a) { is_expected.to eq %w[a c] }
    its(:'index.to_a') { is_expected.to eq %i[x z] }
    its(:categories) { is_expected.to eq %w[c b a] }
    its(:ordered?) { is_expected.to be true }
    it { expect(dv.count('b')).to eq 0 }
    it { expect(dv.positions('c')).to eq [1] }
  end

  context '#delete_at_position' do
    let(:index) { DaruLite::MultiIndex.from_tuples [[:a, 1], [:a, 2], [:b, 1]] }
    let(:dv) { DaruLite::Vector.new %w[a b c], type: :category, index: index, categories: %w[c b a] }
    before { dv.delete_at_position 0 }
    subject { dv }

    its(:to_a) { is_expected.to eq %w[b c] }
    its(:index) { is_expected.to eq DaruLite::MultiIndex.from_tuples([[:a, 2], [:b, 1]]) }
    its(:categories) { is_expected.to eq %w[c b a] }
    it { expect(dv.positions('c')).to eq [1] }
  end

  context '#delete_at_position from the end or out of range' do
    context 'with a negative position' do
      let(:dv) { DaruLite::Vector.new %w[a b c], type: :category, index: %i[x y z] }
      before { dv.delete_at_position(-1) }

      it 'counts it from the end' do
        expect(dv.to_a).to eq %w[a b]
        expect(dv.index.to_a).to eq %i[x y]
        expect(dv.positions('c')).to eq []
      end
    end

    context 'with a position out of range' do
      let(:dv) { DaruLite::Vector.new %w[a b c], type: :category }

      it 'raises IndexError and leaves the vector as it was' do
        expect { dv.delete_at_position(3) }.to raise_error IndexError
        expect { dv.delete_at_position(-4) }.to raise_error IndexError
        expect(dv.to_a).to eq %w[a b c]
        expect(dv.index.to_a).to eq [0, 1, 2]
      end
    end
  end

  context '#delete_at with an unknown label' do
    let(:dv) { DaruLite::Vector.new %w[a b c], type: :category, index: %i[x y z] }

    it 'raises IndexError and leaves the vector as it was' do
      expect { dv.delete_at :w }.to raise_error IndexError
      expect(dv.to_a).to eq %w[a b c]
    end
  end

  context '#delete_at with a label a CategoricalIndex repeats' do
    let(:dv) do
      DaruLite::Vector.new %w[a b c], type: :category, index: DaruLite::CategoricalIndex.new(%i[x y x])
    end
    before { dv.delete_at :x }

    it 'deletes every value with that label' do
      expect(dv.to_a).to eq %w[b]
      expect(dv.index.to_a).to eq %i[y]
      expect(dv.positions('b')).to eq [0]
    end
  end

  context 'after a value is changed' do
    let(:dv) { DaruLite::Vector.new %w[b a b], type: :category, index: %i[x y z], categories: %w[a b], ordered: true }
    before { dv[:x] = 'a' }

    it 'keeps the positions of each category in order' do
      expect(dv.positions('a')).to eq [0, 1]
      expect(dv.index_of('a')).to eq :x
      expect(dv.uniq.index.to_a).to eq %i[x z]
    end

    it 'sorts the equal values in their order' do
      expect(dv.sort!.index.to_a).to eq %i[x y z]
    end
  end

  context '#base_category with missing values' do
    let(:dv) { DaruLite::Vector.new %w[a b c a], type: :category }

    it 'refuses a missing value' do
      expect { dv.base_category = nil }.to raise_error ArgumentError
      expect { dv.base_category = Float::NAN }.to raise_error ArgumentError
      expect(dv.base_category).to eq 'a'
    end

    it 'moves to the first category that is not missing when #replace_values makes it missing' do
      dv.replace_values 'a', nil
      expect(dv.base_category).to eq 'b'
      expect(dv.contrast_code.vectors.to_a).to eq %w[_c]
    end
  end

  context 'with missing values' do
    let(:values) { ['x', nil, 'y', 'z', Float::NAN, 'x'] }
    let(:dv) { DaruLite::Vector.new values, type: :category, name: :v }

    it 'keeps them as values' do
      expect(dv.to_a).to eq values
      expect(dv.count_values(nil, Float::NAN)).to eq 2
    end

    it 'does not take one as the base category' do
      expect(DaruLite::Vector.new([nil, 'x', 'y'], type: :category).base_category).to eq 'x'
    end

    context 'dummy coding' do
      it 'has no column for a missing value and codes its rows 0' do
        coded = dv.contrast_code
        expect(coded.vectors.to_a).to eq %i[v_y v_z]
        expect(coded[:v_y].to_a).to eq [0, 0, 1, 0, 0, 0]
        expect(coded[:v_z].to_a).to eq [0, 0, 0, 1, 0, 0]
      end

      it 'has no column for a missing value in full coding' do
        expect(dv.contrast_code(full: true).vectors.to_a).to eq %i[v_x v_y v_z]
      end
    end

    context 'simple coding' do
      before { dv.coding_scheme = :simple }

      it 'counts the categories without the missing values and codes their rows 0' do
        coded = dv.contrast_code
        expect(coded.vectors.to_a).to eq %i[v_y v_z]
        expect(coded[:v_y].to_a).to eq [-1 / 3.0, 0, 2 / 3.0, -1 / 3.0, 0, -1 / 3.0]
        expect(coded[:v_z].to_a).to eq [-1 / 3.0, 0, -1 / 3.0, 2 / 3.0, 0, -1 / 3.0]
      end
    end

    context 'helmert coding' do
      before { dv.coding_scheme = :helmert }

      it 'codes the other categories as without the missing values, and their rows 0' do
        coded = dv.contrast_code
        expect(coded.vectors.to_a).to eq %i[v_x v_y]
        expect(coded[:v_x].to_a).to eq [2 / 3.0, 0, -1 / 3.0, -1 / 3.0, 0, 2 / 3.0]
        expect(coded[:v_y].to_a).to eq [0, 0, 1 / 2.0, -1 / 2.0, 0, 0]
      end
    end

    context 'deviation coding' do
      before { dv.coding_scheme = :deviation }

      it 'takes the last category that is not missing as the reference, and codes missing rows 0' do
        coded = dv.contrast_code
        expect(coded.vectors.to_a).to eq %i[v_x v_y]
        expect(coded[:v_x].to_a).to eq [1, 0, 0, -1, 0, 1]
        expect(coded[:v_y].to_a).to eq [0, 0, 1, -1, 0, 0]
      end
    end

    context 'ordered' do
      let(:dv) { DaruLite::Vector.new [nil, 'b', 'a', nil], type: :category, ordered: true, categories: ['b', 'a'] }

      it 'skips them in #min and #max' do
        expect(dv.min).to eq 'b'
        expect(dv.max).to eq 'a'
      end

      it 'returns nil from #min and #max when every value is missing' do
        all_missing = DaruLite::Vector.new [nil, nil], type: :category, ordered: true
        expect(all_missing.min).to be_nil
        expect(all_missing.max).to be_nil
      end

      it 'sorts them first, like a non-category vector, and the other values by category' do
        dv.categories = ['a', 'b']
        sorted = dv.sort
        expect(sorted.to_a).to eq [nil, nil, 'a', 'b']
        expect(sorted.index.to_a).to eq [0, 3, 2, 1]
        expect(sorted.categories).to eq ['a', 'b']
      end
    end
  end

  context 'missing values are not categories' do
    let(:dv) { DaruLite::Vector.new ['lo', 'hi', nil, Float::NAN, 'lo'], type: :category, name: :v }

    it 'leaves them out of #categories' do
      expect(dv.categories).to eq %w[lo hi]
      expect(dv.to_a).to eq ['lo', 'hi', nil, Float::NAN, 'lo']
    end

    it 'takes values with a missing value without listing it in :categories' do
      vector = DaruLite::Vector.new ['lo', 'hi', nil], type: :category, categories: %w[hi lo], ordered: true
      expect(vector.to_a).to eq ['lo', 'hi', nil]
      expect(vector.categories).to eq %w[hi lo]
      expect(vector.count_values(nil)).to eq 1
    end

    it 'refuses a missing value in :categories, #categories= and #add_category' do
      expect { DaruLite::Vector.new ['lo', nil], type: :category, categories: ['lo', nil] }
        .to raise_error(ArgumentError, 'A missing value (nil) cannot be a category')
      expect { dv.categories = ['hi', 'lo', Float::NAN] }.to raise_error ArgumentError
      expect { dv.add_category nil }.to raise_error ArgumentError
      expect(dv.categories).to eq %w[lo hi]
    end

    it 'keeps them as values when the categories are reordered' do
      dv.categories = %w[hi lo]
      expect(dv.to_a).to eq ['lo', 'hi', nil, Float::NAN, 'lo']
      expect(dv.positions(nil)).to eq [2]
    end

    it 'leaves them out of #frequencies' do
      expect(dv.frequencies.to_h).to eq('lo' => 2, 'hi' => 1)
      expect(dv.frequencies(:fraction).to_h).to eq('lo' => 2 / 3.0, 'hi' => 1 / 3.0)
    end

    it 'leaves them out of #describe' do
      described = dv.describe
      expect(described[:categories]).to eq 2
      expect(described[:min_freq]).to eq 1
      expect(described[:min_category]).to eq 'hi'
    end

    it 'refuses to rename a category to one' do
      expect { dv.rename_categories 'lo' => nil }.to raise_error ArgumentError
      expect(dv.to_a).to eq ['lo', 'hi', nil, Float::NAN, 'lo']
      expect(dv.categories).to eq %w[lo hi]
    end

    it 'lets #replace_values replace a category with one' do
      dv.replace_values 'lo', nil
      expect(dv.to_a).to eq ['lo', 'hi', nil, Float::NAN, 'lo'].map { |value| value == 'lo' ? nil : value }
      expect(dv.categories).to eq %w[hi]
      expect(dv.base_category).to eq 'hi'
    end
  end

  context '#min and #max with categories no value uses' do
    let(:dv) { DaruLite::Vector.new %w[b c b], type: :category, categories: %w[a b c d], ordered: true }

    it 'return the smallest and largest values present' do
      expect(dv.min).to eq 'b'
      expect(dv.max).to eq 'c'
    end

    it 'return nil when there is no value' do
      empty = DaruLite::Vector.new [nil], type: :category, categories: %w[a b], ordered: true
      expect(empty.min).to be_nil
      expect(empty.max).to be_nil
    end
  end

  context '#sort on an unordered vector' do
    let(:dv) { DaruLite::Vector.new %w[b a c a], type: :category, categories: %w[c b a] }
    subject { dv.sort }

    its(:to_a) { is_expected.to eq %w[c b a a] }
    its(:'index.to_a') { is_expected.to eq [2, 0, 1, 3] }
    its(:ordered?) { is_expected.to be false }

    context 'with the default categories, in order of appearance' do
      let(:dv) { DaruLite::Vector.new %w[b a c a], type: :category }

      its(:to_a) { is_expected.to eq %w[b a a c] }
    end
  end

  context '#delete_at keeping the labels a CategoricalIndex repeats' do
    let(:dv) do
      DaruLite::Vector.new %w[a b c], type: :category, index: DaruLite::CategoricalIndex.new(%i[x y x])
    end
    before { dv.delete_at :y }

    it 'keeps a CategoricalIndex the size of the values' do
      expect(dv.index).to be_a DaruLite::CategoricalIndex
      expect(dv.index.to_a).to eq %i[x x]
      expect(dv.to_a).to eq %w[a c]
    end
  end

  context '#concat on a CategoricalIndex that repeats a label' do
    let(:dv) do
      DaruLite::Vector.new %w[a b], type: :category, index: DaruLite::CategoricalIndex.new(%i[x x])
    end
    before { dv.concat 'a', :y }

    it 'keeps a CategoricalIndex the size of the values' do
      expect(dv.index).to be_a DaruLite::CategoricalIndex
      expect(dv.index.to_a).to eq %i[x x y]
      expect(dv.to_a).to eq %w[a b a]
    end
  end

  context 'NaN values that are distinct objects' do
    let(:dv) { DaruLite::Vector.new [1, 0.0 / 0.0, 2, 0.0 / 0.0], type: :category }

    it 'stores every NaN under one key' do
      expect(dv.count(Float::NAN)).to eq 2
      expect(dv.count(0.0 / 0.0)).to eq 2
      expect(dv.count_values(0.0 / 0.0)).to eq 2
      expect(dv.include_values?(0.0 / 0.0)).to be true
      expect(dv.positions(0.0 / 0.0)).to eq [1, 3]
      expect(dv.reject_values(Float::NAN).to_a).to eq [1, 2]
    end

    it 'counts the NaN values set or appended later' do
      dv[0] = 0.0 / 0.0
      dv.concat 0.0 / 0.0, 4
      expect(dv.count(Float::NAN)).to eq 4
    end

    it 'replaces them all' do
      dv.replace_values 0.0 / 0.0, 3
      expect(dv.to_a).to eq [1, 3, 2, 3]
    end

    it 'finds them after a Marshal round trip' do
      loaded = Marshal.load(Marshal.dump(dv)) # rubocop:disable Security/MarshalLoad
      expect(loaded.count(Float::NAN)).to eq 2
      expect(loaded.include_values?(0.0 / 0.0)).to be true
    end
  end

  context 'comparing with another vector' do
    let(:dv) { DaruLite::Vector.new %i[lo hi], type: :category, categories: %i[lo hi], ordered: true }

    it 'ranks the other values by this vector\'s categories' do
      other = DaruLite::Vector.new %i[hi lo], type: :category, categories: %i[hi lo], ordered: true
      expect(dv.lt(other).to_a).to eq [true, false]
      expect(dv.mt(other).to_a).to eq [false, true]
    end

    it 'compares with a vector that is not a category vector' do
      expect(dv.lt(DaruLite::Vector.new([:hi, nil])).to_a).to eq [true, false]
    end

    it 'raises for a value that is not a category' do
      expect { dv.lt(DaruLite::Vector.new(%i[zz hi])) }.to raise_error ArgumentError
    end

    it 'tests equality by value' do
      other = DaruLite::Vector.new %i[lo lo], type: :category, categories: %i[hi lo]
      expect(dv.eq(other).to_a).to eq [true, false]
      expect(dv.not_eq(other).to_a).to eq [false, true]
    end

    it 'raises for a vector of another size' do
      expect { dv.eq(DaruLite::Vector.new(%i[lo hi lo])) }.to raise_error SizeError
    end
  end

  # Like pandas, no value equals a missing one, a missing value included
  context 'testing equality with a missing value' do
    let(:dv) { DaruLite::Vector.new [1, Float::NAN, nil], type: :category }

    it { expect(dv.eq(dv).to_a).to eq [true, false, false] }
    it { expect(dv.not_eq(dv).to_a).to eq [false, true, true] }
    it { expect(dv.eq(Float::NAN).to_a).to eq [false, false, false] }
    it { expect(dv.eq(nil).to_a).to eq [false, false, false] }
    it { expect(dv.not_eq(Float::NAN).to_a).to eq [true, true, true] }
  end

  it 'ranks a value equal to a category under ==' do
    dv = DaruLite::Vector.new [1, 2, 3], type: :category, ordered: true
    expect(dv.lt(2.0).to_a).to eq [true, false, false]
    expect(dv.lt(DaruLite::Vector.new([2.0, 2.0, 2.0])).to_a).to eq [true, false, false]
  end

  describe 'methods inherited from DaruLite::Vector' do
    let(:dv) do
      DaruLite::Vector.new(
        [:b, :a, nil, :b, :c], type: :category, name: :x, index: %i[p q r s t],
                               categories: [:c, :b, :a, :d], ordered: true
      ).tap do |vector|
        vector.base_category = :a
        vector.coding_scheme = :deviation
      end
    end

    shared_examples 'a category vector like dv' do
      it { is_expected.to be_an_instance_of described_class }
      its(:name) { is_expected.to eq :x }
      its(:categories) { is_expected.to eq [:c, :b, :a, :d] }
      its(:ordered?) { is_expected.to be true }
      its(:base_category) { is_expected.to eq :a }
      its(:coding_scheme) { is_expected.to eq :deviation }
    end

    it 'overrides, supports or refuses every public method of a Vector' do
      # Inherited methods that work on a category vector, through its values, positions or codes
      supported = %i[
        all? any? apply_method apply_method_on_sub_vector apply_where bootstrap cast clone_structure daru_lite_vector
        db_type delete delete_if detach_index divide_or_zero dtype dup dv each_index each_with_index empty? factors
        get_sub_vector group_by has_index? head in index index_of_max_by index_of_min_by indexes inspect is_values
        jackknife keep_if labels labels= lag last match max_by method_missing min_by name name= nm_dtype numeric?
        object? only_numerics proportion recode recode! reindex rename reorder replace_nils replace_nils! reset_index!
        rolling_fillna sample_with_replacement sample_without_replacement sort_by_index split_by_separator
        split_by_separator_freq splitted summary tail to_df to_h to_json to_matrix to_s verify where
      ]
      # Leave out the methods of Object and of the modules other libraries add to it
      vector_methods = DaruLite::Vector.public_instance_methods.select do |method|
        owner = DaruLite::Vector.instance_method(method).owner
        owner == Enumerable || owner.name.start_with?('DaruLite::')
      end
      overridden = vector_methods.select do |method|
        [described_class, DaruLite::Categorical].include?(described_class.instance_method(method).owner)
      end
      enumerable = Enumerable.public_instance_methods

      expect(vector_methods - overridden - enumerable - supported - described_class::UNSUPPORTED_METHODS).to eq []
      expect(supported & overridden).to eq []
      expect(described_class::UNSUPPORTED_METHODS - vector_methods).to eq []
    end

    described_class::UNSUPPORTED_METHODS.each do |method|
      it "refuses ##{method}" do
        expect { dv.public_send(method, 1) }
          .to raise_error(TypeError, "Vector##{method} is not supported on a category vector: " \
                                     'convert it with #to_non_category first')
      end
    end

    context 'Enumerable methods, through #each' do
      it { expect(dv.include?(:c)).to be true }
      it { expect(dv.first(2)).to eq %i[b a] }
      it { expect(dv.tally).to eq(b: 2, a: 1, nil => 1, c: 1) }
      it { expect(dv.each_slice(2).to_a).to eq [%i[b a], [nil, :b], [:c]] }
      it { expect(dv.compact).to eq %i[b a b c] }
    end

    context 'comparison operators' do
      it { expect((dv < :b).to_a).to eq [false, false, false, false, true] }
      it { expect((dv <= :b).to_a).to eq [true, false, false, true, true] }
      it { expect((dv > :b).to_a).to eq [false, true, false, false, false] }
      it { expect((dv >= :b).to_a).to eq [true, true, false, true, false] }
    end

    context '#data' do
      it { expect(dv.data).to eq [:b, :a, nil, :b, :c] }
      it { expect { dv.data << :c }.not_to(change { dv.to_a }) }
    end

    context '#count with a block' do
      it { expect(dv.count { |value| value == :b }).to eq 2 }
      it { expect(dv.proportion(:b)).to eq 0.5 }
    end

    context '#minmax' do
      it { expect(dv.minmax).to eq %i[c a] }
      it { expect { dv.tap { |vector| vector.ordered = false }.minmax }.to raise_error ArgumentError }
      it { expect(dv.minmax { |a, b| a.to_s <=> b.to_s }).to eq [nil, :c] }
      it { expect(dv.tap { |vector| vector.ordered = false }.minmax { |a, b| a.to_s <=> b.to_s }).to eq [nil, :c] }
    end

    context 'Marshal' do
      subject { Marshal.load(Marshal.dump(dv)) }

      it_behaves_like 'a category vector like dv'
      its(:to_a) { is_expected.to eq [:b, :a, nil, :b, :c] }
      its(:'index.to_a') { is_expected.to eq %i[p q r s t] }
    end

    context 'values and positions' do
      it { expect(dv.splitted).to eq [[:b], [:a], nil, [:b], [:c]] }
      it { expect(dv.split_by_separator.transform_values(&:to_a)).to eq(b: [1, 0, nil, 1, 0], a: [0, 1, nil, 0, 0], c: [0, 0, nil, 0, 1]) }
      it { expect(dv.split_by_separator_freq).to eq(b: 2, a: 1, c: 1) }
      it { expect(dv.match(/b/)).to eq [true, false, false, true, false] }
      it { expect(dv.any? { |value| value == :c }).to be true }
      it { expect(dv.all? { |value| value == :c }).to be false }
      it { expect(dv.verify { |value| value == :b }).to eq(1 => :a, 2 => nil, 4 => :c) }
      it { expect(dv.value_counts.to_h).to eq(c: 1, b: 2, a: 1, d: 0) }
      it { expect(dv.value_counts.to_h).to eq dv.frequencies.to_h }
      it { expect(dv.proportions).to eq(c: 0.25, b: 0.5, a: 0.25, d: 0.0) }
      it { expect(DaruLite::Vector.new([nil, Float::NAN], type: :category, categories: %w[a b]).proportions).to eq('a' => 0.0, 'b' => 0.0) }
      it { expect(dv.mode).to eq :b }
      it { expect(DaruLite::Vector.new([nil, nil, :a], type: :category).mode).to eq :a }
      it { expect(DaruLite::Vector.new([nil, nil], type: :category).mode).to be_nil }
      it { expect(DaruLite::Vector.new([:a, :b, nil, nil], type: :category).mode.to_a).to eq %i[a b] }

      context 'with a NaN' do
        let(:with_nan) { DaruLite::Vector.new [:a, Float::NAN, :a, :b], type: :category }

        it { expect(with_nan.value_counts.to_h).to eq(a: 2, b: 1) }
        it { expect(with_nan.proportions).to eq(a: 2 / 3.0, b: 1 / 3.0) }
        it { expect(with_nan.mode).to eq :a }
      end
      it { expect(dv.sorted_data).to eq [nil, :c, :b, :b, :a] }
      it { expect(dv.sorted_data { |a, b| b.to_s <=> a.to_s }).to eq [:c, :b, :b, :a, nil] }
      it { expect(dv.jackknife(b_share: ->(v) { v.count { |value| value == :b }.to_f })[:b_share].size).to eq 5 }
      it { expect(dv.rolling_count(2).to_a).to eq [nil, 2, 1, 1, 2] }
    end

    context '#ranked' do
      subject { dv.ranked }

      it { is_expected.to be_an_instance_of DaruLite::Vector }
      its(:to_a) { is_expected.to eq [2.5, 4, nil, 2.5, 1] }
      its(:'index.to_a') { is_expected.to eq %i[p q r s t] }

      context 'when unordered, by category order too' do
        before { dv.ordered = false }

        its(:to_a) { is_expected.to eq [2.5, 4, nil, 2.5, 1] }
      end
    end

    context '#index_of_max and #index_of_min' do
      it { expect(dv.index_of_max).to eq :q }
      it { expect(dv.index_of_min).to eq :t }
      it { expect(dv.index_of_max(2)).to eq %i[q p] }
      it { expect(dv.index_of_min(3)).to eq %i[t p s] }
      it { expect(dv.index_of_max { |a, b| a.to_s <=> b.to_s }).to eq :t }
      it { expect(dv.tap { |vector| vector.ordered = false }.index_of_max).to eq :q }
      it { expect(dv.max_index.to_h).to eq(q: :a) }
      it { expect(dv.tap { |vector| vector.categories = [:a, :b, :c, :d] }.max_index.to_h).to eq(t: :c) }
      it { expect(dv.tap { |vector| vector.ordered = false }.max_index.to_h).to eq(q: :a) }
      it { expect(dv.max_index.name).to eq :x }
      it { expect(DaruLite::Vector.new([nil, nil], type: :category, index: %i[m n]).max_index.to_h).to eq(m: nil) }
    end

    context '#lag' do
      subject { dv.lag }

      it_behaves_like 'a category vector like dv'
      its(:to_a) { is_expected.to eq [nil, :b, :a, nil, :b] }
      its(:'index.to_a') { is_expected.to eq %i[p q r s t] }

      context 'backward' do
        subject { dv.lag(-2) }

        its(:to_a) { is_expected.to eq [nil, :b, :c, nil, nil] }
      end
    end

    context '#clone_structure' do
      subject { dv.clone_structure }

      it_behaves_like 'a category vector like dv'
      its(:to_a) { is_expected.to eq [nil] * 5 }
    end

    context '#delete_if' do
      subject { dv.delete_if { |value| value == :b } }

      it_behaves_like 'a category vector like dv'
      its(:to_a) { is_expected.to eq [:a, nil, :c] }
      its(:'index.to_a') { is_expected.to eq %i[q r t] }
    end

    context '#keep_if' do
      subject { dv.keep_if { |value| value == :b } }

      it_behaves_like 'a category vector like dv'
      its(:to_a) { is_expected.to eq %i[b b] }
      its(:'index.to_a') { is_expected.to eq %i[p s] }
    end

    context '#map!' do
      subject { dv.map! { |value| value.nil? ? nil : value.to_s } }

      it { is_expected.to be dv }
      its(:to_a) { is_expected.to eq ['b', 'a', nil, 'b', 'c'] }
      its(:categories) { is_expected.to eq ['c', 'b', 'a', 'd'] }
      its(:base_category) { is_expected.to eq 'a' }
      its(:coding_scheme) { is_expected.to eq :deviation }
      its(:ordered?) { is_expected.to be true }

      context 'mapping categories to the same value' do
        subject { dv.map! { |value| value == :a ? :b : value } }

        its(:to_a) { is_expected.to eq [:b, :b, nil, :b, :c] }
        its(:categories) { is_expected.to eq [:c, :b, :d] }
        its(:base_category) { is_expected.to eq :b }
      end

      context 'mapping a category to nil' do
        subject { dv.map! { |value| value == :c ? nil : value } }

        its(:to_a) { is_expected.to eq [:b, :a, nil, :b, nil] }
        its(:categories) { is_expected.to eq %i[b a d] }
      end
    end

    context '#recode' do
      subject { dv.recode { |value| value.nil? ? nil : value.to_s } }

      it { is_expected.not_to be dv }
      it { is_expected.to be_an_instance_of described_class }
      its(:to_a) { is_expected.to eq ['b', 'a', nil, 'b', 'c'] }
      its(:base_category) { is_expected.to eq 'a' }
      it { expect { subject }.not_to(change { dv.to_a }) }
    end

    context '#recode!' do
      it { expect(dv.recode!(&:to_s).to_a).to eq ['b', 'a', nil, 'b', 'c'] }
    end

    context '#detach_index' do
      subject { dv.detach_index }

      its(:'vectors.to_a') { is_expected.to eq %i[index values] }
      its(:'index.to_a') { is_expected.to eq [0, 1, 2, 3, 4] }
      it { expect(subject[:index].to_a).to eq %i[p q r s t] }
      it { expect(subject[:values].to_a).to eq [:b, :a, nil, :b, :c] }
      it { expect(subject[:values].categories).to eq [:c, :b, :a, :d] }
    end

    context '#rolling_fillna' do
      let(:dv) { DaruLite::Vector.new [nil, :a, nil, :b, Float::NAN], type: :category }

      it { expect(dv.rolling_fillna.to_a).to eq [nil, :a, :a, :b, :b] }
      it { expect(dv.rolling_fillna(:backward).to_a.first(4)).to eq %i[a a b b] }
      it { expect(dv.rolling_fillna(:backward).to_a.last).to be_nan }
      it { expect(dv.rolling_fillna!).to be dv }
      it { expect { dv.rolling_fillna }.not_to(change { dv.to_a.first(4) }) }
    end

    context '#replace_nils' do
      it { expect(dv.replace_nils(:a).to_a).to eq %i[b a a b c] }
      it { expect(dv.replace_nils(:a).base_category).to eq :a }
      it { expect { dv.replace_nils(:z) }.to raise_error ArgumentError, /not a category/ }
    end

    context 'subsets' do
      %i[head tail last].each do |method|
        context "##{method}" do
          subject { dv.public_send(method, 2) }

          it_behaves_like 'a category vector like dv'
        end
      end

      context '#get_sub_vector' do
        subject { dv.get_sub_vector([0, 1]) }

        it_behaves_like 'a category vector like dv'
        its(:to_a) { is_expected.to eq %i[b a] }
      end

      context '#dup' do
        subject { dv.dup }

        it_behaves_like 'a category vector like dv'
      end

      context '#[]' do
        subject { dv[:p, :q] }

        it_behaves_like 'a category vector like dv'
      end

      context '#at' do
        subject { dv.at(0, 1) }

        it_behaves_like 'a category vector like dv'
      end

      context '#where' do
        subject { dv.where(dv.eq(:b)) }

        it_behaves_like 'a category vector like dv'
        its(:to_a) { is_expected.to eq %i[b b] }
      end

      context '#factors' do
        subject { dv.factors }

        its(:to_a) { is_expected.to eq %i[b a c] }
        its(:base_category) { is_expected.to eq :a }
      end
    end

    context '#reorder and #sort_by_index' do
      let(:dv) { DaruLite::Vector.new %i[a b c], type: :category, index: [2, 0, 1], categories: %i[c b a] }

      it { expect(dv.reorder([1, 2, 0]).to_a).to eq %i[b c a] }
      it { expect(dv.reorder([1, 2, 0]).index.to_a).to eq [0, 1, 2] }
      it { expect(dv.reorder([1, 2, 0]).categories).to eq %i[c b a] }
      it { expect(dv.sort_by_index.to_h).to eq(0 => :b, 1 => :c, 2 => :a) }
      it { expect(dv.sort_by_index(ascending: false).to_h).to eq(2 => :a, 1 => :c, 0 => :b) }
    end

    context '#reindex' do
      subject { dv.reindex(%i[t s r q p]) }

      it_behaves_like 'a category vector like dv'
      it { expect(subject.to_h).to eq dv.to_h }
    end

    context 'methods that already worked' do
      it { expect(dv.bootstrap([:size], 2).vectors.to_a).to eq [:size] }
      it { expect(dv.db_type).to eq 'VARCHAR (255)' }
      it { expect(dv.delete(:b).to_a).to eq [:a, nil, :b, :c] }
      it { expect(dv.in([:a]).to_a).to eq [false, true, false, false, false] }
      it { expect(dv.is_values(:a).to_a).to eq [false, true, false, false, false] }
      it { expect(DaruLite::Vector.new([1, :a, 2], type: :category).only_numerics.to_a).to eq [1, 2] }
      it { expect(dv.apply_method(:size)).to eq 5 }
      it { expect(dv.apply_where(dv.eq(:b)) { :a }.to_a).to eq [:a, :a, nil, :a, :c] }
      it { expect(dv.divide_or_zero(0).to_a).to eq [:b, :a, nil, :b, :c] }
      it { expect { dv.divide_or_zero(2) }.to raise_error TypeError, /Vector#\/ is not supported/ }
      it { expect(dv.group_by(:x).groups.keys).to eq [[nil], [:a], [:b], [:c]] }
      it { expect(dv.indexes(:b)).to eq %i[p s] }
      it { expect(dv.has_index?(:p)).to be true }
      it { expect(dv.index_of_max_by(&:to_s)).to eq :t }
      it { expect(dv.max_by(&:to_s)).to eq :c }
      it { expect(dv.summary).to include 'non-missing:4' }
      it { expect(dv.to_h).to eq(p: :b, q: :a, r: nil, s: :b, t: :c) }
      it { expect(dv.to_matrix).to eq Matrix[[:b, :a, nil, :b, :c]] }
      it { expect(dv.to_s).to eq '#<DaruLite::CategoryVector: x(5):category>' }
      it { expect(dv.inspect).to start_with '#<DaruLite::CategoryVector(5):category>' }
      it { expect(dv.sample_without_replacement(4)).to match_array %i[b a b c] }
      it { expect(dv.reset_index!.index.to_a).to eq [0, 1, 2, 3, 4] }
      it { expect(dv.p).to eq :b }
    end
  end
end

describe DaruLite::DataFrame, "categorical" do
  context 'built from a Hash that mixes a category vector and arrays' do
    let(:df) { DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[a b], type: :category), v: [1, 2] }) }

    it { expect(df[:k]).to be_a DaruLite::CategoryVector }
    it { expect(df[:k].to_a).to eq %i[a b] }

    it 'pads a shorter category vector with nil, as it pads an array' do
      df = DaruLite::DataFrame.new({ a: [1, 2, 3], k: DaruLite::Vector.new(%i[x y], type: :category) })
      expect(df[:k]).to be_a DaruLite::CategoryVector
      expect(df[:k].to_a).to eq [:x, :y, nil]
    end
  end

  # Like pandas: a column stays a category vector only when every source has the same categories and order flag
  context '#concat' do
    let(:df1) do
      DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[a b], type: :category, ordered: true),
                                v: DaruLite::Vector.new([1, 2]) })
    end
    let(:df2) do
      DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[b], type: :category, categories: %i[a b], ordered: true),
                                v: DaruLite::Vector.new([3]) })
    end
    subject(:column) { df1.concat(df2)[:k] }

    it { is_expected.to be_a DaruLite::CategoryVector }
    it { expect(column.to_a).to eq %i[a b b] }
    it { expect(column.categories).to eq %i[a b] }
    it { expect(column).to be_ordered }

    it 'keeps unordered categories that are the same in another order, in the first order' do
      df1 = DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[a b], type: :category) })
      df2 = DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[b], type: :category, categories: %i[b a]) })
      expect(df1.concat(df2)[:k].categories).to eq %i[a b]
    end

    it 'keeps a category vector that the other DataFrame lacks, filled with nil' do
      df = DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[a b], type: :category), v: [1, 2] })
      column = df.concat(DaruLite::DataFrame.new({ v: [3] }))[:k]
      expect(column).to be_a DaruLite::CategoryVector
      expect(column.to_a).to eq [:a, :b, nil]
    end

    it 'gives a plain vector with a plain vector holding other values' do
      column = df1.concat(DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[c]) }))[:k]
      expect(column).to be_an_instance_of DaruLite::Vector
      expect(column.to_a).to eq %i[a b c]
    end

    it 'gives a plain vector with other categories' do
      df2 = DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[c], type: :category, ordered: true) })
      expect(df1.concat(df2)[:k]).to be_an_instance_of DaruLite::Vector
    end

    it 'gives a plain vector with the same categories in another order when ordered' do
      df2 = DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[b], type: :category, categories: %i[b a], ordered: true) })
      expect(df1.concat(df2)[:k]).to be_an_instance_of DaruLite::Vector
    end

    it 'gives a plain vector when only one side is ordered' do
      df2 = DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[a b], type: :category) })
      expect(df1.concat(df2)[:k]).to be_an_instance_of DaruLite::Vector
    end
  end

  context '#join' do
    let(:left) do
      DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[a b], type: :category, categories: %i[a b c]),
                                x: DaruLite::Vector.new(%i[p q], type: :category) })
    end
    let(:right) do
      DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[b c], type: :category, categories: %i[a b c]),
                                y: DaruLite::Vector.new([3, 4]) })
    end
    subject(:joined) { left.join(right, on: [:k], how: :outer) }

    it 'keeps the category vectors, a key only when both sides have the same categories' do
      expect(joined[:k]).to be_a DaruLite::CategoryVector
      expect(joined[:k].categories).to eq %i[a b c]
      expect(joined[:x]).to be_a DaruLite::CategoryVector
      expect(joined[:x].to_a).to eq [:p, :q, nil]
      expect(joined[:y]).to be_an_instance_of DaruLite::Vector
    end

    it 'gives a plain key when the other side holds it as a plain vector' do
      right = DaruLite::DataFrame.new({ k: DaruLite::Vector.new(%i[b d]), y: DaruLite::Vector.new([3, 4]) })
      key = left.join(right, on: [:k], how: :outer)[:k]
      expect(key).to be_an_instance_of DaruLite::Vector
      expect(key.to_a).to eq %i[a b d]
    end
  end

  context "#to_category" do
    let(:df) do
      DaruLite::DataFrame.new({
        a: [1, 2, 3, 4, 5],
        b: ['first', 'second', 'first', 'second', 'third'],
        c: ['a', 'b', 'a', 'b', nil]
      })
    end
    before { df.to_category :b, :c }
    subject { df }

    it { is_expected.to be_a DaruLite::DataFrame }
    its(:'b.type') { is_expected.to eq :category }
    its(:'c.type') { is_expected.to eq :category }
    its(:'a.count') { is_expected.to eq 5 }
    its(:'c.count') { is_expected.to eq 5 }
    it { expect(df.c.count('a')).to eq 2 }
    it { expect(df.c.count(nil)).to eq 1 }
    it { expect(df.b).to be_an_instance_of DaruLite::CategoryVector }
    it { expect(df.a).to be_an_instance_of DaruLite::Vector }
  end

  context "#dup" do
    let(:df) do
      DaruLite::DataFrame.new({ a: [1, 2, 3], b: %w[x y x] }).tap do |frame|
        frame.to_category :b
        frame.b.base_category = 'y'
        frame.b.coding_scheme = :helmert
      end
    end
    subject { df.dup.b }

    it { is_expected.to be_an_instance_of DaruLite::CategoryVector }
    it { is_expected.not_to be df.b }
    its(:to_a) { is_expected.to eq %w[x y x] }
    its(:base_category) { is_expected.to eq 'y' }
    its(:coding_scheme) { is_expected.to eq :helmert }
  end

  context "#row_at" do
    let(:df) { DaruLite::DataFrame.new({ a: [1, 2], b: %w[x y] }).tap { |frame| frame.to_category :b } }

    it { expect(df.row_at(1).to_a).to eq [2, 'y'] }
  end

  context "#interact_code" do
    context "two vectors" do
      let(:df) do
        DaruLite::DataFrame.new({
          a: [1, 2, 3, 4, 5],
          b: ['first', 'second', 'first', 'second', 'third'],
          c: ['a', 'b', 'a', 'b', 'c']
        })
      end
      before do
        df.to_category :b, :c
        df[:b].categories = ['first', 'second', 'third']
        df[:c].categories = ['a', 'b', 'c']
      end

      context "both full" do
        subject { df.interact_code [:b, :c], [true, true] }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [5, 9] }
        it { expect(subject['b_first:c_a'].to_a).to eq [1, 0, 1, 0, 0] }
        it { expect(subject['b_first:c_b'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_first:c_c'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_second:c_a'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_second:c_b'].to_a).to eq [0, 1, 0, 1, 0] }
        it { expect(subject['b_second:c_c'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_third:c_a'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_third:c_b'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_third:c_c'].to_a).to eq [0, 0, 0, 0, 1] }
      end

      context "one full" do
        subject { df.interact_code [:b, :c], [true, false] }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [5, 6] }
        it { expect(subject['b_first:c_b'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_first:c_c'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_second:c_b'].to_a).to eq [0, 1, 0, 1, 0] }
        it { expect(subject['b_second:c_c'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_third:c_b'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_third:c_c'].to_a).to eq [0, 0, 0, 0, 1] }
      end

      context "none full" do
        subject { df.interact_code [:b, :c], [false, false] }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [5, 4] }
        it { expect(subject['b_second:c_b'].to_a).to eq [0, 1, 0, 1, 0] }
        it { expect(subject['b_second:c_c'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_third:c_b'].to_a).to eq [0, 0, 0, 0, 0] }
        it { expect(subject['b_third:c_c'].to_a).to eq [0, 0, 0, 0, 1] }
      end
    end

    context "more than two vectors" do
      let(:df) do
        DaruLite::DataFrame.new({
          a: [1, 1, 2],
          b: [2, 2, 3],
          c: [3, 3, 4]
        })
      end
      before { df.to_category :a, :b, :c }
      subject { df.interact_code [:a, :b, :c], [false, false, true] }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:shape) { is_expected.to eq [3, 2] }
      it { expect(subject['a_2:b_3:c_3'].to_a).to eq [0, 0, 0] }
      it { expect(subject['a_2:b_3:c_4'].to_a).to eq [0, 0, 1] }
    end
  end

  context "#sort!" do
    let(:df) do
      DaruLite::DataFrame.new({
        a: [1, 2, 1, 4, 5],
        b: ['II', 'I', 'III', 'II', 'I'],
      })
    end
    before do
      df[:b] = df[:b].to_category ordereed: true, categories: ['I', 'II', 'III']
      df.sort! [:a, :b]
    end
    subject { df }

    its(:shape) { is_expected.to eq [5, 2] }
    its(:'a.to_a') { is_expected.to eq [1, 1, 2, 4, 5] }
    its(:'b.to_a') { is_expected.to eq ['II', 'III', 'I', 'II', 'I'] }
  end

  context "#split_by_category" do
    let(:df) do
      DaruLite::DataFrame.new({
        a: [1, 2, 3, 4, 5, 6, 7],
        b: [3, 2, 2, 35, 3, 2, 5],
        cat: [:I, :II, :I, :III, :I, :III, :II]
      })
    end
    let(:df1) do
      DaruLite::DataFrame.new({
        a: [1, 3, 5],
        b: [3, 2, 3]
      }, name: :I, index: [0, 2, 4])
    end
    let(:df2) do
      DaruLite::DataFrame.new({
        a: [2, 7],
        b: [2, 5]
      }, name: :II, index: [1, 6])
    end
    let(:df3) do
      DaruLite::DataFrame.new({
        a: [4, 6],
        b: [35, 2]
      }, name: :III, index: [3, 5])
    end
    before { df.to_category :cat }
    subject { df.split_by_category :cat }

    it { is_expected.to be_a Array }
    its(:size) { is_expected.to eq 3 }
    its(:first) { is_expected.to eq df1 }
    it { expect(subject[1]).to eq df2 }
    its(:last) { is_expected.to eq df3 }
  end
end
