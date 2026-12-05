shared_examples_for 'an indexable DataFrame' do
  describe "#set_index" do
    let(:df) do
      DaruLite::DataFrame.new(
        {
          a: [1,2,3,4,5],
          b: ['a','b','c','d','e'],
          c: [11,22,33,44,55]
        }
      )
    end

    it "sets a particular column as the index and deletes that column" do
      df.set_index(:b)
      expect(df).to eq(
        DaruLite::DataFrame.new({
          a: [1,2,3,4,5],
          c: [11,22,33,44,55]
          }, index: ['a','b','c','d','e'])
        )
    end

    it "sets a particular column as index but keeps that column" do
      expect(df.set_index(:c, keep: true)).to eq(
        DaruLite::DataFrame.new({
          a: [1,2,3,4,5],
          b: ['a','b','c','d','e'],
          c: [11,22,33,44,55]
          }, index: [11,22,33,44,55]))
      expect(df[:c]).to eq(df[:c])
    end

    it "sets categorical index if categorical is true" do
      data = {
        a: [1, 2, 3, 4, 5],
        b: [:a, 1, :a, 1, 'c'],
        c: %w[a b c d e]
      }
      df = DaruLite::DataFrame.new(data)
      df.set_index(:b, categorical: true)
      expected = DaruLite::DataFrame.new(
        data.slice(:a, :c),
        index: DaruLite::CategoricalIndex.new(data[:b])
      )
      expect(df).to eq(expected)
    end

    it "sets a category vector with unique values as the index" do
      df = DaruLite::DataFrame.new(
        a: DaruLite::Vector.new([1, 2, 3]),
        b: DaruLite::Vector.new(%w[x y z], type: :category)
      )
      df.set_index(:b)
      expect(df).to eq(DaruLite::DataFrame.new({ a: [1, 2, 3] }, index: %w[x y z]))
    end

    it "raises error if all elements in a category vector aren't unique" do
      df = DaruLite::DataFrame.new(
        a: DaruLite::Vector.new([1, 2, 3]),
        b: DaruLite::Vector.new(%w[x y x], type: :category)
      )
      expect { df.set_index(:b) }.to raise_error(ArgumentError)
    end

    it "raises error if all elements in the column aren't unique" do
      jholu = DaruLite::DataFrame.new({
        a: ['a','b','a'],
        b: [1,2,4]
        })

      expect {
        jholu.set_index(:a)
      }.to raise_error(ArgumentError)
    end

    it "sets multiindex if array is given" do
      df = DaruLite::DataFrame.new({
        a: %w[a a b b],
        b: [1, 2, 1, 2],
        c: %w[a b c d]
      })
      df.set_index(%i[a b])
      expected =
        DaruLite::DataFrame.new(
          { c: %w[a b c d] },
          index: DaruLite::MultiIndex.from_tuples(
            [['a', 1], ['a', 2], ['b', 1], ['b', 2]]
          )
        ).tap do |df|
          df.index.name = %i[a b]
          df
        end
      expect(df).to eq(expected)
    end
  end

  describe "#reindex" do
    subject { df.reindex(DaruLite::Index.new([1,3,0,8,2])) }

    let(:df) do
      DaruLite::DataFrame.new({
        a: [1,2,3,4,5],
        b: [11,22,33,44,55],
        c: %w(a b c d e)
      })
    end

    it "re indexes and aligns accordingly" do
      expect(subject).to eq(
        DaruLite::DataFrame.new(
          {
            a: [2,4,1,nil,3],
            b: [22,44,11,nil,33],
            c: ['b','d','a',nil,'c']
          },
          index: DaruLite::Index.new([1,3,0,8,2])
        )
      )
    end

    it { is_expected.to_not eq(df) }

    context 'with a named index, missing values and a category vector' do
      subject(:reindexed) { df.reindex(new_index) }

      let(:index) { DaruLite::Index.new(%w[a b c d e], name: 'label') }
      let(:new_index) { DaruLite::Index.new(%w[b z a], name: 'new') }
      let(:df) do
        DaruLite::DataFrame.new(
          { a: [1, 2, 3, 4, 5], b: [nil, 'y', 'z', 'x', 'y'] }, order: %i[a b], index:, name: 'frame'
        ).tap do |df|
          df[:k] = DaruLite::Vector.new(%w[p q p q r], type: :category, categories: %w[r q p s], index:)
        end
      end

      it 'returns a new frame and leaves the receiver as it was' do
        expect(reindexed).not_to equal(df)
        expect(df.index).to eq(index)
        expect(df[:a].to_a).to eq([1, 2, 3, 4, 5])
      end

      it 'uses the given index' do
        expect(reindexed.index).to equal(new_index)
        expect(reindexed.map(&:index)).to all(eq(new_index))
      end

      it 'keeps the frame name and vector names' do
        expect(reindexed.name).to eq('frame')
        expect(reindexed.vectors.to_a).to eq(%i[a b k])
        expect(reindexed[:a].name).to eq(:a)
      end

      it 'takes the row of each known label and gives nil rows for new labels' do
        expect(reindexed[:a].to_a).to eq([2, nil, 1])
        expect(reindexed[:b].to_a).to eq(['y', nil, nil])
      end

      it 'keeps a category vector a category, with all its categories' do
        expect(reindexed[:k]).to be_category
        expect(reindexed[:k].to_a).to eq(['q', nil, 'p'])
        expect(reindexed[:k].categories).to eq(%w[r q p s])
      end
    end

    context 'with Range labels' do
      subject { df.reindex(DaruLite::Index.new([(1..2), (0..1), :q])) }

      let(:df) { DaruLite::DataFrame.new({ a: [1, 2] }, index: [(1..2), :q]) }

      it 'looks them up as labels, not as positions' do
        expect(subject[:a].to_a).to eq([1, nil, 2])
      end
    end

    context 'with an empty new index' do
      subject { df.reindex(DaruLite::Index.new([])) }

      its(:'index.to_a') { is_expected.to eq([]) }
      its(:'vectors.to_a') { is_expected.to eq(%i[a b c]) }
      it { expect(subject.map(&:to_a)).to eq([[], [], []]) }
    end

    context 'with a CategoricalIndex that repeats a label' do
      subject { df.reindex(DaruLite::CategoricalIndex.new([1, 1, 9])) }

      its(:index) { is_expected.to eq(DaruLite::CategoricalIndex.new([1, 1, 9])) }
      its(:'a.to_a') { is_expected.to eq([2, 2, nil]) }
      its(:'c.to_a') { is_expected.to eq(['b', 'b', nil]) }
    end

    context 'when the frame has a MultiIndex' do
      subject { df.reindex(new_index) }

      let(:new_index) { DaruLite::MultiIndex.from_tuples([[:b, :x], [:z, :z], [:a, :x]]) }
      let(:df) do
        DaruLite::DataFrame.new(
          { a: [1, 2, 3] },
          index: DaruLite::MultiIndex.from_tuples([[:a, :x], [:a, :y], [:b, :x]])
        )
      end

      its(:index) { is_expected.to eq(new_index) }
      its(:'a.to_a') { is_expected.to eq([3, nil, 1]) }

      context 'with a partial key, which matches several rows' do
        let(:new_index) { DaruLite::Index.new([[:a]]) }

        it { expect { subject }.to raise_error(IndexError) }
      end
    end

    context 'when the vectors have a MultiIndex' do
      subject { df.reindex(DaruLite::Index.new(%i[q z p])) }

      let(:df) do
        DaruLite::DataFrame.new(
          [[1, 2, 3], [4, 5, 6]], order: DaruLite::MultiIndex.from_tuples([[:a, :x], [:a, :y]]), index: %i[p q r]
        )
      end

      its(:vectors) { is_expected.to eq(DaruLite::MultiIndex.from_tuples([[:a, :x], [:a, :y]])) }
      it { expect(subject.map(&:name)).to eq(['ax', 'ay']) }
      it { expect(subject.map(&:to_a)).to eq([[2, nil, 1], [5, nil, 4]]) }
    end

    context 'when the new index is not an Index' do
      it { expect { df.reindex([1, 2]) }.to raise_error(ArgumentError, /Must pass the new index/) }
    end
  end

  describe '#reset_index' do
    context 'when Index' do
      subject do
        DaruLite::DataFrame.new(
          {'vals' => [1,2,3,4,5]},
          index: DaruLite::Index.new(%w[a b c d e], name: 'indices')
        ).reset_index
      end

      it { is_expected.to eq DaruLite::DataFrame.new(
        'indices' => %w[a b c d e],
        'vals' => [1,2,3,4,5]
      )}
    end

    context 'when MultiIndex' do
      subject do
        mi = DaruLite::MultiIndex.from_tuples([
          [0, 'a'], [0, 'b'], [1, 'a'], [1, 'b']
        ])
        mi.name = %w[nums alphas]
        DaruLite::DataFrame.new(
          {'vals' => [1,2,3,4]},
          index: mi
        ).reset_index
      end

      it { is_expected.to eq DaruLite::DataFrame.new(
        'nums' => [0,0,1,1],
        'alphas' => %w[a b a b],
        'vals' => [1,2,3,4]
      )}
    end
  end

  describe "#index=" do
    let(:df) do
      DaruLite::DataFrame.new({
        a: [1,2,3,4,5],
        b: [11,22,33,44,55],
        c: %w(a b c d e)
      })
    end

    it "simply reassigns the index" do
      df.index = DaruLite::Index.new(['4','foo', :bar, 0, 23])
      expect(df.row['foo']).to eq(DaruLite::Vector.new([2,22,'b'], index: [:a,:b,:c]))
    end

    it "raises error for improper length index" do
      expect {
        df.index = DaruLite::Index.new([1,2])
      }.to raise_error(ArgumentError)
    end

    it "is able to accept array" do
      df.index = (1..5).to_a
      expect(df.index).to eq DaruLite::Index.new (1..5).to_a
    end
  end

  describe "#reindex_vectors" do
    it "re indexes vectors and aligns accordingly" do
      df = DaruLite::DataFrame.new({
        a: [1,2,3,4,5],
        b: [11,22,33,44,55],
        c: %w(a b c d e)
      })

      ans = df.reindex_vectors(DaruLite::Index.new([:b, 'a', :a]))
      expect(ans).to eq(DaruLite::DataFrame.new({
        :b  => [11,22,33,44,55],
        'a' => [nil, nil, nil, nil, nil],
        :a  => [1,2,3,4,5]
      }, order: [:b, 'a', :a]))
    end

    it 'raises ArgumentError if argument was not an index' do
      df = DaruLite::DataFrame.new([])
      expect { df.reindex_vectors([]) }.to raise_error(ArgumentError)
    end
  end

  describe '#add_missing_vectors' do
    subject { df.add_missing_vectors(names) }

    let(:df) { DaruLite::DataFrame.new({ a: [1, 2], b: [3, 4] }, index: %i[x y]) }
    let(:names) { %i[b c d] }

    its('vectors.to_a') { is_expected.to eq(%i[a b c d]) }
    its(:index) { is_expected.to eq(df.index) }

    it 'fills the added vectors with nil' do
      expect(subject[:c].to_a).to eq([nil, nil])
    end

    it 'keeps the existing vectors' do
      expect(subject[:b].to_a).to eq([3, 4])
    end

    it 'does not change the receiver' do
      subject

      expect(df.vectors.to_a).to eq(%i[a b])
    end

    context 'when the vectors index is named' do
      before { df.vectors.name = 'columns' }

      its('vectors.name') { is_expected.to eq('columns') }
    end

    context 'when given an Index' do
      let(:names) { DaruLite::Index.new(%i[c]) }

      its('vectors.to_a') { is_expected.to eq(%i[a b c]) }
    end

    it 'names the added vectors' do
      expect(subject[:c].name).to eq(:c)
    end

    context 'when a missing name is given twice' do
      let(:names) { %i[c c] }

      its('vectors.to_a') { is_expected.to eq(%i[a b c]) }
    end

    context 'when no vector is missing' do
      let(:names) { %i[b a] }

      it { is_expected.to eq(df) }
      it { is_expected.not_to equal(df) }
    end

    context 'with MultiIndex vectors' do
      let(:df) do
        DaruLite::DataFrame.new([[1, 2], [3, 4]], order: DaruLite::MultiIndex.from_tuples([%i[a x], %i[a y]]))
      end
      let(:names) { [%i[a y], %i[b x]] }

      its('vectors.to_a') { is_expected.to eq([%i[a x], %i[a y], %i[b x]]) }

      context 'when a tuple is repeated' do
        let(:df) do
          DaruLite::DataFrame.new(
            [[1, 2], [3, 4], [5, 6]],
            order: DaruLite::MultiIndex.from_tuples([%i[a x], %i[a x], %i[b y]])
          )
        end
        let(:names) { [%i[b y], %i[c z]] }

        its('vectors.to_a') { is_expected.to eq([%i[a x], %i[a x], %i[b y], %i[c z]]) }

        it 'keeps every vector, by position' do
          expect(subject.data.map(&:to_a)).to eq([[1, 2], [3, 4], [5, 6], [nil, nil]])
        end
      end
    end

    context 'with CategoricalIndex vectors' do
      let(:df) { DaruLite::DataFrame.new([[1, 2], [3, 4]], order: DaruLite::CategoricalIndex.new(%i[a b])) }
      let(:names) { %i[c] }

      its(:vectors) { is_expected.to eq(DaruLite::Index.new(%i[a b c])) }

      context 'when no vector is missing' do
        let(:names) { %i[a] }

        its(:vectors) { is_expected.to eq(DaruLite::Index.new(%i[a b])) }
      end

      context 'when a label is repeated' do
        let(:df) do
          DaruLite::DataFrame.new([[1, 2], [3, 4], [5, 6]], order: DaruLite::CategoricalIndex.new(%i[a a b]))
        end

        its(:vectors) { is_expected.to eq(DaruLite::CategoricalIndex.new(%i[a a b c])) }

        it 'keeps every vector, by position' do
          expect(subject.data.map(&:to_a)).to eq([[1, 2], [3, 4], [5, 6], [nil, nil]])
        end

        context 'when no vector is missing' do
          let(:names) { %i[a] }

          before { df.vectors.name = 'columns' }

          its('vectors.name') { is_expected.to eq('columns') }
        end
      end
    end
  end

  describe "#vectors=" do
    let(:df) do
      DaruLite::DataFrame.new({
        a: [1,2,3,4,5],
        b: [11,22,33,44,55],
        c: %w(a b c d e)
      })
    end

    it "simply reassigns vectors" do
      df.vectors = DaruLite::Index.new(['b',0,'m'])

      expect(df.vectors).to eq(DaruLite::Index.new(['b',0,'m']))
      expect(df['b']).to eq(DaruLite::Vector.new([1,2,3,4,5]))
      expect(df[0]).to eq(DaruLite::Vector.new([11,22,33,44,55]))
      expect(df['m']).to eq(DaruLite::Vector.new(%w(a b c d e)))
    end

    it "raises error for improper length index" do
      expect {
        df.vectors = DaruLite::Index.new([1,2,'3',4,'5'])
      }.to raise_error(ArgumentError)
    end

    it "change name of vectors in @data" do
      new_index_array = [:k, :l, :m]
      df.vectors = DaruLite::Index.new(new_index_array)

      expect(df.data.map { |vector| vector.name }).to eq(new_index_array)
    end
  end
end
