shared_examples_for 'an iterable DataFrame' do
  describe "#each_index" do
    it "iterates over index" do
      idxs = []
      ret = df.each_index do |index|
        idxs << index
      end

      expect(idxs).to eq([:one, :two, :three, :four, :five])

      expect(ret).to eq(df)
    end
  end

  describe "#each_vector_with_index" do
    it "iterates over vectors with index" do
      idxs = []
      ret = df.each_vector_with_index do |vector, index|
        idxs << index
        expect(vector.index).to eq(DaruLite::Index.new([:one, :two, :three, :four, :five]))
        expect(vector.class).to eq(DaruLite::Vector)
      end

      expect(idxs).to eq([:a, :b, :c])

      expect(ret).to eq(df)
    end

    it "iterates over vectors of a MultiIndex with duplicate tuples" do
      order = DaruLite::MultiIndex.from_tuples([
        [:weighted_count, 'Wave'], [:weighted_count, 'Wave'],
        [:percentage, 'Wave'], [:percentage, 'Wave']
      ])
      dup_df = DaruLite::DataFrame.new([[1, 2], [3, 4], [5, 6], [7, 8]], order: order, index: %w[Yes No])

      tuples = []
      dup_df.each_vector_with_index do |vector, index|
        tuples << index
        expect(vector).to be_a(DaruLite::Vector)
      end

      expect(tuples).to eq(order.to_a)
    end
  end

  describe "#each_row_with_index" do
    it "iterates over rows with indexes" do
      idxs = []
      ret = df.each_row_with_index do |row, idx|
        idxs << idx
        expect(row.index).to eq(DaruLite::Index.new([:a, :b, :c]))
        expect(row.class).to eq(DaruLite::Vector)
      end

      expect(idxs).to eq([:one, :two, :three, :four, :five])
      expect(ret) .to eq(df)
    end

    context "with a MultiIndex" do
      let(:multi) do
        DaruLite::DataFrame.new(
          { x: [1, 2, 3] }, index: DaruLite::MultiIndex.from_tuples([[:a, 1], [:b, 1], [:a, 2]])
        )
      end

      it "yields each row with its tuple" do
        rows = multi.each_row_with_index.map { |row, idx| [row.to_a, row.name, idx] }

        expect(rows).to eq([[[1], 'a1', [:a, 1]], [[2], 'b1', [:b, 1]], [[3], 'a2', [:a, 2]]])
      end
    end

    context "with labels the index repeats" do
      let(:expected) { [[DaruLite::Vector, [1, 4], 'a'], [DaruLite::Vector, [2, 5], 'b'], [DaruLite::Vector, [3, 6], 'a']] }

      it "yields one row per position of a CategoricalIndex" do
        categorical = DaruLite::DataFrame.new(
          { x: [1, 2, 3], y: [4, 5, 6] }, index: DaruLite::CategoricalIndex.new(%w[a b a])
        )

        rows = categorical.each_row_with_index.map { |row, idx| [row.class, row.to_a, idx] }

        expect(rows).to eq(expected)
      end

      it "yields one row per position of a MultiIndex" do
        repeated = DaruLite::DataFrame.new(
          { x: [1, 2, 3], y: [4, 5, 6] }, index: DaruLite::MultiIndex.from_tuples([['a', 1], ['b', 1], ['a', 1]])
        )

        rows = repeated.each_row_with_index.map { |row, idx| [row.class, row.to_a, idx] }

        expect(rows).to eq(expected.map { |klass, values, label| [klass, values, [label, 1]] })
      end

      it "recodes each row in place" do
        categorical = DaruLite::DataFrame.new(
          { x: [1, 2, 3], y: [4, 5, 6] }, index: DaruLite::CategoricalIndex.new(%w[a b a])
        )

        recoded = categorical.recode_rows { |row| row * 10 }

        expect([recoded[:x].to_a, recoded[:y].to_a, recoded.index.to_a])
          .to eq([[10, 20, 30], [40, 50, 60], %w[a b a]])
      end

      [
        DaruLite::CategoricalIndex.new(%w[a b a]),
        DaruLite::MultiIndex.from_tuples([['a', 1], ['b', 1], ['a', 1]])
      ].each do |index|
        context "on a #{index.class}" do
          let(:repeated) { DaruLite::DataFrame.new({ x: [1, 2, 3], y: [4, 5, 6] }, index: index) }

          it "maps each row in place with #map_rows!" do
            repeated.map_rows! { |row| row + row[:x] }

            expect([repeated[:x].to_a, repeated[:y].to_a, repeated.index.to_a])
              .to eq([[2, 4, 6], [5, 7, 9], index.to_a])
          end

          it "numbers the rows #verify reports by position" do
            failing = ['x > 1', [:y], proc { |row| row[:x] > 1 }]

            expect(repeated.verify(:x, failing)).to eq(['1 [1]: x > 1 (y=4)'])
          end
        end
      end
    end
  end

  describe "#each" do
    it "iterates over rows" do
      ret = df.each(:row) do |row|
        expect(row.index).to eq(DaruLite::Index.new([:a, :b, :c]))
        expect(row.class).to eq(DaruLite::Vector)
      end

      expect(ret).to eq(df)
    end

    it "iterates over all vectors" do
      ret = df.each do |vector|
        expect(vector.index).to eq(DaruLite::Index.new([:one, :two, :three, :four, :five]))
        expect(vector.class).to eq(DaruLite::Vector)
      end

      expect(ret).to eq(df)
    end

    it "returns Enumerable if no block specified" do
      ret = df.each
      expect(ret.is_a?(Enumerator)).to eq(true)
    end

    it "raises on unknown axis" do
      expect { df.each(:kitten) }.to raise_error(ArgumentError, /axis/)
    end
  end

  describe "#collect" do
    before do
      @df = DaruLite::DataFrame.new({
        a: [1,2,3,4,5],
        b: [11,22,33,44,55],
        c: [1,2,3,4,5]
      })
    end

    it "collects calculation over rows and returns a Vector from the results" do
      expect(@df.collect(:row) { |row| (row[:a] + row[:c]) * row[:c] }).to eq(
        DaruLite::Vector.new([2,8,18,32,50])
        )
    end

    it "collects calculation over vectors and returns a Vector from the results" do
      expect(@df.collect { |v| v[0] * v[1] + v[4] }).to eq(
        DaruLite::Vector.new([7,297,7], index: [:a, :b, :c])
        )
    end
  end

  describe "#map" do
    it "iterates over rows and returns an Array" do
      ret = df.map(:row) do |row|
        expect(row.class).to eq(DaruLite::Vector)
        row[:a] * row[:c]
      end

      expect(ret).to eq([11, 44, 99, 176, 275])
      expect(df.vectors.to_a).to eq([:a, :b, :c])
    end

    it "iterates over vectors and returns an Array" do
      ret = df.map do |vector|
        vector.mean
      end
      expect(ret).to eq([3.0, 13.0, 33.0])
    end
  end

  describe "#map!" do
    let(:ans_vector) do
      DaruLite::DataFrame.new(
        {
          b: [21,22,23,24,25],
          a: [11,12,13,14,15],
          c: [21,32,43,54,65]
        },
        order: [:a, :b, :c],
        index: [:one, :two, :three, :four, :five]
      )
    end
    let(:ans_row) do
      DaruLite::DataFrame.new(
        {
          b: [12,13,14,15,16],
          a: [2,3,4,5,6],
          c: [12,23,34,45,56]
        },
        order: [:a, :b, :c],
        index: [:one, :two, :three, :four, :five]
      )
    end

    it "destructively maps over the vectors and changes the DF" do
      df.map! do |vector|
        vector + 10
      end
      expect(df).to eq(ans_vector)
    end

    it "destructively maps over the rows and changes the DF" do
      df.map!(:row) do |row|
        row + 1
      end

      expect(df).to eq(ans_row)
    end

    it "accepts :column as an alias of :vector" do
      df.map!(:column) { |vector| vector + 10 }

      expect(df).to eq(ans_vector)
    end

    it "raises on unknown axis" do
      expect { df.map!(:bogus) { |vector| vector } }.to raise_error(ArgumentError, "Unknown axis bogus")
    end
  end

  describe "#map_vectors_with_index" do
    it "iterates over vectors with index and returns an Array" do
      idx = []
      ret = df.map_vectors_with_index do |vector, index|
        idx << index
        vector.recode { |e| e += 10}
      end

      expect(ret).to eq([
        DaruLite::Vector.new([11,12,13,14,15],index: [:one, :two, :three, :four, :five]),
        DaruLite::Vector.new([21,22,23,24,25],index: [:one, :two, :three, :four, :five]),
        DaruLite::Vector.new([21,32,43,54,65],index: [:one, :two, :three, :four, :five])])
      expect(idx).to eq([:a, :b, :c])
    end
  end

  # FIXME: collect_VECTORS_with_index, but map_VECTOR_with_index -- ??? -- zverok
  # (Not saying about unfortunate difference between them...)
  describe "#collect_vector_with_index" do
    it "iterates over vectors with index and returns an Array" do
      idx = []
      ret = df.collect_vector_with_index do |vector, index|
        idx << index
        vector.sum
      end

      expect(ret).to eq(DaruLite::Vector.new([15, 65, 165], index: [:a, :b, :c]))
      expect(idx).to eq([:a, :b, :c])
    end
  end

  describe "#map_rows_with_index" do
    it "iterates over rows with index and returns an Array" do
      idx = []
      ret = df.map_rows_with_index do |row, index|
        idx << index
        expect(row.class).to eq(DaruLite::Vector)
        row[:a] * row[:c]
      end

      expect(ret).to eq([11, 44, 99, 176, 275])
      expect(idx).to eq([:one, :two, :three, :four, :five])
    end
  end

  describe '#collect_row_with_index' do
    it "iterates over rows with index and returns a Vector" do
      idx = []
      ret = df.collect_row_with_index do |row, index|
        idx << index
        expect(row.class).to eq(DaruLite::Vector)
        row[:a] * row[:c]
      end

      expected = DaruLite::Vector.new([11, 44, 99, 176, 275], index: df.index)
      expect(ret).to eq(expected)
      expect(idx).to eq([:one, :two, :three, :four, :five])
    end
  end

  describe "#recode" do
    let(:ans_vector) do
      DaruLite::DataFrame.new(
        { b: [21,22,23,24,25],
          a: [11,12,13,14,15],
          c: [21,32,43,54,65]
        },
        order: [:a, :b, :c],
        index: [:one, :two, :three, :four, :five]
      )
    end
    let(:ans_rows) do
      DaruLite::DataFrame.new(
        {
          b: [121, 144, 169, 196, 225],
          a: [1,4,9,16,25],
          c: [121, 484, 1089, 1936, 3025]
        },
        order: [:a, :b, :c],
        index: [:one, :two, :three, :four, :five]
      )
    end

    it "maps over the vectors of a DataFrame and returns a DataFrame" do
      ret = df.recode do |vector|
        vector.map! { |e| e += 10}
      end

      expect(ret).to eq(ans_vector)
    end

    it "maps over the rows of a DataFrame and returns a DataFrame" do
      ret = df.recode(:row) do |row|
        expect(row.class).to eq(DaruLite::Vector)
        row.map! { |e| e*e }
      end

      expect(ret).to eq(ans_rows)
    end

  end

  describe '#replace_values' do
    subject do
      DaruLite::DataFrame.new({
        a: [1,    2,          3,   nil,        Float::NAN, nil, 1,   7],
        b: [:a,  :b,          nil, Float::NAN, nil,        3,   5,   8],
        c: ['a',  Float::NAN, 3,   4,          3,          5,   nil, 7]
      })
    end
    before { subject.to_category :b }

    context 'replace nils only' do
      before { subject.replace_values nil, 10 }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [1, 2, 3, 10, Float::NAN, 10, 1, 7] }
      its(:'b.to_a') { is_expected.to eq [:a,  :b, 10, Float::NAN, 10, 3, 5, 8] }
      its(:'c.to_a') { is_expected.to eq ['a', Float::NAN, 3, 4, 3, 5, 10, 7] }
    end

    context 'replace Float::NAN only' do
      before { subject.replace_values Float::NAN, 10 }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [1, 2, 3, nil, 10, nil, 1, 7] }
      its(:'b.to_a') { is_expected.to eq [:a,  :b, nil, 10, nil, 3, 5, 8] }
      its(:'c.to_a') { is_expected.to eq ['a', 10, 3, 4, 3, 5, nil, 7] }
    end

    context 'replace both nil and Float::NAN' do
      before { subject.replace_values [nil, Float::NAN], 10 }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [1, 2, 3, 10, 10, 10, 1, 7] }
      its(:'b.to_a') { is_expected.to eq [:a,  :b, 10, 10, 10, 3, 5, 8] }
      its(:'c.to_a') { is_expected.to eq ['a', 10, 3, 4, 3, 5, 10, 7] }
    end

    context 'replace other values' do
      before { subject.replace_values [1, 5], 10 }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'b.type') { is_expected.to eq :category }
      its(:'a.to_a') { is_expected.to eq [10, 2, 3, nil, Float::NAN, nil, 10, 7] }
      its(:'b.to_a') { is_expected.to eq [:a,  :b, nil, Float::NAN, nil, 3, 10, 8] }
      its(:'c.to_a') { is_expected.to eq ['a', Float::NAN, 3, 4, 3, 10, nil, 7] }
    end
  end


  describe "#verify" do
    def create_test(*args, &proc)
      description = args.shift
      fields = args
      [description, fields, proc]
    end

    let(:df) do
      name = DaruLite::Vector.new %w(r1 r2 r3 r4)
      v1   = DaruLite::Vector.new [1, 2, 3, 4]
      v2   = DaruLite::Vector.new [4, 3, 2, 1]
      v3   = DaruLite::Vector.new [10, 20, 30, 40]
      v4   = DaruLite::Vector.new %w(a b a b)

      DaruLite::DataFrame.new({ v1:, v2:, v3:, v4:, id: name }, order: [:v1, :v2, :v3, :v4, :id])
    end

    it "correctly verifies data as per the block" do
      # Correct
      t1 = create_test('If v4=a, v1 odd') do |r|
        r[:v4] == 'b' or (r[:v4] == 'a' and r[:v1].odd?)
      end
      t2 = create_test('v3=v1*10')  { |r| r[:v3] == r[:v1] * 10 }
      # Fail!
      t3 = create_test("v4='b'") { |r| r[:v4] == 'b' }
      exp1 = ["1 [1]: v4='b'", "3 [3]: v4='b'"]
      exp2 = ["1 [r1]: v4='b'", "3 [r3]: v4='b'"]

      dataf = df.verify(t3, t1, t2)
      expect(dataf).to eq(exp1)
    end

    it "uses additional fields to extend error messages" do
      t = create_test("v4='b'", :v2, :v3) { |r| r[:v4] == 'b' }

      dataf = df.verify(:id, t)
      expect(dataf).to eq(["1 [r1]: v4='b' (v2=4, v3=10)", "3 [r3]: v4='b' (v2=2, v3=30)"])
    end
  end

  describe "#merge" do
    it "merges one dataframe with another" do
      a = DaruLite::Vector.new [1, 2, 3]
      b = DaruLite::Vector.new [3, 4, 5]
      c = DaruLite::Vector.new [4, 5, 6]
      d = DaruLite::Vector.new [7, 8, 9]
      e = DaruLite::Vector.new [10, 20, 30]
      ds1 = DaruLite::DataFrame.new({ :a => a, :b => b })
      ds2 = DaruLite::DataFrame.new({ :c => c, :d => d })
      exp = DaruLite::DataFrame.new({ :a => a, :b => b, :c => c, :d => d })

      expect(ds1.merge(ds2)).to eq(exp)
      expect(ds2.merge(ds1)).to eq(
        DaruLite::DataFrame.new({c: c, d: d, a: a, b: b}, order: [:c, :d, :a, :b]))

      ds3 = DaruLite::DataFrame.new({ :a => e })
      exp = DaruLite::DataFrame.new({ :a_1 => a, :a_2 => e, :b => b },
        order: [:a_1, :b, :a_2])

      expect(ds1.merge(ds3)).to eq(exp)
    end

    it "recodes a repeated name to one that is not already in use" do
      df1 = DaruLite::DataFrame.new({ a: [1, 2], a_1: [3, 4] }, order: [:a, :a_1])
      df2 = DaruLite::DataFrame.new({ a: [5, 6] })
      merged = df1.merge(df2)

      expect(merged.vectors.to_a).to eq [:a_2, :a_1, :a_3]
      expect(merged.map(&:to_a)).to eq [[1, 2], [3, 4], [5, 6]]
    end

    context "preserves type of vector names" do
      let(:df1) { DaruLite::DataFrame.new({'a'=> [1, 2, 3]}) }
      let(:df2) { DaruLite::DataFrame.new({:b=> [4, 5, 6]}) }
      subject { df1.merge df2 }

      it { is_expected.to be_a DaruLite::DataFrame }
      it { expect(subject['a'].to_a).to eq [1, 2, 3] }
      it { expect(subject[:b].to_a).to eq [4, 5, 6] }
    end

    context "preserves indices for dataframes with same index" do
      let(:index) { ['one','two','three'] }
      let(:df1) { DaruLite::DataFrame.new({ 'a' => [1, 2, 3], 'b' => [3, 4, 5] }, index: index) }
      let(:df2) { DaruLite::DataFrame.new({ 'c' => [4, 5, 6], 'd' => [7, 8, 9] }, index: index) }
      subject { df1.merge df2 }

      its(:index) { is_expected.to eq DaruLite::Index.new(index) }
    end

    context "with category vectors" do
      let(:left_category) do
        DaruLite::Vector.new(%w[x y x], type: :category, categories: %w[z y x], index: left_index).tap do |vector|
          vector.base_category = 'y'
          vector.coding_scheme = :deviation
        end
      end
      let(:right_category) do
        DaruLite::Vector.new(%w[low high low], type: :category, categories: %w[low mid high], ordered: true,
                                                     index: right_index)
      end
      let(:left_index) { nil }
      let(:right_index) { nil }
      let(:df1) { DaruLite::DataFrame.new({ k: left_category, a: DaruLite::Vector.new([1, 2, 3]) }, order: [:k, :a]) }
      let(:df2) { DaruLite::DataFrame.new({ a: DaruLite::Vector.new([4, 5, 6]), r: right_category }, order: [:a, :r]) }
      subject { df1.merge df2 }

      it "keeps a category vector of the left dataframe with its categories, unused ones included, in order" do
        expect(subject[:k]).to be_category
        expect(subject[:k].to_a).to eq %w[x y x]
        expect(subject[:k].categories).to eq %w[z y x]
        expect(subject[:k].ordered?).to be false
      end

      it "keeps the base category and the coding scheme" do
        expect(subject[:k].base_category).to eq 'y'
        expect(subject[:k].coding_scheme).to eq :deviation
      end

      it "keeps an ordered category vector of the right dataframe" do
        expect(subject[:r]).to be_category
        expect(subject[:r].to_a).to eq %w[low high low]
        expect(subject[:r].categories).to eq %w[low mid high]
        expect(subject[:r].ordered?).to be true
        expect(subject[:r].max).to eq 'high'
      end

      it "names each vector after its recoded field" do
        expect(subject.vectors.to_a).to eq [:k, :a_1, :a_2, :r]
        expect(subject.map(&:name)).to eq [:k, :a_1, :a_2, :r]
      end

      it "leaves the vectors of the merged dataframes untouched" do
        subject[:k].add_category 'w'
        expect(df1[:k].categories).to eq %w[z y x]
        expect(df1[:k].name).to eq :k
        expect(df2[:a].name).to eq :a
      end

      context "when a category vector collides with another vector name" do
        let(:df2) { DaruLite::DataFrame.new({ k: right_category }) }

        it "keeps both category vectors under their recoded names" do
          expect(subject.vectors.to_a).to eq [:k_1, :a, :k_2]
          expect(subject[:k_1]).to be_category
          expect(subject[:k_1].categories).to eq %w[z y x]
          expect(subject[:k_2]).to be_category
          expect(subject[:k_2].categories).to eq %w[low mid high]
          expect(subject[:k_2].ordered?).to be true
        end
      end

      context "when the dataframes have different indexes" do
        let(:left_index) { %w[a b c] }
        let(:right_index) { %w[c b a] }
        let(:df1) { DaruLite::DataFrame.new({ k: left_category }) }
        let(:df2) { DaruLite::DataFrame.new({ r: right_category }) }

        it "pairs rows by position and keeps the category vectors" do
          expect(subject.index.to_a).to eq [0, 1, 2]
          expect(subject[:k].to_a).to eq %w[x y x]
          expect(subject[:r].to_a).to eq %w[low high low]
          expect(subject[:k]).to be_category
          expect(subject[:r]).to be_category
          expect(subject.row[0].to_a).to eq %w[x low]
        end
      end

      context "when the dataframes share their index" do
        let(:left_index) { %w[a b c] }
        let(:right_index) { %w[a b c] }
        let(:df1) { DaruLite::DataFrame.new({ k: left_category }) }
        let(:df2) { DaruLite::DataFrame.new({ r: right_category }) }

        it "keeps the index and the category vectors" do
          expect(subject.index).to eq DaruLite::Index.new(%w[a b c])
          expect(subject[:k].index).to eq DaruLite::Index.new(%w[a b c])
          expect(subject[:k]).to be_category
          expect(subject[:r]).to be_category
        end
      end
    end
  end

  describe "#one_to_many" do
    subject { df.one_to_many(['id'], 'car_%v%n') }

    let(:df) do
      DaruLite::DataFrame.rows(
        [
          ['1', 'george', 'red', 10, 'blue', 20, nil, nil],
          ['2', 'fred', 'green', 15, 'orange', 30, 'white', 20],
          ['3', 'alfred', nil, nil, nil, nil, nil, nil]
        ],
        order: [
          'id', 'name', 'car_color1', 'car_value1', 'car_color2',
          'car_value2', 'car_color3', 'car_value3'
        ]
      )
    end
    let(:df_expected) do
      ids     = DaruLite::Vector.new %w(1 1 2 2 2)
      colors  = DaruLite::Vector.new %w(red blue green orange white)
      values  = DaruLite::Vector.new [10, 20, 15, 30, 20]
      col_ids = DaruLite::Vector.new [1, 2, 1, 2, 3]

      DaruLite::DataFrame.new(
        {
          'id' => ids, '_col_id' => col_ids, 'color' => colors, 'value' => values
        },
        order: ['id', '_col_id', 'color', 'value']
      )
    end

    it { is_expected.to eq(df_expected) }

    it 'numbers the rows from 0 and leaves the receiver as it was' do
      expect(subject.index).to eq(DaruLite::Index.new(5))
      expect(subject.index.name).to be_nil
      expect(df.size).to eq(3)
    end

    it 'names the vectors after the parent fields, _col_id and the pattern variables' do
      expect(subject.vectors).to eq(DaruLite::Index.new(['id', '_col_id', 'color', 'value']))
      expect(subject.map(&:name)).to eq(['id', '_col_id', 'color', 'value'])
      expect(subject.map(&:type)).to eq(%i[object numeric object numeric])
    end

    context 'with several parent fields' do
      subject { df.one_to_many(['id', 'name'], 'car_%v%n') }

      its(:'vectors.to_a') { is_expected.to eq(['id', 'name', '_col_id', 'color', 'value']) }
      it { expect(subject['name'].to_a).to eq(['george', 'george', 'fred', 'fred', 'fred']) }
    end

    context 'when a generated row has one missing value' do
      let(:df) do
        DaruLite::DataFrame.new(
          { 'id' => [1, 2], 'x_a1' => [nil, nil], 'x_b1' => [false, nil], 'x_a2' => [3, nil], 'x_b2' => [nil, nil] },
          order: ['id', 'x_a1', 'x_b1', 'x_a2', 'x_b2']
        )
      end

      subject { df.one_to_many(['id'], 'x_%v%n') }

      it 'keeps it, and skips only the rows whose values are all missing' do
        expect(subject.to_a[0]).to eq(
          [{ 'id' => 1, '_col_id' => 1, 'a' => nil, 'b' => false }, { 'id' => 1, '_col_id' => 2, 'a' => 3, 'b' => nil }]
        )
      end
    end

    context 'when no row is generated' do
      subject { df.row_at(2..2).one_to_many(['id'], 'car_%v%n') }

      its(:size) { is_expected.to eq(0) }
      its(:'vectors.to_a') { is_expected.to eq(['id', '_col_id', 'color', 'value']) }
    end
  end
end
