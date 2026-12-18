shared_examples_for 'a fetchable DataFrame' do
  describe "#[]" do
    context DaruLite::Index do
      let(:df) do
        DaruLite::DataFrame.new(
          {
            b: [11,12,13,14,15],
            a: [1,2,3,4,5],
            c: [11,22,33,44,55]
          },
          order: [:a, :b, :c],
          index: [:one, :two, :three, :four, :five]
        )
      end

      it "returns a Vector" do
        expect(df[:a]).to eq(DaruLite::Vector.new([1,2,3,4,5], name: :a, index: [:one, :two, :three, :four, :five]))
      end

      it "returns a Vector by default" do
        expect(df[:a]).to eq(DaruLite::Vector.new([1,2,3,4,5], name: :a,
          index: [:one, :two, :three, :four, :five]))
      end

      it "returns a DataFrame" do
        temp = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5]},
          order: [:a, :b], index: [:one, :two, :three, :four, :five])

        expect(df[:a, :b]).to eq(temp)
      end

      it "accesses vector with Integer index" do
        expect(df[0]).to eq(DaruLite::Vector.new([1,2,3,4,5], name: :a, index: [:one, :two, :three, :four, :five]))
      end

      it "returns a subset of DataFrame when specified range" do
        subset = df[:b..:c]
        expect(subset).to eq(DaruLite::DataFrame.new({
          b: [11,12,13,14,15],
          c: [11,22,33,44,55]
          }, index: [:one, :two, :three, :four, :five]))
      end

      it "raises for a range bound that is not a vector name of an unsorted order" do
        unsorted = DaruLite::DataFrame.new({ a: [1], c: [2], b: [3] }, order: [:a, :c, :b])

        expect { unsorted[:c..:foo] }.to raise_error(IndexError, /:foo/)
      end

      it 'accepts axis parameter as a last argument' do
        expect(df[:a, :vector]).to eq df[:a]
        expect(df[:one, :row]).to eq DaruLite::Vector.new([1, 11, 11], name: :one, index: [:a, :b, :c])
      end

      it 'names extracted vectors after their column key, not the source vector name' do
        idx = [:one, :two, :three]
        df_from_vectors = DaruLite::DataFrame.new(
          {
            a: DaruLite::Vector.new([1, 2, 3], name: :a,     index: idx),
            b: DaruLite::Vector.new([4, 5, 6], name: :wrong, index: idx),
            c: DaruLite::Vector.new([7, 8, 9],               index: idx)
          }
        )

        expect(df_from_vectors[:a].name).to eq(:a)
        expect(df_from_vectors[:b].name).to eq(:b)
        expect(df_from_vectors[:c].name).to eq(:c)
      end
    end

    context DaruLite::MultiIndex do
      it "accesses vector with an integer index" do
        expect(df_mi[0]).to eq(
          DaruLite::Vector.new(vector_arry1, index: multi_index))
      end

      it "returns a vector when specifying full tuple" do
        expect(df_mi[:a, :one, :bar]).to eq(
          DaruLite::Vector.new(vector_arry1, index: multi_index))
      end

      it "returns a vector when specifying last tuple part as an array" do
        expect(df_mi[:a, :one, [:bar]]).to eq(
          DaruLite::Vector.new(vector_arry1, index: multi_index))
      end

      it "returns DataFrame when specified first layer of MultiIndex" do
        sub_order = DaruLite::MultiIndex.from_tuples([
          [:one, :bar],
          [:two, :baz]
          ])
        expect(df_mi[:a]).to eq(
          DaruLite::DataFrame.new([vector_arry1, vector_arry2], index: multi_index, order: sub_order)
        )
      end

      it "raises IndexError for a tuple whose first values never go together" do
        frame = DaruLite::DataFrame.new(
          [[1, 2], [3, 4], [5, 6]],
          order: DaruLite::MultiIndex.from_tuples([[:a, :one, :bar], [:b, :two, :bar], [:b, :two, :baz]])
        )

        expect { frame[:a, :two, :bar] }.to raise_error(IndexError)
      end

      it "returns a Vector if the last level of MultiIndex is tracked" do
        expect(df_mi[:a, :one, :bar]).to eq(
          DaruLite::Vector.new(vector_arry1, index: multi_index)
        )
      end
    end

    context "with duplicate tuples in a MultiIndex" do
      let(:dup_df) do
        DaruLite::DataFrame.new(
          [[1, 2], [3, 4], [5, 6], [7, 8]],
          order: DaruLite::MultiIndex.from_tuples([
            [:weighted_count, 'Wave'], [:weighted_count, 'Wave'],
            [:percentage, 'Wave'], [:percentage, 'Wave']
          ]),
          index: %w[Yes No]
        )
      end

      it "returns a DataFrame with all matching columns for a partial key" do
        result = dup_df[:weighted_count]

        expect(result).to be_a(DaruLite::DataFrame)
        expect(result.ncols).to eq(2)
        expect(result.map_vectors(&:to_a)).to eq([[1, 2], [3, 4]])
        expect(result.index).to eq(dup_df.index)
      end

      it "returns a DataFrame with all matching columns for a duplicate full tuple" do
        result = dup_df[:weighted_count, 'Wave']

        expect(result).to be_a(DaruLite::DataFrame)
        expect(result.map_vectors(&:to_a)).to eq([[1, 2], [3, 4]])
      end
    end

    context "with a CategoricalIndex that repeats a label" do
      let(:cat_df) do
        DaruLite::DataFrame.new([[1, 2], [3, 4], [5, 6]], order: DaruLite::CategoricalIndex.new([:a, :b, :a]))
      end

      it "returns every column of the label, named after it" do
        result = cat_df[:a]

        expect(result.vectors).to eq(DaruLite::CategoricalIndex.new([:a, :a]))
        expect(result.map_vectors(&:to_a)).to eq([[1, 2], [5, 6]])
      end

      it "returns every column of each label when given several" do
        result = cat_df[:a, :b]

        expect(result.vectors).to eq(DaruLite::CategoricalIndex.new([:a, :a, :b]))
        expect(result.map_vectors(&:to_a)).to eq([[1, 2], [5, 6], [3, 4]])
      end

      it "selects a positional range by position, not by the labels it holds" do
        result = cat_df[0..1]

        expect(result.vectors).to eq(DaruLite::CategoricalIndex.new([:a, :b]))
        expect(result.map_vectors(&:to_a)).to eq([[1, 2], [3, 4]])
      end
    end

    context "with a duplicated MultiIndex tuple and a positional range" do
      let(:mi_df) do
        DaruLite::DataFrame.new(
          [[1, 2], [3, 4], [5, 6]], order: DaruLite::MultiIndex.from_tuples([[:p, :a], [:p, :b], [:p, :a]])
        )
      end

      it "selects the columns in the range only" do
        result = mi_df[0..1]

        expect(result.vectors.to_a).to eq([[:p, :a], [:p, :b]])
        expect(result.map_vectors(&:to_a)).to eq([[1, 2], [3, 4]])
      end
    end

    context "when a name is repeated on a plain Index" do
      let(:df) { DaruLite::DataFrame.new([[1, 2], [3, 4]], order: [:a, :b]) }

      it "returns its column once" do
        result = df[:a, :a]

        expect(result.vectors.to_a).to eq([:a])
        expect(result.map_vectors(&:to_a)).to eq([[1, 2]])
      end
    end
  end

  describe "#at" do
    context DaruLite::Index do
      let(:idx) { DaruLite::Index.new [:a, :b, :c] }
      let(:df) do
        DaruLite::DataFrame.new({
          1 => 1..3,
          a: 'a'..'c',
          b: 11..13
        }, index: idx)
      end

      context "single position" do
        subject { df.at 1 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 3 }
        its(:to_a) { is_expected.to eq ['a', 'b', 'c'] }
        its(:index) { is_expected.to eq idx }
      end

      context "multiple positions" do
        subject { df.at 0, 2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 2] }
        its(:index) { is_expected.to eq idx }
        it { expect(df[1].to_a).to eq [1, 2, 3] }
        its(:'b.to_a') { is_expected.to eq [11, 12, 13] }
      end

      context "single invalid position" do
        it { expect { df. at 3 }.to raise_error IndexError }
      end

      context "multiple invalid positions" do
        it { expect { df.at 2, 3 }.to raise_error IndexError }
      end

      context "range" do
        subject { df.at 0..1 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 2] }
        its(:index) { is_expected.to eq idx }
        it { expect(df[1].to_a).to eq [1, 2, 3] }
        its(:'a.to_a') { is_expected.to eq ['a', 'b', 'c'] }
      end

      context "range with negative end" do
        subject { df.at 0..-2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 2] }
        its(:index) { is_expected.to eq idx }
        it { expect(df[1].to_a).to eq [1, 2, 3] }
        its(:'a.to_a') { is_expected.to eq ['a', 'b', 'c'] }
      end

      context "range with single element" do
        subject { df.at 1..1 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 1] }
        its(:index) { is_expected.to eq idx }
        its(:'a.to_a') { is_expected.to eq ['a', 'b', 'c'] }
      end

      context "negative position before the start" do
        it { expect { df.at(-4) }.to raise_error IndexError, '-4 is not a valid position.' }
      end

      context "negative positions before the start" do
        it { expect { df.at(0, -4) }.to raise_error IndexError, '-4 is not a valid position.' }
      end

      context "range past the end" do
        subject { df.at 1..9 }

        its(:'vectors.to_a') { is_expected.to eq [:a, :b] }
        its(:index) { is_expected.to eq idx }
      end

      context "range starting past the end" do
        subject { df.at 5..9 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 0] }
        its(:index) { is_expected.to eq idx }
      end

      context "unknown position type" do
        it { expect { df.at :a }.to raise_error ArgumentError, 'Unknown position type.' }
      end

      context "range starting before the start" do
        subject { df.at(-5..0) }

        its(:'vectors.to_a') { is_expected.to eq [1] }
      end

      context "repeated position" do
        it { expect { df.at(0, -3) }.to raise_error ArgumentError, /position 0 is given more than once/ }
      end
    end

    context DaruLite::MultiIndex do
      let (:idx) do
        DaruLite::MultiIndex.from_tuples [
          [:a,:one,:bar],
          [:a,:one,:baz],
          [:b,:two,:bar],
        ]
      end
      let(:df) do
        DaruLite::DataFrame.new({
          1 => 1..3,
          a: 'a'..'c',
          b: 11..13
        }, index: idx)
      end

      context "single position" do
        subject { df.at 1 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 3 }
        its(:to_a) { is_expected.to eq ['a', 'b', 'c'] }
        its(:index) { is_expected.to eq idx }
      end

      context "multiple positions" do
        subject { df.at 0, 2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 2] }
        its(:index) { is_expected.to eq idx }
        it { expect(df[1].to_a).to eq [1, 2, 3] }
        its(:'b.to_a') { is_expected.to eq [11, 12, 13] }
      end

      context "single invalid position" do
        it { expect { df. at 3 }.to raise_error IndexError }
      end

      context "multiple invalid positions" do
        it { expect { df.at 2, 3 }.to raise_error IndexError }
      end

      context "range" do
        subject { df.at 0..1 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 2] }
        its(:index) { is_expected.to eq idx }
        it { expect(df[1].to_a).to eq [1, 2, 3] }
        its(:'a.to_a') { is_expected.to eq ['a', 'b', 'c'] }
      end

      context "range with negative end" do
        subject { df.at 0..-2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 2] }
        its(:index) { is_expected.to eq idx }
        it { expect(df[1].to_a).to eq [1, 2, 3] }
        its(:'a.to_a') { is_expected.to eq ['a', 'b', 'c'] }
      end

      context "range with single element" do
        subject { df.at 1..1 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 1] }
        its(:index) { is_expected.to eq idx }
        its(:'a.to_a') { is_expected.to eq ['a', 'b', 'c'] }
      end
    end

    context DaruLite::CategoricalIndex do
      let (:idx) { DaruLite::CategoricalIndex.new [:a, 1, 1] }
      let(:df) do
        DaruLite::DataFrame.new({
          1 => 1..3,
          a: 'a'..'c',
          b: 11..13
        }, index: idx)
      end

      context "single position" do
        subject { df.at 1 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 3 }
        its(:to_a) { is_expected.to eq ['a', 'b', 'c'] }
        its(:index) { is_expected.to eq idx }
      end

      context "multiple positions" do
        subject { df.at 0, 2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 2] }
        its(:index) { is_expected.to eq idx }
        it { expect(df[1].to_a).to eq [1, 2, 3] }
        its(:'b.to_a') { is_expected.to eq [11, 12, 13] }
      end

      context "single invalid position" do
        it { expect { df. at 3 }.to raise_error IndexError }
      end

      context "multiple invalid positions" do
        it { expect { df.at 2, 3 }.to raise_error IndexError }
      end

      context "range" do
        subject { df.at 0..1 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 2] }
        its(:index) { is_expected.to eq idx }
        it { expect(df[1].to_a).to eq [1, 2, 3] }
        its(:'a.to_a') { is_expected.to eq ['a', 'b', 'c'] }
      end

      context "range with negative index" do
        subject { df.at 0..-2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 2] }
        its(:index) { is_expected.to eq idx }
        it { expect(df[1].to_a).to eq [1, 2, 3] }
        its(:'a.to_a') { is_expected.to eq ['a', 'b', 'c'] }
      end

      context "range with single element" do
        subject { df.at 1..1 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:shape) { is_expected.to eq [3, 1] }
        its(:index) { is_expected.to eq idx }
        its(:'a.to_a') { is_expected.to eq ['a', 'b', 'c'] }
      end
    end
  end

  describe "#row_at" do
    let(:df) do
      DaruLite::DataFrame.new(
        {
          a: [1, 2, 3],
          b: DaruLite::Vector.new(%w[x y x], type: :category),
          c: [nil, 22, 33]
        },
        order: %i[a b c],
        index: %i[r1 r2 r3]
      )
    end

    context "single position" do
      subject { df.row_at(1) }

      it { is_expected.to eq DaruLite::Vector.new([2, 'y', 22], index: %i[a b c]) }
      its(:name) { is_expected.to eq :r2 }
    end

    context "single position on a category vector" do
      subject { df.row_at(2)[:b] }

      it { is_expected.to eq 'x' }
    end

    context "single negative position" do
      subject { df.row_at(-1) }

      it { is_expected.to eq DaruLite::Vector.new([3, 'x', 33], index: %i[a b c]) }
    end

    context "single invalid position" do
      it { expect { df.row_at(3) }.to raise_error IndexError }
    end

    context "negative position before the start" do
      it { expect { df.row_at(-4) }.to raise_error IndexError, '-4 is not a valid position.' }
    end

    context "negative positions before the start" do
      it { expect { df.row_at(0, -4) }.to raise_error IndexError, '-4 is not a valid position.' }
    end

    context "range past the end" do
      subject { df.row_at(1..9) }

      its(:'index.to_a') { is_expected.to eq %i[r2 r3] }
      its(:'a.to_a') { is_expected.to eq [2, 3] }
      its(:'b.to_a') { is_expected.to eq %w[y x] }
    end

    context "range starting past the end" do
      subject { df.row_at(5..9) }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:shape) { is_expected.to eq [0, 3] }
      its(:'vectors.to_a') { is_expected.to eq %i[a b c] }
    end

    context "unknown position type" do
      it { expect { df.row_at(:r1) }.to raise_error ArgumentError, 'Unknown position type.' }
    end

    context "with a named index" do
      before { df.index.name = :rows }

      it { expect(df.row_at(0, 1).index.name).to eq :rows }
    end

    context "range starting before the start" do
      subject { df.row_at(-5..0) }

      its(:'index.to_a') { is_expected.to eq %i[r1] }
    end

    context "repeated position" do
      it { expect { df.row_at(0, -3) }.to raise_error ArgumentError, /position 0 is given more than once/ }
    end

    context "several positions" do
      subject { df.row_at(0, 2) }

      it "gives every column the frame's row index" do
        subject.each_vector { |vector| expect(vector.index).to equal(subject.index) }
      end
    end

    context "row accessed by label" do
      subject { df.row[:r1] }

      it { is_expected.to eq DaruLite::Vector.new([1, 'x', nil], index: %i[a b c]) }
    end
  end

  context "#first" do
    it 'works' do
      expect(df.first(2)).to eq(
        DaruLite::DataFrame.new({b: [11,12], a: [1,2], c: [11,22]},
        order: [:a, :b, :c],
        index: [:one, :two]))
    end

    it 'works with too large values' do
      expect(df.first(200)).to eq(df)
    end

    it 'has synonym' do
      expect(df.first(2)).to eq(df.head(2))
    end

    it 'takes no row for zero' do
      expect(df.head(0).shape).to eq [0, 3]
    end

    it 'takes all but the last rows for a negative value' do
      expect(df.head(-3).index.to_a).to eq %i[one two]
    end
  end

  context "#last" do
    it 'works' do
      expect(df.last(2)).to eq(
        DaruLite::DataFrame.new({b: [14,15], a: [4,5], c: [44,55]},
        order: [:a, :b, :c],
        index: [:four, :five]))
    end

    it 'works with too large values' do
      expect(df.last(200)).to eq(df)
    end

    it 'has synonym' do
      expect(df.last(2)).to eq(df.tail(2))
    end

    it 'takes no row for zero' do
      expect(df.tail(0).shape).to eq [0, 3]
    end

    it 'takes all but the first rows for a negative value' do
      expect(df.tail(-3).index.to_a).to eq %i[four five]
    end
  end

  context '#access_row_tuples_by_indexs' do
    let(:df) {
      DaruLite::DataFrame.new({col: [:a, :b, :c, :d, :e], num: [52,12,07,17,01]}) }
    let(:df_idx) {
      DaruLite::DataFrame.new({a: [52, 12, 07], b: [1, 2, 3]}, index: [:one, :two, :three])
    }
    let (:mi_idx) do
      DaruLite::MultiIndex.from_tuples [
        [:a,:one,:bar],
        [:a,:one,:baz],
        [:b,:two,:bar],
        [:a,:two,:baz],
      ]
    end
    let (:df_mi) do
      DaruLite::DataFrame.new({
        a: 1..4,
        b: 'a'..'d'
      }, index: mi_idx )
    end
    context 'when no index is given' do
      it 'returns empty Array' do
        expect(df.access_row_tuples_by_indexs()).to eq([])
      end
    end
    context 'when index(s) are given' do
      it 'returns Array of row tuples' do
        expect(df.access_row_tuples_by_indexs(1)).to eq([[:b, 12]])
        expect(df.access_row_tuples_by_indexs(0,3)).to eq([[:a, 52], [:d, 17]])
      end
    end
    context 'when custom index(s) are given' do
      it 'returns Array of row tuples' do
        expect(df_idx.access_row_tuples_by_indexs(:one,:three)).to eq(
          [[52, 1], [7, 3]]
        )
      end
    end
    context 'when multi index is given' do
      it 'returns Array of row tuples' do
        expect(df_mi.access_row_tuples_by_indexs(:a)).to eq(
          [[1, "a"], [2, "b"], [4, "d"]]
        )
        expect(df_mi.access_row_tuples_by_indexs(:a, :one, :baz)).to eq(
          [[2, "b"]]
        )
      end
    end
  end

  context "#only_numerics" do
    subject { df.only_numerics }

    let(:df) do
      DaruLite::DataFrame.new({a: vector1, b: vector2, c: vector3 }, clone: false)
    end
    let(:vector1) { DaruLite::Vector.new([1,2,3,4,5]) }
    let(:vector2) { DaruLite::Vector.new(%w(one two three four five)) }
    let(:vector3) { DaruLite::Vector.new([11,22,33,44,55]) }

    it "returns a clone of numeric vectors" do
      expect(subject).to eq(
        DaruLite::DataFrame.new({ a: vector1, c: vector3}, clone: false)
      )
      expect(subject[:a].object_id).to_not eq(vector1.object_id)
    end

    context 'clone is false' do
      subject { df.only_numerics(clone: false) }

      it "returns a view of only the numeric vectors" do
        expect(subject).to eq(
          DaruLite::DataFrame.new({ a: vector1, c: vector3 }, clone: false)
        )
        expect(subject[:a].object_id).to eq(vector1.object_id)
      end
    end

    context DaruLite::MultiIndex do
      let(:df) do
        order = DaruLite::MultiIndex.from_tuples(
          [
            [:d, :one, :large],
            [:d, :one, :small],
            [:d, :two, :large],
            [:d, :two, :small],
            [:e, :one, :large],
            [:e, :one, :small],
            [:e, :two, :large],
            [:e, :two, :small]
          ]
        )

        index = DaruLite::MultiIndex.from_tuples(
          [
            [:bar],
            [:foo]
          ]
        )
        DaruLite::DataFrame.new(
          [
            [4.112,2.234],
            %w(a b),
            [6.342,nil],
            [7.2344,3.23214],
            [8.234,4.533],
            [10.342,2.3432],
            [12.0,nil],
            %w(a b)
          ],
          order:,
          index:
        )
      end

      it "returns numeric vectors" do
        vectors = DaruLite::MultiIndex.from_tuples(
          [
            [:d, :one, :large],
            [:d, :two, :large],
            [:d, :two, :small],
            [:e, :one, :large],
            [:e, :one, :small],
            [:e, :two, :large]
          ]
        )
        index = DaruLite::MultiIndex.from_tuples(
          [
            [:bar],
            [:foo]
          ]
        )
        answer = DaruLite::DataFrame.new(
          [
            [4.112,2.234],
            [6.342,nil],
            [7.2344,3.23214],
            [8.234,4.533],
            [10.342,2.3432],
            [12.0,nil],
          ], order: vectors, index: index
        )

        expect(subject).to eq(answer)
      end
    end
  end
end
