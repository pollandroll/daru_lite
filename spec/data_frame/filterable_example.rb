shared_examples_for 'a filterable DataFrame' do
  describe '#uniq' do
    let(:df) { DaruLite::DataFrame.from_csv 'spec/fixtures/duplicates.csv' }

    context 'with no args' do
      subject { df.uniq }

      it 'returns the correct result' do
        expect(subject.shape.first).to eq 30
      end
    end

    context 'given a vector' do
      subject { df.uniq('color') }

      it 'returns the correct result' do
        expect(subject.shape.first).to eq 2
      end
    end

    context 'given an array of vectors' do
      subject { df.uniq("color", "director_name") }

      it 'returns the correct result' do
        expect(subject.shape.first).to eq 29
      end
    end

    context 'given a category vector' do
      let(:df) do
        DaruLite::DataFrame.new(
          c: DaruLite::Vector.new(%w[a b a b], type: :category),
          x: DaruLite::Vector.new([1, 2, 3, 4])
        )
      end
      subject { df.uniq(:c) }

      its(:'x.to_a') { is_expected.to eq [1, 2] }
      its(:'c.to_a') { is_expected.to eq %w[a b] }
      its(:'index.to_a') { is_expected.to eq [0, 1] }
    end

    context 'on a frame with a category vector' do
      let(:category) do
        DaruLite::Vector.new(%w[a a b], type: :category, categories: %w[b a z], ordered: true).tap do |vector|
          vector.base_category = 'a'
          vector.coding_scheme = :deviation
        end
      end
      let(:df) { DaruLite::DataFrame.new(c: category, x: DaruLite::Vector.new([1, 1, 2])) }

      it 'keeps the vector a category one, with its categories, order, base category and coding scheme' do
        uniq = df.uniq
        expect(uniq[:c].to_a).to eq %w[a b]
        expect(uniq[:c].type).to eq :category
        expect(uniq[:c].categories).to eq %w[b a z]
        expect(uniq[:c].ordered?).to be true
        expect(uniq[:c].base_category).to eq 'a'
        expect(uniq[:c].coding_scheme).to eq :deviation
        expect(uniq.index.to_a).to eq [0, 2]
      end

      it 'returns a data frame when a single row is left' do
        single = DaruLite::DataFrame.new(c: DaruLite::Vector.new(%w[a a], type: :category)).uniq
        expect(single).to be_a DaruLite::DataFrame
        expect(single[:c].type).to eq :category
        expect(single[:c].to_a).to eq %w[a]
      end
    end
  end

  describe "#filter" do
    let(:df) { DaruLite::DataFrame.new({ a: [1,2,3], b: [2,3,4] }) }

    context 'avis is row' do
      subject { df.filter(:row) { |r| r[:a] % 2 == 0 } }

      it { is_expected.to eq(df.filter_rows { |r| r[:a] % 2 == 0 }) }
    end

    context 'avis is vector' do
      subject { df.filter(:vector) { |v| v[0] == 1 } }

      it { is_expected.to eq(df.filter_vectors { |v| v[0] == 1 }) }
    end

    context 'avis is unknown' do
      subject { df.filter(:kitten) {} }

      it { expect { subject }.to raise_error ArgumentError, /axis/ }
    end
  end


  describe '#reject_values' do
    let(:df) do
      DaruLite::DataFrame.new({
        a: [1,    2,          3,   nil,        Float::NAN, nil, 1,   7],
        b: [:a,  :b,          nil, Float::NAN, nil,        3,   5,   8],
        c: ['a',  Float::NAN, 3,   4,          3,          5,   nil, 7]
      }, index: 11..18)
    end
    before { df.to_category :b }

    context 'remove nils only' do
      subject { df.reject_values nil }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [1, 2, 7] }
      its(:'b.to_a') { is_expected.to eq [:a, :b, 8] }
      its(:'c.to_a') { is_expected.to eq ['a', Float::NAN, 7] }
      its(:'index.to_a') { is_expected.to eq [11, 12, 18] }
    end

    context 'remove Float::NAN only' do
      subject { df.reject_values Float::NAN }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [1, 3, nil, 1, 7] }
      its(:'b.to_a') { is_expected.to eq [:a, nil, 3, 5, 8] }
      its(:'c.to_a') { is_expected.to eq ['a', 3, 5, nil, 7] }
      its(:'index.to_a') { is_expected.to eq [11, 13, 16, 17, 18] }
    end

    context 'remove both nil and Float::NAN' do
      subject { df.reject_values nil, Float::NAN }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [1, 7] }
      its(:'b.to_a') { is_expected.to eq [:a, 8] }
      its(:'c.to_a') { is_expected.to eq ['a', 7] }
      its(:'index.to_a') { is_expected.to eq [11, 18] }
    end

    context 'any other values' do
      subject { df.reject_values 1, 5 }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [2, 3, nil, Float::NAN, 7] }
      its(:'b.to_a') { is_expected.to eq [:b, nil, Float::NAN, nil, 8] }
      its(:'c.to_a') { is_expected.to eq [Float::NAN, 3, 4, 3, 7] }
      its(:'index.to_a') { is_expected.to eq [12, 13, 14, 15, 18] }
    end

    context 'when resultant dataframe has one row' do
      subject { df.reject_values 1, 2, 3, 4, 5, nil, Float::NAN }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [7] }
      its(:'b.to_a') { is_expected.to eq [8] }
      its(:'c.to_a') { is_expected.to eq [7] }
      its(:'index.to_a') { is_expected.to eq [18] }
    end

    context 'when resultant dataframe is empty' do
      subject { df.reject_values 1, 2, 3, 4, 5, 6, 7, nil, Float::NAN }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [] }
      its(:'b.to_a') { is_expected.to eq [] }
      its(:'c.to_a') { is_expected.to eq [] }
      its(:'index.to_a') { is_expected.to eq [] }
    end
  end

  describe "#keep_row_if" do
    let(:index) { [:one, :two, :three, :four, :five] }
    let(:order) { [:a, :b, :c] }
    let(:df)  do
      DaruLite::DataFrame.new({
          b: [10, 12, 20, 23, 30],
          a: [50, 30, 30, 1, 5],
          c: [10, 20, 30, 40, 50]
        },
        order:,
        index:
      )
    end

    context "when no row of a MultiIndex frame is kept" do
      let(:index) { DaruLite::MultiIndex.from_tuples([[:a, :x], [:a, :y], [:b, :x], [:b, :y], [:c, :x]]) }

      before { df.keep_row_if { false } }

      it "leaves an empty MultiIndex that can take new vectors and be inspected" do
        expect(df.index).to be_a(DaruLite::MultiIndex)
        expect(df.index).to be_empty
        expect { df.inspect }.not_to raise_error

        df[:d] = []
        expect(df[:d].to_a).to eq([])
      end
    end

    shared_examples_for '#keep_row_if' do
      before { subject }

      it "keeps row if block evaluates to true" do
        expect(df).to eq(expected_df)
      end

      it 'returns correct index' do
        expect(df.index).to eq(expected_index)
      end

      it "all vectors have the same index" do
        expect(df.map(&:index)).to all(eq(expected_index))
      end
    end

    context "with a category vector" do
      let(:df) do
        DaruLite::DataFrame.new(
          c: DaruLite::Vector.new(%w[a b a], type: :category, categories: %w[b a z]),
          x: DaruLite::Vector.new([1, 2, 3])
        )
      end

      before { df.keep_row_if { |row| row[:x] != 2 } }

      it "removes the rows from it and keeps its categories" do
        expect(df[:c].to_a).to eq %w[a a]
        expect(df[:c].categories).to eq %w[b a z]
        expect(df[:c].index.to_a).to eq [0, 2]
        expect(df.index.to_a).to eq [0, 2]
      end
    end

    context 'a single row is removed' do
      context DaruLite::Index do
        subject { df.keep_row_if { |row| row.name != :four } }

        let(:expected_index) { DaruLite::Index.new([:one, :two, :three, :five]) }
        let(:expected_df) do
          DaruLite::DataFrame.new(
            { b: [10, 12, 20, 30], a: [50, 30, 30, 5], c: [10, 20, 30, 50] },
            order:,
            index: expected_index
          )
        end

        it_behaves_like '#keep_row_if'
      end

      context DaruLite::CategoricalIndex do
        subject { df.keep_row_if { |row| row.name != :a } }

        let (:index) { DaruLite::CategoricalIndex.new([:a, 1, 1, :a, :c]) }
        let(:expected_index) { DaruLite::CategoricalIndex.new([1, 1, :c]) }
        let(:expected_df) do
          DaruLite::DataFrame.new(
            {
              b: [12, 20, 30],
              a: [30, 30, 5],
              c: [20, 30, 50]
            },
            order:,
            index: expected_index
          )
        end

        it_behaves_like '#keep_row_if'
      end

      context DaruLite::MultiIndex do
        subject { df.keep_row_if { |row| !row.name.include?('two') } }

        let(:index) do
          DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :two], [:b, :one], [:b, :two], [:c, :one]])
        end
        let(:expected_index) do
          DaruLite::MultiIndex.from_tuples([[:a, :one], [:b, :one], [:c, :one]])
        end
        let(:expected_df) do
          DaruLite::DataFrame.new(
            {
              b: [10, 20, 30],
              a: [50, 30, 5],
              c: [10, 30, 50]
            },
            order:,
            index: expected_index
          )
        end

        it_behaves_like '#keep_row_if'
      end
    end

    context 'several rows are removed' do
      subject { df.keep_row_if { |row| row[:a] % 10 == 0 } }

      context DaruLite::Index do
        let(:expected_index) { DaruLite::Index.new([:one, :two, :three]) }
        let(:expected_df) do
          DaruLite::DataFrame.new(
            { b: [10, 12, 20], a: [50, 30, 30], c: [10, 20, 30] },
            order:,
            index: expected_index
          )
        end

        it_behaves_like '#keep_row_if'
      end

      context DaruLite::CategoricalIndex do
        let (:index) { DaruLite::CategoricalIndex.new([:a, 1, 1, :a, :c]) }
        let(:expected_index) { DaruLite::CategoricalIndex.new([:a, 1, 1]) }
        let(:expected_df) do
          DaruLite::DataFrame.new(
            { b: [10, 12, 20], a: [50, 30, 30], c: [10, 20, 30] },
            order:,
            index: expected_index
          )
        end

        it_behaves_like '#keep_row_if'
      end

      context DaruLite::MultiIndex do
        let(:index) { DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :two], [:b, :one], [:b, :two], [:c, :one]]) }
        let(:expected_index) do
          DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :two], [:b, :one]])
        end
        let(:expected_df) do
          DaruLite::DataFrame.new(
            { b: [10, 12, 20], a: [50, 30, 30], c: [10, 20, 30] },
            order:,
            index: expected_index
          )
        end

        it_behaves_like '#keep_row_if'
      end
    end

    context 'with a named index and missing values' do
      let(:index) { DaruLite::Index.new(%i[one two three four five], name: 'label') }
      let(:df) do
        DaruLite::DataFrame.new(
          { a: [1, 2, 3, 4, 5], b: ['x', nil, 'z', 'x', nil] }, order: %i[a b], index:, name: 'frame'
        )
      end

      it 'returns the positions of the removed rows' do
        expect(df.keep_row_if { |row| row[:a].odd? }).to eq([1, 3])
      end

      it 'returns an empty array and keeps every row when the block is always true' do
        expect(df.keep_row_if { true }).to eq([])
        expect(df.index.to_a).to eq(%i[one two three four five])
        expect(df.index.name).to eq('label')
      end

      it 'yields every row before removing any' do
        seen = []
        df.keep_row_if { |row| seen << [row.name, row.to_a] && false }

        expect(seen).to eq(
          [[:one, [1, 'x']], [:two, [2, nil]], [:three, [3, 'z']], [:four, [4, 'x']], [:five, [5, nil]]]
        )
      end

      it 'changes the frame and its vectors in place' do
        vector = df[:a]
        df.keep_row_if { |row| row[:a].odd? }

        expect(df[:a]).to equal(vector)
        expect(vector.to_a).to eq([1, 3, 5])
      end

      context 'when some rows are removed' do
        before { df.keep_row_if { |row| row[:a].odd? } }

        it 'keeps the frame name and vector names' do
          expect(df.name).to eq('frame')
          expect(df.vectors.to_a).to eq(%i[a b])
          expect(df.map(&:name)).to eq(%i[a b])
        end

        it 'keeps the index type and name' do
          expect(df.index).to be_a(DaruLite::Index)
          expect(df.index.to_a).to eq(%i[one three five])
          expect(df.index.name).to eq('label')
          expect(df.map(&:index)).to all(eq(df.index))
        end

        it 'keeps the values, missing ones included' do
          expect(df[:a].to_a).to eq([1, 3, 5])
          expect(df[:b].to_a).to eq(['x', 'z', nil])
        end

        it 'leaves a frame that can take a new row' do
          df.add_row([6, 'w'], :six)

          expect(df.index.to_a).to eq(%i[one three five six])
          expect(df[:a].to_a).to eq([1, 3, 5, 6])
        end
      end

      context 'when every row is removed' do
        before { df.keep_row_if { false } }

        it 'leaves an empty frame with the same vectors and index name' do
          expect(df.index.to_a).to eq([])
          expect(df.index.name).to eq('label')
          expect(df.vectors.to_a).to eq(%i[a b])
          expect(df.map(&:to_a)).to eq([[], []])
        end
      end
    end

    context 'with a category vector' do
      let(:df) do
        DaruLite::DataFrame.new({ a: [1, 2, 3, 4, 5] }).tap do |df|
          df[:k] = DaruLite::Vector.new(%w[p q p q r], type: :category, categories: %w[r q p s])
        end
      end

      before { df.keep_row_if { |row| row[:a].odd? } }

      it 'keeps it a category, with all its categories' do
        expect(df[:k]).to be_category
        expect(df[:k].to_a).to eq(%w[p p r])
        expect(df[:k].categories).to eq(%w[r q p s])
        expect(df[:k].index.to_a).to eq([0, 2, 4])
      end
    end

    # context DaruLite::MultiIndex do
    #   subject { df.keep_row_if { |row| row.name != 'No answer' } }

    #   let(:df) do
    #     order = DaruLite::MultiIndex.from_tuples(
    #       [
    #         [:a, :total],
    #         [:a, "Male"],
    #         [:a, "Female"],
    #         [:a, "Prefer not to answer"],
    #         [:a, "No answer"],
    #         [:b, :total],
    #         [:b, "Male"],
    #         [:b, "Female"],
    #         [:b, "Prefer not to answer"],
    #         [:b, "No answer"],
    #         [:c, :total],
    #         [:c, "Male"],
    #         [:c, "Female"],
    #         [:c, "Prefer not to answer"],
    #         [:c, "No answer"]
    #       ]
    #     )
    #     index = [
    #       :base,
    #       "Single Malt Whisky",
    #       "Blended/ Other Whisky",
    #       "Vodka",
    #       "Cognac",
    #       "Brandy",
    #       "Rum",
    #       "Gin",
    #       "Tequila",
    #       "No answer",
    #       "NET"
    #     ]
    #     DaruLite::DataFrame.new(
    #       [
    #         [0.0, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [nil, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [nil, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [nil, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [nil, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [Float::NAN, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [nil, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [nil, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [nil, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [nil, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [0, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [0, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [0, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [0, nil, nil, nil, nil, nil, nil, nil, nil],
    #         [0, nil, nil, nil, nil, nil, nil, nil, nil],
    #       ],
    #       index:,
    #       order:
    #     )
    #   end

    #   it "all vectors have the same index" do
    #     subject
    #     expect(df.map(&:index)).to all(eq(df.index))
    #   end
    # end
  end

  describe "#keep_vector_if" do
    it "keeps vector if block evaluates to true" do
      df.keep_vector_if do |vector|
        vector == DaruLite::Vector.new([1,2,3,4,5], index: [:one, :two, :three, :four, :five])
      end

      expect(df).to eq(DaruLite::DataFrame.new({a: [1,2,3,4,5]}, order: [:a],
        index: [:one, :two, :three, :four, :five]))
    end

    context "with duplicate tuples in a MultiIndex" do
      let(:multi_index_df) do
        DaruLite::DataFrame.new(
          [[1, 4], [2, 5], [3, 6]],
          order: DaruLite::MultiIndex.from_tuples([[:count, 'A'], [:count, 'A'], [:pct, 'B']]),
          index: %w[r1 r2]
        )
      end

      it "keeps the matching vectors without raising on the ambiguous lookup" do
        multi_index_df.keep_vector_if { |_vector, (_metric, label)| label != 'B' }

        expect(multi_index_df.vectors).to be_a(DaruLite::MultiIndex)
        expect(multi_index_df.vectors.to_a).to eq([[:count, 'A'], [:count, 'A']])
      end

      it "keeps the level names" do
        multi_index_df.vectors.name = %w[measure answer]

        multi_index_df.keep_vector_if { |_vector, tuple| tuple.last == 'A' }
        expect(multi_index_df.vectors.name).to eq(%w[measure answer])

        multi_index_df.keep_vector_if { |_vector, _tuple| false }
        expect(multi_index_df.vectors.name).to eq(%w[measure answer])
      end

      it "keeps an empty MultiIndex, with its levels, when no vector is kept" do
        multi_index_df.keep_vector_if { |_vector, _tuple| false }

        expect(multi_index_df.vectors).to be_a(DaruLite::MultiIndex)
        expect(multi_index_df.vectors).to be_empty
        expect(multi_index_df.vectors.levels).to eq([[:count, :pct], ['A', 'B']])
        expect(multi_index_df.ncols).to eq(0)
        expect { multi_index_df.transpose.inspect }.not_to raise_error
      end
    end

    context "with duplicate categories in a CategoricalIndex" do
      let(:categorical_df) do
        DaruLite::DataFrame.new(
          [[1, 4], [2, 5], [3, 6]],
          order: DaruLite::CategoricalIndex.new([:a, :a, :b]),
          index: %w[r1 r2]
        )
      end

      it "keeps the matching vectors and preserves the CategoricalIndex" do
        categorical_df.keep_vector_if { |_vector, category| category == :a }

        expect(categorical_df.vectors).to be_a(DaruLite::CategoricalIndex)
        expect(categorical_df.vectors.to_a).to eq([:a, :a])
        expect(categorical_df.map_vectors(&:to_a)).to eq([[1, 4], [2, 5]])
      end

      it "preserves the CategoricalIndex when no vector is kept" do
        categorical_df.keep_vector_if { |_vector, _category| false }

        expect(categorical_df.vectors).to be_a(DaruLite::CategoricalIndex)
        expect(categorical_df.vectors.to_a).to eq([])
      end
    end
  end

  describe "#filter_vectors" do
    context DaruLite::Index do
      subject { df.filter_vectors { |vector| vector[0] == 1 } }

      let(:df) { DaruLite::DataFrame.new({ a: [1,2,3], b: [2,3,4] }) }

      it "filters vectors" do
        expect(subject).to eq(DaruLite::DataFrame.new({a: [1,2,3]}))
      end
    end
  end

  describe "#filter_rows" do
    context DaruLite::Index do
      subject { df.filter_rows { |r| r[:a] != 2 } }

      let(:df) { DaruLite::DataFrame.new a: 1..3, b: 4..6 }

      it "preserves names of vectors" do
        expect(subject[:a].name).to eq(df[:a].name)
      end

      context "when specified no index" do
        subject { df.filter_rows { |row| row[:a] % 2 == 0 } }

        let(:df) { DaruLite::DataFrame.new({ a: [1,2,3], b: [2,3,4] }) }

        it "filters rows" do
          expect(subject).to eq(DaruLite::DataFrame.new({ a: [2], b: [3] }, order: [:a, :b], index: [1]))
        end
      end

      context "when specified numerical index" do
        subject { df.filter_rows { |row| row[:a] % 2 == 0 } }

        let(:df) { DaruLite::DataFrame.new({ a: [1,2,3], b: [2,3,4] }, index: [1,2,3]) }

        it "filters rows" do
          expect(subject).to eq(DaruLite::DataFrame.new({ a: [2], b: [3] }, order: [:a, :b], index: [2]))
        end
      end
    end

    context DaruLite::MultiIndex do
      subject { df.filter_rows { |row| row[:a].odd? } }

      let(:df) do
        DaruLite::DataFrame.new(
          { a: [1, 2, 3], b: [4, 5, 6] }, index: DaruLite::MultiIndex.from_tuples([[:x, 1], [:x, 2], [:y, 1]])
        )
      end

      it "filters rows" do
        expect([subject[:a].to_a, subject.index.to_a]).to eq([[1, 3], [[:x, 1], [:y, 1]]])
      end
    end

    context DaruLite::CategoricalIndex do
      subject { df.filter_rows { |row| row[:a] > 1 } }

      let(:df) do
        DaruLite::DataFrame.new({ a: [1, 2, 3], b: [4, 5, 6] }, index: DaruLite::CategoricalIndex.new(%w[p q p]))
      end

      it "passes the block one row per position" do
        expect([subject[:a].to_a, subject.index.to_a]).to eq([[2, 3], %w[q p]])
      end
    end
  end

  context "#filter_vector" do
    subject { df.filter_vector(:id) { |c| c[:id] == 2 or c[:id] == 4 } }

    let(:df) do
      DaruLite::DataFrame.new(
        {
          id: DaruLite::Vector.new([1, 2, 3, 4, 5]),
          name: DaruLite::Vector.new(%w(Alex Claude Peter Franz George)),
          age: DaruLite::Vector.new([20, 23, 25, 27, 5]),
          city: DaruLite::Vector.new(['New York', 'London', 'London', 'Paris', 'Tome']),
          a1: DaruLite::Vector.new(['a,b', 'b,c', 'a', nil, 'a,b,c'])
        },
        order: [:id, :name, :age, :city, :a1]
      )
    end

    it "creates new vector with the data of a given field for which block returns true" do
      expect(subject).to eq(DaruLite::Vector.new([2,4]))
    end
  end
end
