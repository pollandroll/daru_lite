require 'data_frame/aggregatable_example'
require 'data_frame/buildable_example'
require 'data_frame/calculatable_example'
require 'data_frame/convertible_example'
require 'data_frame/duplicatable_example'
require 'data_frame/fetchable_example'
require 'data_frame/filterable_example'
require 'data_frame/indexable_example'
require 'data_frame/iterable_example'
require 'data_frame/joinable_example'
require 'data_frame/missable_example'
require 'data_frame/pivotable_example'
require 'data_frame/queryable_example'
require 'data_frame/relabelable_example'
require 'data_frame/setable_example'
require 'data_frame/sortable_example'

describe DaruLite::DataFrame do
  let(:df) do
    DaruLite::DataFrame.new(
      { b: [11,12,13,14,15], a: [1,2,3,4,5], c: [11,22,33,44,55] },
      order: [:a, :b, :c],
      index: [:one, :two, :three, :four, :five]
    )
  end
  let(:df_mi) do
    DaruLite::DataFrame.new(
      [vector_arry1, vector_arry2, vector_arry1, vector_arry2],
      order: order_mi,
      index: multi_index
    )
  end
  let(:vector_arry1) { [11,12,13,14,11,12,13,14,11,12,13,14] }
  let(:vector_arry2) { [1,2,3,4,1,2,3,4,1,2,3,4] }
  let(:multi_index) do
    tuples = [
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
    DaruLite::MultiIndex.from_tuples(tuples)
  end
  let(:order_mi) do
    DaruLite::MultiIndex.from_tuples(
      [
        [:a,:one,:bar],
        [:a,:two,:baz],
        [:b,:two,:foo],
        [:b,:one,:foo]
      ]
    )
  end

  it_behaves_like 'an aggregatable DataFrame'
  it_behaves_like 'a buildable DataFrame'
  it_behaves_like 'a calculatable DataFrame'
  it_behaves_like 'a convertible DataFrame'
  it_behaves_like 'a duplicatable DataFrame'
  it_behaves_like 'a fetchable DataFrame'
  it_behaves_like 'a filterable DataFrame'
  it_behaves_like 'an indexable DataFrame'
  it_behaves_like 'an iterable DataFrame'
  it_behaves_like 'a joinable DataFrame'
  it_behaves_like 'a missable DataFrame'
  it_behaves_like 'a pivotable DataFrame'
  it_behaves_like 'a queryable DataFrame'
  it_behaves_like 'a relabelable DataFrame'
  it_behaves_like 'a setable DataFrame'
  it_behaves_like 'a sortable DataFrame'

  context "#initialize" do
    it "initializes an empty DataFrame with no arguments" do
      df = DaruLite::DataFrame.new
      expect(df.nrows).to eq(0)
      expect(df.ncols).to eq(0)
    end

    context DaruLite::Index do
      it "initializes an empty DataFrame with empty source arg" do
        df = DaruLite::DataFrame.new({}, order: [:a, :b])

        expect(df.vectors).to eq(DaruLite::Index.new [:a, :b])
        expect(df.a.class).to eq(DaruLite::Vector)
        expect(df.a)      .to eq(DaruLite::Vector.new([], name: :a))
      end

      it "initializes from a Hash" do
        df = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5]}, order: [:a, :b],
          index: [:one, :two, :three, :four, :five])

        expect(df.index)  .to eq(DaruLite::Index.new [:one, :two, :three, :four, :five])
        expect(df.vectors).to eq(DaruLite::Index.new [:a, :b])
        expect(df.a.class).to eq(DaruLite::Vector)
        expect(df.a)      .to eq(DaruLite::Vector.new([1,2,3,4,5], name: :a, index: df.index))
      end

      it "initializes from a Hash and preserves default order" do
        df = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5]},
          index: [:one, :two, :three, :four, :five])

        expect(df.vectors).to eq(DaruLite::Index.new [:b, :a])
      end

      it "initializes from a Hash of Vectors" do
        va = DaruLite::Vector.new([1,2,3,4,5], index: [:one, :two, :three, :four, :five])
        vb = DaruLite::Vector.new([11,12,13,14,15], index: [:one, :two, :three, :four, :five])

        df = DaruLite::DataFrame.new({ b: vb, a: va }, order: [:a, :b], index: [:one, :two, :three, :four, :five])

        expect(df.index)  .to eq(DaruLite::Index.new [:one, :two, :three, :four, :five])
        expect(df.vectors).to eq(DaruLite::Index.new [:a, :b])
        expect(df.a.class).to eq(DaruLite::Vector)
        expect(df.a)      .to eq(DaruLite::Vector.new([1,2,3,4,5], name: :a, index: [:one, :two, :three, :four, :five]))
      end

      it "initializes from an Array of Hashes" do
        df = DaruLite::DataFrame.new([{a: 1, b: 11}, {a: false, b: 12}, {a: 3, b: 13},
          {a: 4, b: 14}, {a: 5, b: 15}], order: [:b, :a],
          index: [:one, :two, :three, :four, :five])

        expect(df.index)  .to eq(DaruLite::Index.new [:one, :two, :three, :four, :five])
        expect(df.vectors).to eq(DaruLite::Index.new [:b, :a])
        expect(df.a.class).to eq(DaruLite::Vector)
        expect(df.a)      .to eq(DaruLite::Vector.new([1,false,3,4,5], name: :a, index: [:one, :two, :three, :four, :five]))
      end

      it "initializes from Array of Arrays" do
        df = DaruLite::DataFrame.new([[1]*5, [2]*5, [3]*5], order: [:b, :a, :c])

        expect(df.index)  .to eq(DaruLite::Index.new(5))
        expect(df.vectors).to eq(DaruLite::Index.new([:b, :a, :c]))
        expect(df.a)      .to eq(DaruLite::Vector.new([2]*5))
      end

      it "initializes from Array of Vectors" do
        df = DaruLite::DataFrame.new([DaruLite::Vector.new([1]*5), DaruLite::Vector.new([2]*5),
         DaruLite::Vector.new([3]*5)], order: [:b, :a, :c])

        expect(df.index)  .to eq(DaruLite::Index.new(5))
        expect(df.vectors).to eq(DaruLite::Index.new([:b, :a, :c]))
        expect(df.a)      .to eq(DaruLite::Vector.new([2]*5))
      end

      it "names the reindexed vectors after their order labels when indexes differ" do
        df = DaruLite::DataFrame.new(
          [
            DaruLite::Vector.new([1, 2], index: [:one, :two]),
            DaruLite::Vector.new([3, 4], index: [:two, :three])
          ],
          order: [:b, :a]
        )

        expect(df.data.map(&:name)).to eq([:b, :a])
      end

      it "accepts Index objects for row/col" do
        rows = DaruLite::Index.new [:one, :two, :three, :four, :five]
        cols = DaruLite::Index.new [:a, :b]

        df  = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5]}, order: cols,
          index: rows)

        expect(df.a)      .to eq(DaruLite::Vector.new([1,2,3,4,5], order: [:a], index: rows))
        expect(df.b)      .to eq(DaruLite::Vector.new([11,12,13,14,15], name: :b, index: rows))
        expect(df.index)  .to eq(DaruLite::Index.new [:one, :two, :three, :four, :five])
        expect(df.vectors).to eq(DaruLite::Index.new [:a, :b])
      end

      it "initializes without specifying row/col index" do
        df = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5]})

        expect(df.index)  .to eq(DaruLite::Index.new [0,1,2,3,4])
        expect(df.vectors).to eq(DaruLite::Index.new [:b, :a])
      end

      it "aligns indexes properly" do
        df = DaruLite::DataFrame.new({
            b: DaruLite::Vector.new([11,12,13,14,15], name: :b, index: [:two, :one, :four, :five, :three]),
            a:      DaruLite::Vector.new([1,2,3,4,5], name: :a, index: [:two,:one,:three, :four, :five])
          },
            order: [:a, :b]
          )

        expect(df).to eq(DaruLite::DataFrame.new({
            b: DaruLite::Vector.new([14,13,12,15,11], name: :b, index: [:five, :four, :one, :three, :two]),
            a:      DaruLite::Vector.new([5,4,2,3,1], name: :a, index: [:five, :four, :one, :three, :two])
          }, order: [:a, :b])
        )
      end

      it "adds nil values for missing indexes and aligns by index" do
        df = DaruLite::DataFrame.new({
                 b: DaruLite::Vector.new([11,12,13,14,15], name: :b, index: [:two, :one, :four, :five, :three]),
                 a: DaruLite::Vector.new([1,2,3], name: :a, index: [:two,:one,:three])
               },
               order: [:a, :b]
             )

        expect(df).to eq(DaruLite::DataFrame.new({
            b: DaruLite::Vector.new([14,13,12,15,11], name: :b, index: [:five, :four, :one, :three, :two]),
            a:  DaruLite::Vector.new([nil,nil,2,3,1], name: :a, index: [:five, :four, :one, :three, :two])
          },
          order: [:a, :b])
        )
      end

      context "with a category vector on another index" do
        let(:category) do
          DaruLite::Vector.new(%w[x y z], type: :category, categories: %w[w z y x], ordered: true, index: [2, 1, 0])
        end
        let(:numbers) { DaruLite::Vector.new([1, 2, 3], index: [0, 1, 2]) }
        let(:aligned) do
          { category?: true, to_a: %w[z y x], categories: %w[w z y x], ordered?: true, name: :c }
        end

        it "aligns it by label and keeps it a category vector" do
          expect(DaruLite::DataFrame.new({ a: numbers, c: category })[:c]).to have_attributes(aligned)
        end

        it "aligns it by label and keeps it a category vector when built from an Array of Vectors" do
          expect(DaruLite::DataFrame.new([numbers, category], order: [:a, :c])[:c]).to have_attributes(aligned)
        end

        it "gives nil, which is no category, where the vector has no such label" do
          df = DaruLite::DataFrame.new({ a: DaruLite::Vector.new([1, 2, 3, 4], index: [0, 1, 2, 3]), c: category })

          expect(df[:c]).to have_attributes(category?: true, to_a: ['z', 'y', 'x', nil],
                                            categories: %w[w z y x])
        end
      end

      it "adds nils in first vector when other vectors have many extra indexes" do
        df = DaruLite::DataFrame.new({
            b: DaruLite::Vector.new([11], index: [:one]),
            a: DaruLite::Vector.new([1,2,3], index: [:one, :two, :three]),
            c: DaruLite::Vector.new([11,22,33,44,55], index: [:one, :two, :three, :four, :five]),
            d: DaruLite::Vector.new([49,69,89,99,108,44], index: [:one, :two, :three, :four, :five, :six])
          }, order: [:a, :b, :c, :d],
          index: [:one, :two, :three, :four, :five, :six])

        expect(df).to eq(DaruLite::DataFrame.new({
            b: DaruLite::Vector.new([11,nil,nil,nil,nil,nil], index: [:one, :two, :three, :four, :five, :six]),
            a: DaruLite::Vector.new([1,2,3,nil,nil,nil], index: [:one, :two, :three, :four, :five, :six]),
            c: DaruLite::Vector.new([11,22,33,44,55,nil], index: [:one, :two, :three, :four, :five, :six]),
            d: DaruLite::Vector.new([49,69,89,99,108,44], index: [:one, :two, :three, :four, :five, :six])
          }, order: [:a, :b, :c, :d],
          index: [:one, :two, :three, :four, :five, :six])
        )
      end

      it "correctly matches the supplied DataFrame index with the individual vector indexes" do
        df = DaruLite::DataFrame.new({
            b: DaruLite::Vector.new([11,12,13], index: [:one, :bleh, :blah]),
            a: DaruLite::Vector.new([1,2,3,4,5], index: [:one, :two, :booh, :baah, :three]),
            c: DaruLite::Vector.new([11,22,33,44,55], index: [0,1,3,:three, :two])
          }, order: [:a, :b, :c], index: [:one, :two, :three])

        expect(df).to eq(DaruLite::DataFrame.new({
            b: DaruLite::Vector.new([11,nil,nil], index: [:one, :two, :three]),
            a: DaruLite::Vector.new([1,2,5], index: [:one, :two, :three]),
            c: DaruLite::Vector.new([nil,55,44], index: [:one, :two, :three]),
          },
          order: [:a, :b, :c], index: [:one, :two, :three]
          )
        )
      end

      it "completes incomplete vectors" do
        df = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5],
          c: [11,22,33,44,55]}, order: [:a, :c])

        expect(df.vectors).to eq(DaruLite::Index.new([:a,:c,:b]))
      end

      it "does not copy vectors when clone: false" do
        a = DaruLite::Vector.new([1,2,3,4,5])
        b = DaruLite::Vector.new([1,2,3,4,5])
        c = DaruLite::Vector.new([1,2,3,4,5])
        df = DaruLite::DataFrame.new({a: a, b: b, c: c}, clone: false)

        expect(df[:a].object_id).to eq(a.object_id)
        expect(df[:b].object_id).to eq(b.object_id)
        expect(df[:c].object_id).to eq(c.object_id)
      end

      # Like pandas, vectors are aligned on the given index by label, nil where they lack a label
      it "aligns vectors that share one index on the given index by label" do
        df = DaruLite::DataFrame.new(
          { a: DaruLite::Vector.new([:x, :y], index: [:p, :q]), b: DaruLite::Vector.new([1, 2], index: [:p, :q]) },
          index: [:q, :r]
        )

        expect(df[:a].index).to eq(DaruLite::Index.new([:q, :r]))
        expect(df[:a].to_a).to eq([:y, nil])
        expect(df[:b][:q]).to eq(2)
      end

      it "aligns a copy of the caller's vectors when clone: false" do
        a = DaruLite::Vector.new([1, 2], index: [:p, :q])
        df = DaruLite::DataFrame.new({ a: a }, index: [:q, :p], clone: false)

        expect(df[:a].to_a).to eq([2, 1])
        expect(a.index).to eq(DaruLite::Index.new([:p, :q]))
      end

      it "aligns vectors given in an Array that share one index" do
        df = DaruLite::DataFrame.new(
          [DaruLite::Vector.new([1, 2], index: [:p, :q]), DaruLite::Vector.new([3, 4], index: [:p, :q])],
          order: [:a, :b], index: [:q, :p]
        )

        expect(df[:b].to_a).to eq([4, 3])
      end

      # Unlike pandas, which would make it all nil
      it "raises for a vector that has none of the labels of the given index" do
        expect { DaruLite::DataFrame.new({ a: DaruLite::Vector.new([1, 2]) }, index: [:p, :q]) }
          .to raise_error(ArgumentError, /None of the labels of the vector :a are in the index/)
        expect { DaruLite::DataFrame.new([DaruLite::Vector.new([1, 2])], order: [:a], index: [:p, :q]) }
          .to raise_error(ArgumentError, /None of the labels/)
      end

      it "gives every copied vector the frame's row index when the vectors' indexes match" do
        a = DaruLite::Vector.new([1, 2, 3], index: %i[x y z])
        b = DaruLite::Vector.new([4, 5, 6], index: %i[x y z])

        [{ a: a, b: b }, [a, b]].each do |source|
          df = DaruLite::DataFrame.new(source)
          df.each_vector { |vector| expect(vector.index).to equal(df.index) }
        end
      end

      it "keeps the index name of each copied vector" do
        a = DaruLite::Vector.new([1, 2, 3], index: DaruLite::Index.new(%i[x y z], name: :rows))
        b = DaruLite::Vector.new([4, 5, 6], index: DaruLite::Index.new(%i[x y z], name: :other))

        [{ a: a, b: b }, [a, b]].each do |source|
          df = DaruLite::DataFrame.new(source, order: %i[a b])
          expect(df[:a].index.name).to eq :rows
          expect(df[:b].index.name).to eq :other
          expect(df[:b].index.relation_hash).to equal df.index.relation_hash
        end
      end

      it "does not rename the caller's vectors when clone: false" do
        v = DaruLite::Vector.new([1, 2, 3], name: :orig)
        DaruLite::DataFrame.new({ col: v }, clone: false)

        expect(v.name).to eq(:orig)
      end

      it "aligns columns with :order when clone: false and hash key order differs" do
        va = DaruLite::Vector.new([1, 2, 3])
        vb = DaruLite::Vector.new([4, 5, 6])
        df = DaruLite::DataFrame.new({ b: vb, a: va }, order: [:a, :b], clone: false)

        expect(df[:a].to_a).to eq([1, 2, 3])
        expect(df[:b].to_a).to eq([4, 5, 6])
        expect(df[:a].object_id).to eq(va.object_id)
        expect(df[:b].object_id).to eq(vb.object_id)
      end

      it "raises a descriptive error when :order names an unknown column" do
        va = DaruLite::Vector.new([1, 2, 3])
        expect {
          DaruLite::DataFrame.new({ a: va }, order: [:a, :b])
        }.to raise_error(ArgumentError, /not present in the source/)
        expect {
          DaruLite::DataFrame.new({ a: va }, order: [:a, :b], clone: false)
        }.to raise_error(ArgumentError, /not present in the source/)
      end

      it "inspects the missing labels in the unknown column error" do
        va = DaruLite::Vector.new([1, 2, 3])
        mi = DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :two]])

        expect {
          DaruLite::DataFrame.new({ [:a, :one] => va }, order: mi)
        }.to raise_error(ArgumentError, ':order includes vectors not present in the source: [:a, :two]')
        expect {
          DaruLite::DataFrame.new({ a: va }, order: [:a, nil, 'a'])
        }.to raise_error(ArgumentError, ':order includes vectors not present in the source: nil, "a"')
      end

      it "names cloned vectors after their MultiIndex column, like the array constructors" do
        mi = DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :two]])
        df = DaruLite::DataFrame.new(
          {
            [:a, :one] => DaruLite::Vector.new([1, 2], name: :wrong),
            [:a, :two] => DaruLite::Vector.new([3, 4])
          },
          order: mi
        )
        from_arrays = DaruLite::DataFrame.new({ [:a, :one] => [1, 2], [:a, :two] => [3, 4] }, order: mi)

        expect(df[:a, :one].name).to eq('aone')
        expect(df[:a, :two].name).to eq('atwo')
        expect(df.map(&:name)).to eq(from_arrays.map(&:name))
      end

      it "names cloned vectors after their column when the source indexes differ" do
        df = DaruLite::DataFrame.new(
          {
            a: DaruLite::Vector.new([1, 2], name: :wrong, index: [:x, :y]),
            b: DaruLite::Vector.new([3, 4], index: [:y, :z])
          }
        )

        expect(df.map(&:name)).to eq([:a, :b])
      end

      it "keeps the names of vectors given as an Array" do
        va = DaruLite::Vector.new([1, 2, 3], name: :x)
        vb = DaruLite::Vector.new([4, 5, 6], name: :y)

        expect(DaruLite::DataFrame.new([va, vb]).map(&:name)).to eq([:x, :y])
        expect(DaruLite::DataFrame.new([va, vb], clone: false).map(&:name)).to eq([:x, :y])
      end

      it "does not relabel the vectors positionally when :order shares no label with the keys" do
        va = DaruLite::Vector.new([1, 2, 3])
        vb = DaruLite::Vector.new([4, 5, 6])
        order = DaruLite::Index.new([:p, :q])

        [true, false].each do |clone|
          expect {
            DaruLite::DataFrame.new({ a: va, b: vb }, order: order, clone: clone)
          }.to raise_error(ArgumentError, ':order includes vectors not present in the source: :p, :q')
        end
      end

      it "raises instead of sharing one vector between duplicate columns when clone: false" do
        mi = DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :one], [:b, :two]])
        source = { [:a, :one] => DaruLite::Vector.new([1, 2, 3]), [:b, :two] => DaruLite::Vector.new([7, 8, 9]) }

        expect {
          DaruLite::DataFrame.new(source, order: mi, clone: false)
        }.to raise_error(ArgumentError, 'clone: false cannot share one vector between duplicate columns: [:a, :one]')
      end

      it "resolves the source vectors through the Hash default proc" do
        source = Hash.new { |hash, key| hash.fetch(key.to_sym) }
        source[:a] = DaruLite::Vector.new([1, 2, 3])
        source[:b] = DaruLite::Vector.new([4, 5, 6])
        df = DaruLite::DataFrame.new(source, order: DaruLite::Index.new(%w[a b]))

        expect(df.vectors.to_a).to eq(%w[a b])
        expect(df['b'].to_a).to eq([4, 5, 6])
      end

      it "computes the column labels once" do
        mi = DaruLite::MultiIndex.from_tuples([[:a, :one], [:a, :two]])
        source = { [:a, :one] => DaruLite::Vector.new([1, 2]), [:a, :two] => DaruLite::Vector.new([3, 4]) }
        expect(mi).to receive(:to_a).once.and_call_original

        DaruLite::DataFrame.new(source, order: mi, clone: false)
      end

      it "allows creation of empty dataframe with only order" do
        df = DaruLite::DataFrame.new({}, order: [:a, :b, :c])
        df[:a] = DaruLite::Vector.new([1,2,3,4,5,6])

        expect(df.size).to eq(6)
        expect(df[:a]).to eq(DaruLite::Vector.new([1,2,3,4,5,6]))
        expect(df[:b]).to eq(DaruLite::Vector.new([nil,nil,nil,nil,nil,nil]))
        expect(df[:c]).to eq(DaruLite::Vector.new([nil,nil,nil,nil,nil,nil]))
      end

      it "allows creation of dataframe without specifying order or index" do
        df = DaruLite::DataFrame.new({})
        df[:a] = DaruLite::Vector.new([1,2,3,4,5])

        expect(df.size)        .to eq(5)
        expect(df.index.to_a)  .to eq([0,1,2,3,4])
        expect(df.vectors.to_a).to eq([:a])
        expect(df[:a])         .to eq(DaruLite::Vector.new([1,2,3,4,5]))
      end

      it "allows creation of dataframe with a default order" do
        arr_of_arrs_df    = DaruLite::DataFrame.new([[1,2,3], [4,5,6], [7,8,9]])
        arr_of_vectors_df = DaruLite::DataFrame.new([DaruLite::Vector.new([1,2,3]), DaruLite::Vector.new([4,5,6]), DaruLite::Vector.new([7,8,9])])

        expect(arr_of_arrs_df.vectors.to_a).to eq([0,1,2])
        expect(arr_of_vectors_df.vectors.to_a).to eq([0,1,2])
      end

      it "raises error for incomplete DataFrame index" do
        expect {
          df = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5],
            c: [11,22,33,44,55]}, order: [:a, :b, :c],
            index: [:one, :two, :three])
        }.to raise_error
      end

      it "raises error for unequal sized vectors/arrays" do
        expect {
          df = DaruLite::DataFrame.new({b: [11,12,13], a: [1,2,3,4,5],
            c: [11,22,33,44,55]}, order: [:a, :b, :c],
            index: [:one, :two, :three])
        }.to raise_error
      end
    end

    context DaruLite::MultiIndex do
      it "creates empty DataFrame" do
        df = DaruLite::DataFrame.new({}, order: order_mi)

        expect(df.vectors).to eq(order_mi)
        expect(df[:a, :one, :bar]).to eq(DaruLite::Vector.new([]))
      end

      it "creates from Hash" do
        df = DaruLite::DataFrame.new({
          [:a,:one,:bar] => vector_arry1,
          [:a,:two,:baz] => vector_arry2,
          [:b,:one,:foo] => vector_arry1,
          [:b,:two,:foo] => vector_arry2
          }, order: order_mi, index: multi_index)

        expect(df.index)               .to eq(multi_index)
        expect(df.vectors)             .to eq(order_mi)
        expect(df[:a,:one,:bar]).to eq(DaruLite::Vector.new(vector_arry1,
          index: multi_index))
      end

      it "creates from Array of Hashes" do
        # TODO
      end

      it "creates from Array of Arrays" do
        df = DaruLite::DataFrame.new([vector_arry1, vector_arry2, vector_arry1,
          vector_arry2], index: multi_index, order: order_mi)

        expect(df.index)  .to eq(multi_index)
        expect(df.vectors).to eq(order_mi)
        expect(df[:a, :one, :bar]).to eq(DaruLite::Vector.new(vector_arry1,
          index: multi_index))
      end

      it "raises error for order MultiIndex of different size than supplied Array" do
        expect {
          df = DaruLite::DataFrame.new([vector_arry1, vector_arry2], order: order_mi,
            index: multi_index)
        }.to raise_error
      end

      it "aligns MultiIndexes properly" do
        pending 'DataFrame.new does not align vectors indexed by differently ordered MultiIndexes'
        mi_a = order_mi
        mi_b = DaruLite::MultiIndex.from_tuples([
          [:b,:one,:foo],
          [:a,:one,:bar],
          [:b,:two,:foo],
          [:a,:one,:baz]
        ])
        mi_sorted = DaruLite::MultiIndex.from_tuples([
          [:a, :one, :bar],
          [:a, :one, :baz],
          [:b, :one, :foo],
          [:b, :two, :foo]
        ])
        order = DaruLite::MultiIndex.from_tuples([
          [:pee, :que],
          [:pee, :poo]
        ])
        a  = DaruLite::Vector.new([1,2,3,4], index: mi_a)
        b  = DaruLite::Vector.new([11,12,13,14], index: mi_b)
        df = DaruLite::DataFrame.new([b,a], order: order)

        expect(df).to eq(DaruLite::DataFrame.new({
          [:pee, :que] => DaruLite::Vector.new([1,2,4,3], index: mi_sorted),
          [:pee, :poo] => DaruLite::Vector.new([12,14,11,13], index: mi_sorted)
          }, order: order_mi))
      end

      it "adds nils in case of missing values" do
        # TODO
      end

      it "matches individual vector indexing with supplied DataFrame index" do
        # TODO
      end
    end
  end

  context '#method_missing' do
    let(:df) { DaruLite::DataFrame.new({
      :a  => [1, 2, 3, 4, 5],
      'b' => [5, 4, 3, 2, 1]
    }, index: 11..15)}

    context 'get vector' do
      context 'by string' do
        subject { df.b }

        it { is_expected.to be_a DaruLite::Vector }
        its(:to_a) { is_expected.to eq [5, 4, 3, 2, 1] }
        its(:'index.to_a') { is_expected.to eq [11, 12, 13, 14, 15] }
      end

      context 'by symbol' do
        subject { df.a }

        it { is_expected.to be_a DaruLite::Vector }
        its(:to_a) { is_expected.to eq [1, 2, 3, 4, 5] }
        its(:'index.to_a') { is_expected.to eq [11, 12, 13, 14, 15] }
      end
    end

    context 'set existing vector' do
      context 'by string' do
        before { df.b = [:a, :b, :c, :d, :e] }
        subject { df }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:'vectors.to_a') { is_expected.to eq [:a, 'b'] }
        its(:'b.to_a') { is_expected.to eq [:a, :b, :c, :d, :e] }
        its(:'index.to_a') { is_expected.to eq [11, 12, 13, 14, 15] }
      end

      context 'by symbol' do
        before { df.a = [:a, :b, :c, :d, :e] }
        subject { df }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:'vectors.to_a') { is_expected.to eq [:a, 'b'] }
        its(:'a.to_a') { is_expected.to eq [:a, :b, :c, :d, :e] }
        its(:'index.to_a') { is_expected.to eq [11, 12, 13, 14, 15] }
      end
    end

    context 'set new vector' do
      before { df.c = [5, 5, 5, 5, 5] }
      subject { df }

      it { is_expected.to be_a DaruLite::DataFrame }
      its(:'vectors.to_a') { is_expected.to eq [:a, 'b', :c] }
      its(:'c.to_a') { is_expected.to eq [5, 5, 5, 5, 5] }
      its(:'index.to_a') { is_expected.to eq [11, 12, 13, 14, 15] }
    end

    context 'reference invalid vector' do
      it { expect { df.d }.to raise_error NoMethodError }
    end
  end

  context "#row.at" do
    context DaruLite::Index do
      let(:idx) { DaruLite::Index.new [1, 0, :c] }
      let(:df) do
        DaruLite::DataFrame.new({
          a: 1..3,
          b: 'a'..'c'
        }, index: idx)
      end

      context "single position" do
        subject { df.row.at 1 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 2 }
        its(:to_a) { is_expected.to eq [2, 'b'] }
        its(:'index.to_a') { is_expected.to eq [:a, :b] }
      end

      context "multiple positions" do
        subject { df.row.at 0, 2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 2 }
        its(:'index.to_a') { is_expected.to eq [1, :c] }
        its(:'a.to_a') { is_expected.to eq [1, 3] }
        its(:'b.to_a') { is_expected.to eq ['a', 'c'] }
      end

      context "invalid position" do
        it { expect { df.row.at 3 }.to raise_error IndexError }
      end

      context "invalid positions" do
        it { expect { df.row.at 2, 3 }.to raise_error IndexError }
      end

      context "range" do
        subject { df.row.at 0..1 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 2 }
        its(:'index.to_a') { is_expected.to eq [1, 0] }
        its(:'a.to_a') { is_expected.to eq [1, 2] }
        its(:'b.to_a') { is_expected.to eq ['a', 'b'] }
      end

      context "range with negative end" do
        subject { df.row.at 0..-2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 2 }
        its(:'index.to_a') { is_expected.to eq [1, 0] }
        its(:'a.to_a') { is_expected.to eq [1, 2] }
        its(:'b.to_a') { is_expected.to eq ['a', 'b'] }
      end

      context "range with single element" do
        subject { df.row.at 0..0 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 1 }
        its(:'index.to_a') { is_expected.to eq [1] }
        its(:'a.to_a') { is_expected.to eq [1] }
        its(:'b.to_a') { is_expected.to eq ['a'] }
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
      let (:df) do
        DaruLite::DataFrame.new({
          a: 1..4,
          b: 'a'..'d'
        }, index: idx )
      end

      context "single position" do
        subject { df.row.at 1 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 2 }
        its(:to_a) { is_expected.to eq [2, 'b'] }
        its(:'index.to_a') { is_expected.to eq [:a, :b] }
      end

      context "multiple positions" do
        subject { df.row.at 0, 2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 2 }
        its(:'index.to_a') { is_expected.to eq [[:a, :one, :bar],
          [:b, :two, :bar]] }
        its(:'a.to_a') { is_expected.to eq [1, 3] }
        its(:'a.index.to_a') { is_expected.to eq [[:a, :one, :bar],
          [:b, :two, :bar]] }
        its(:'b.to_a') { is_expected.to eq ['a', 'c'] }
      end

      context "invalid position" do
        it { expect { df.row.at 4 }.to raise_error IndexError }
      end

      context "invalid positions" do
        it { expect { df.row.at 3, 4 }.to raise_error IndexError }
      end

      context "range" do
        subject { df.row.at 0..1 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 2 }
        its(:'index.to_a') { is_expected.to eq [[:a, :one, :bar],
          [:a, :one, :baz]] }
        its(:'a.to_a') { is_expected.to eq [1, 2] }
        its(:'a.index.to_a') { is_expected.to eq [[:a, :one, :bar],
          [:a, :one, :baz]] }
        its(:'b.to_a') { is_expected.to eq ['a', 'b'] }
      end

      context "range with negative end" do
        subject { df.row.at 0..-3 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 2 }
        its(:'index.to_a') { is_expected.to eq [[:a, :one, :bar],
          [:a, :one, :baz]] }
        its(:'a.to_a') { is_expected.to eq [1, 2] }
        its(:'a.index.to_a') { is_expected.to eq [[:a, :one, :bar],
          [:a, :one, :baz]] }
        its(:'b.to_a') { is_expected.to eq ['a', 'b'] }
      end

      context " range with single element" do
        subject { df.row.at 0..0 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 1 }
        its(:'index.to_a') { is_expected.to eq [[:a, :one, :bar]] }
        its(:'a.to_a') { is_expected.to eq [1] }
        its(:'a.index.to_a') { is_expected.to eq [[:a, :one, :bar]] }
        its(:'b.to_a') { is_expected.to eq ['a'] }
      end
    end

    context DaruLite::CategoricalIndex do
      let (:idx) { DaruLite::CategoricalIndex.new [:a, 1, 1, :a, :c] }
      let (:df)  do
        DaruLite::DataFrame.new({
          a: 1..5,
          b: 'a'..'e'
        }, index: idx )
      end

      context "single positional index" do
        subject { df.row.at 1 }

        it { is_expected.to be_a DaruLite::Vector }
        its(:size) { is_expected.to eq 2 }
        its(:to_a) { is_expected.to eq [2, 'b'] }
        its(:'index.to_a') { is_expected.to eq [:a, :b] }
      end

      context "multiple positional indexes" do
        subject { df.row.at 0, 2 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 2 }
        its(:'index.to_a') { is_expected.to eq [:a, 1] }
        its(:'a.to_a') { is_expected.to eq [1, 3] }
        its(:'a.index.to_a') { is_expected.to eq [:a, 1] }
        its(:'b.to_a') { is_expected.to eq ['a', 'c'] }
        its(:'b.index.to_a') { is_expected.to eq [:a, 1] }
      end

      context "invalid position" do
        it { expect { df.at 5 }.to raise_error IndexError }
      end

      context "invalid positions" do
        it { expect { df.at 4, 5 }.to raise_error IndexError }
      end

      context "range" do
        subject { df.row.at 0..1 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 2 }
        its(:'index.to_a') { is_expected.to eq [:a, 1] }
        its(:'a.to_a') { is_expected.to eq [1, 2] }
        its(:'a.index.to_a') { is_expected.to eq [:a, 1] }
        its(:'b.to_a') { is_expected.to eq ['a', 'b'] }
        its(:'b.index.to_a') { is_expected.to eq [:a, 1] }
      end

      context "range with negative end" do
        subject { df.row.at 0..-4 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 2 }
        its(:'index.to_a') { is_expected.to eq [:a, 1] }
        its(:'a.to_a') { is_expected.to eq [1, 2] }
        its(:'a.index.to_a') { is_expected.to eq [:a, 1] }
        its(:'b.to_a') { is_expected.to eq ['a', 'b'] }
        its(:'b.index.to_a') { is_expected.to eq [:a, 1] }
      end

      context " range with single element" do
        subject { df.row.at 0..0 }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:size) { is_expected.to eq 1 }
        its(:'index.to_a') { is_expected.to eq [:a] }
        its(:'a.to_a') { is_expected.to eq [1] }
        its(:'a.index.to_a') { is_expected.to eq [:a] }
        its(:'b.to_a') { is_expected.to eq ['a'] }
        its(:'b.index.to_a') { is_expected.to eq [:a] }
      end
    end
  end

  context "#row[]" do
    context DaruLite::Index do
      before :each do
        @df = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5],
          c: [11,22,33,44,55]}, order: [:a, :b, :c],
          index: [:one, :two, :three, :four, :five])
      end

      it "creates an index for assignment if not already specified" do
        @df.row[:one] = [49, 99, 59]

        expect(@df[:one, :row])      .to eq(DaruLite::Vector.new([49, 99, 59], name: :one, index: [:a, :b, :c]))
        expect(@df[:one, :row].index).to eq(DaruLite::Index.new([:a, :b, :c]))
        expect(@df[:one, :row].name) .to eq(:one)
      end

      it "returns a DataFrame when specifying numeric Range" do
        expect(@df.row[0..2]).to eq(
          DaruLite::DataFrame.new({b: [11,12,13], a: [1,2,3],
            c: [11,22,33]}, order: [:a, :b, :c],
            index: [:one, :two, :three])
          )
      end

      it "returns a DataFrame when specifying symbolic Range" do
        expect(@df.row[:one..:three]).to eq(
          DaruLite::DataFrame.new({b: [11,12,13], a: [1,2,3],
            c: [11,22,33]}, order: [:a, :b, :c],
            index: [:one, :two, :three])
          )
      end

      it "returns a row with the given index" do
        expect(@df.row[:one]).to eq(DaruLite::Vector.new([1,11,11], name: :one, index: [:a, :b, :c]))
      end

      it "returns a row with given Integer index" do
        expect(@df.row[0]).to eq(DaruLite::Vector.new([1,11,11], name: :one, index: [:a, :b, :c]))
      end

      it "returns a row with given Integer index for default index-less DataFrame" do
        df = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5],
          c: [11,22,33,44,55]}, order: [:a, :b, :c])

        expect(df.row[0]).to eq(DaruLite::Vector.new([1,11,11], index: [:a, :b, :c]))
        expect(df.row[3]).to eq(DaruLite::Vector.new([4,14,44], index: [:a, :b, :c]))
      end

      it "returns a row with given Integer index for numerical index DataFrame" do
        df = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5],
          c: [11,22,33,44,55]}, order: [:a, :b, :c], index: [1,2,3,4,5])

        expect(df.row[0]).to eq(DaruLite::Vector.new([1,11,11], index: [:a, :b, :c]))
        expect(df.row[3]).to eq(DaruLite::Vector.new([3,13,33], index: [:a, :b, :c]))
      end

      it "raises for a Range bound that is not a label of an unsorted index" do
        expect { @df.row[:two..:foo] }.to raise_error(IndexError, /:foo/)
        expect { @df.row[:foo..:three] }.to raise_error(IndexError, /:foo/)
      end

      it "returns a DataFrame for a Range that covers a single row" do
        expect(@df.row[:two..:two]).to eq(
          DaruLite::DataFrame.new({ b: [12], a: [2], c: [22] }, order: [:a, :b, :c], index: [:two])
        )

        sorted = DaruLite::DataFrame.new({ a: [1, 2, 3] }, index: ['a', 'b', 'c'])
        expect(sorted.row['a'..'ab']).to eq(DaruLite::DataFrame.new({ a: [1] }, index: ['a']))
      end

      it "reads an integer Range whose bounds are labels as labels" do
        df = DaruLite::DataFrame.new({ a: [1, 2, 3, 4] }, index: [3, 2, 1, 0])

        expect(df.row[2..1]).to eq(DaruLite::DataFrame.new({ a: [2, 3] }, index: [2, 1]))
      end
    end

    context DaruLite::MultiIndex do
      it "returns a Vector when specifying integer index" do
        expect(df_mi.row[0]).to eq(DaruLite::Vector.new([11,1,11,1], index: order_mi))
      end

      it "returns a DataFrame whecn specifying numeric range" do
        sub_index = DaruLite::MultiIndex.from_tuples([
          [:a,:one,:bar],
          [:a,:one,:baz]
        ])

        expect(df_mi.row[0..1]).to eq(DaruLite::DataFrame.new([
          [11,12],
          [1,2],
          [11,12],
          [1,2]
        ], order: order_mi, index: sub_index, name: :numeric_range))
      end

      it "returns a Vector when specifying complete tuple" do
        expect(df_mi.row[:c,:two,:foo]).to eq(DaruLite::Vector.new([13,3,13,3], index: order_mi))
      end

      it "returns DataFrame when specifying first layer of MultiIndex" do
        sub_index = DaruLite::MultiIndex.from_tuples([
          [:one,:bar],
          [:one,:baz],
          [:two,:foo],
          [:two,:bar]
        ])
        expect(df_mi.row[:c]).to eq(DaruLite::DataFrame.new([
          [11,12,13,14],
          [1,2,3,4],
          [11,12,13,14],
          [1,2,3,4]
          ], index: sub_index, order: order_mi))
      end

      it "returns DataFrame when specifying first and second layer of MultiIndex" do
        sub_index = DaruLite::MultiIndex.from_tuples([
          [:bar],
          [:baz]
        ])
        expect(df_mi.row[:c,:one]).to eq(DaruLite::DataFrame.new([
          [11,12],
          [1,2],
          [11,12],
          [1,2]
        ], index: sub_index, order: order_mi))
      end
    end

    context DaruLite::CategoricalIndex do
      let(:idx) { DaruLite::CategoricalIndex.new [:a, 1, :a, 1, :c] }
      let(:df) do
        DaruLite::DataFrame.new({
          a: 'a'..'e',
          b: 1..5
        }, index: idx)
      end

      context "single category" do
        context "multiple instances" do
          subject { df.row[:a] }

          it { is_expected.to be_a DaruLite::DataFrame }
          its(:index) { is_expected.to eq DaruLite::CategoricalIndex.new [:a, :a] }
          its(:vectors) { is_expected.to eq DaruLite::Index.new [:a, :b] }
          its(:a) { DaruLite::Vector.new ['a', 'c'] }
          its(:b) { DaruLite::Vector.new [1, 3] }
        end

        context "single instance" do
          subject { df.row[:c] }

          it { is_expected.to be_a DaruLite::Vector }
          its(:index) { is_expected.to eq DaruLite::Index.new [:a, :b] }
          its(:to_a) { is_expected.to eq ['e', 5] }
        end
      end

      context "multiple categories" do
        subject { df.row[:a, 1] }

        it { is_expected.to be_a DaruLite::DataFrame }
        its(:index) { is_expected.to eq DaruLite::CategoricalIndex.new(
          [:a, 1, :a, 1 ]) }
        its(:vectors) { is_expected.to eq DaruLite::Index.new [:a, :b] }
        its(:a) { DaruLite::Vector.new ['a', 'c', 'b', 'd'] }
        its(:b) { DaruLite::Vector.new [1, 3, 2, 4] }
      end

      context "positional index" do
        subject { df.row[0] }

        it { is_expected.to be_a DaruLite::Vector }
        its(:index) { is_expected.to eq DaruLite::Index.new [:a, :b] }
        its(:to_a) { is_expected.to eq ['a', 1] }
      end

      context "invalid positional index" do
        it { expect { df.row[5] }.to raise_error IndexError }
      end

      context "invalid category" do
        it { expect { df.row[:d] }.to raise_error IndexError }
      end
    end
  end

  context "#==" do
    it "compares by vectors, index and values of a DataFrame (ignores name)" do
      a = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5]},
        order: [:a, :b], index: [:one, :two, :three, :four, :five])

      b = DaruLite::DataFrame.new({b: [11,12,13,14,15], a: [1,2,3,4,5]},
        order: [:a, :b], index: [:one, :two, :three, :four, :five])

      expect(a).to eq(b)
    end
  end

  context '#rename' do
    subject { df.rename 'other' }

    it { is_expected.to be_a DaruLite::DataFrame }
    its(:name) { is_expected.to eq 'other' }
  end

  context "#delete_vector" do
    context DaruLite::Index do
      it "deletes the specified vector" do
        df.delete_vector :a

        expect(df).to eq(DaruLite::DataFrame.new({b: [11,12,13,14,15],
                c: [11,22,33,44,55]}, order: [:b, :c],
                index: [:one, :two, :three, :four, :five]))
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

      it "raises IndexError (not NoMethodError) for a Range" do
        expect { dup_df.delete_vector(1..2) }.to raise_error(IndexError)
        expect(dup_df.ncols).to eq(4)
      end

      it "keeps an empty MultiIndex when the last column is deleted" do
        df = DaruLite::DataFrame.new([[1, 2]], order: DaruLite::MultiIndex.from_tuples([[:a, :x]]))
        df.delete_vector([:a, :x])

        expect(df.vectors).to be_a(DaruLite::MultiIndex)
        expect(df.ncols).to eq(0)
      end

      it "deletes every matching column" do
        dup_df.delete_vector([:weighted_count, 'Wave'])

        expect(dup_df.ncols).to eq(2)
        expect(dup_df.vectors).to be_a(DaruLite::MultiIndex)
        expect(dup_df.vectors.to_a).to eq([[:percentage, 'Wave'], [:percentage, 'Wave']])
        expect(dup_df.data.map(&:to_a)).to eq([[5, 6], [7, 8]])
      end
    end

    context DaruLite::CategoricalIndex do
      let(:cat_df) do
        DaruLite::DataFrame.new([[1, 2], [3, 4], [5, 6]], order: DaruLite::CategoricalIndex.new([:a, :b, :a]))
      end

      it "deletes every column of a repeated label" do
        cat_df.delete_vector(:a)

        expect(cat_df.vectors).to be_a(DaruLite::CategoricalIndex)
        expect(cat_df.vectors.to_a).to eq([:b])
        expect(cat_df.data.map(&:to_a)).to eq([[3, 4]])
      end

      it "deletes a label that appears once" do
        cat_df.delete_vector(:b)

        expect(cat_df.vectors.to_a).to eq([:a, :a])
        expect(cat_df.data.map(&:to_a)).to eq([[1, 2], [5, 6]])
      end

      it "deletes from the data array in place" do
        data = cat_df.data
        cat_df.delete_vector(:a)

        expect(data).to equal(cat_df.data)
        expect(data.map(&:to_a)).to eq([[3, 4]])
      end
    end
  end

  context "#delete_vectors" do
    context DaruLite::Index do
      it "deletes the specified vectors" do
        df.delete_vectors :a, :b

        expect(df).to eq(DaruLite::DataFrame.new({
                c: [11,22,33,44,55]}, order: [:c],
                index: [:one, :two, :three, :four, :five]))
      end
    end
  end

  context "#delete_row" do
    it "deletes the specified row" do
      df.delete_row :three

      expect(df).to eq(DaruLite::DataFrame.new({b: [11,12,14,15], a: [1,2,4,5],
      c: [11,22,44,55]}, order: [:a, :b, :c], index: [:one, :two, :four, :five]))
    end

    context "when the data frame has a CategoricalIndex" do
      let(:categorical_df) do
        frame = DaruLite::DataFrame.new(
          { a: [1, 2, 3], b: [11, 22, 33] },
          order: [:a, :b],
          index: [:base, :one, :two]
        )
        frame.index = DaruLite::CategoricalIndex.new([:base, :one, :two])
        frame
      end

      it "deletes the specified row without raising" do
        expect { categorical_df.delete_row :base }.not_to raise_error
        expect(categorical_df.index.to_a).to eq [:one, :two]
      end
    end

    context "when the data frame has a category vector" do
      let(:category_df) do
        DaruLite::DataFrame.new(
          { x: DaruLite::Vector.new([1, 2, 3], index: %i[r s t]),
            c: DaruLite::Vector.new(%w[a b c], type: :category, index: %i[r s t], categories: %w[c b a]) },
          order: %i[x c]
        )
      end

      before { category_df.delete_row :s }

      it "deletes the row from every vector and keeps the categories" do
        expect(category_df.index.to_a).to eq %i[r t]
        expect(category_df[:x].to_a).to eq [1, 3]
        expect(category_df[:c].to_a).to eq %w[a c]
        expect(category_df[:c].categories).to eq %w[c b a]
        expect(category_df.map(&:index)).to all(eq(category_df.index))
      end
    end

    context "when a CategoricalIndex repeats the label" do
      let(:category_df) do
        DaruLite::DataFrame.new(
          { c: DaruLite::Vector.new(%w[a b c], type: :category, index: DaruLite::CategoricalIndex.new(%i[r s r])) },
          index: DaruLite::CategoricalIndex.new(%i[r s r])
        )
      end

      it "deletes every row with that label from a category vector" do
        category_df.delete_row :r
        expect(category_df[:c].to_a).to eq %w[b]
        expect(category_df.index.to_a).to eq %i[s]
      end
    end
  end

  context "#delete_at_position" do
    let(:category_df) do
      DaruLite::DataFrame.new(
        { x: DaruLite::Vector.new([1, 2, 3]),
          c: DaruLite::Vector.new(%w[a b c], type: :category) },
        order: %i[x c]
      )
    end

    it "deletes the row at a negative position from every vector, a category one included" do
      category_df.delete_at_position(-1)
      expect(category_df.map(&:size)).to eq [2, 2]
      expect(category_df[:c].to_a).to eq %w[a b]
      expect(category_df.index.to_a).to eq [0, 1]
    end

    it "raises IndexError for a position before the first row and leaves the frame as it was" do
      expect { category_df.delete_at_position(-4) }.to raise_error IndexError
      expect(category_df.map(&:size)).to eq [3, 3]
      expect(category_df.index.to_a).to eq [0, 1, 2]
    end
  end

  context "#rename_vectors!" do
    before do
      @df = DaruLite::DataFrame.new({
        a: [1,2,3,4,5],
        b: [11,22,33,44,55],
        c: %w(a b c d e)
      })
    end

    it "returns self as modified dataframe" do
      expect(@df.rename_vectors!(:a => :alpha)).to eq(@df)
    end

    it "re-uses rename_vectors method" do
      name_map = { :a => :alpha, :c => :gamma }
      expect(@df).to receive(:rename_vectors).with(name_map)
      @df.rename_vectors! name_map
    end
  end

  context "#rename_vectors" do
    before do
      @df = DaruLite::DataFrame.new({
        a: [1,2,3,4,5],
        b: [11,22,33,44,55],
        c: %w(a b c d e)
      })
    end

    it "returns DaruLite::Index" do
      expect(@df.rename_vectors(:a => :alpha)).to be_kind_of(DaruLite::Index)
    end

    it "renames vectors using a hash map" do
      @df.rename_vectors :a => :alpha, :c => :gamma
      expect(@df.vectors.to_a).to eq([:alpha, :b, :gamma])
    end

    it "overwrites vectors if the new name already exists" do
      saved_vector = @df[:a].dup

      @df.rename_vectors :a => :b
      expect(@df.vectors.to_a).to eq([:b, :c])
      expect(@df[:b]).to eq saved_vector
    end

    it "makes no changes if the old and new names are the same" do
      saved_vector = @df[:a].dup

      @df.rename_vectors :a => :a
      expect(@df.vectors.to_a).to eq([:a, :b, :c])
      expect(@df[:a]).to eq saved_vector
    end

    context 'when the vectors index is named' do
      subject { df.rename_vectors(a: :alpha) }

      let(:df) { DaruLite::DataFrame.new({ a: [1, 2], b: [3, 4] }) }

      before { df.vectors.name = 'columns' }

      its(:name) { is_expected.to eq('columns') }
    end

    context 'with MultiIndex vectors' do
      subject { df.rename_vectors(%i[a x] => %i[c z]) }

      let(:df) do
        DaruLite::DataFrame.new([[1, 2], [3, 4]], order: DaruLite::MultiIndex.from_tuples([%i[a x], %i[b y]]))
      end

      before { df.vectors.name = %w[first second] }

      it { is_expected.to eq(DaruLite::MultiIndex.from_tuples([%i[c z], %i[b y]])) }
      its(:name) { is_expected.to eq(%w[first second]) }

      context 'when no vector is left' do
        before { df.keep_vector_if { false } }

        it { is_expected.to be_a(DaruLite::MultiIndex) & be_empty }
        its(:name) { is_expected.to eq(%w[first second]) }
      end
    end

    context 'with CategoricalIndex vectors' do
      subject { df.rename_vectors(a: :z) }

      let(:df) { DaruLite::DataFrame.new([[1, 2], [3, 4]], order: DaruLite::CategoricalIndex.new(%i[a b])) }

      it { is_expected.to eq(DaruLite::Index.new(%i[z b])) }

      context 'when a label is repeated' do
        let(:df) do
          DaruLite::DataFrame.new([[1, 2], [3, 4], [5, 6]], order: DaruLite::CategoricalIndex.new(%i[a a b]))
        end

        it { is_expected.to eq(DaruLite::CategoricalIndex.new(%i[z z b])) }

        it 'keeps every vector, by position' do
          subject

          expect(df.data.map(&:to_a)).to eq([[1, 2], [3, 4], [5, 6]])
        end
      end
    end
  end

  context "#add_level_to_vectors" do
    subject { df.add_level_to_vectors(top_level_label) }

    let(:df) do
      DaruLite::DataFrame.new({
        a: [1, 2, 3, 4, 5],
        b: [11, 22, 33, 44, 55],
        c: %w(a b c d e)
      })
    end
    let(:top_level_label) { :percentages }
    let(:expected_index) do
      DaruLite::MultiIndex.from_tuples([
        [:percentages, :a], [:percentages, :b],[:percentages, :c],
      ])
    end

    it 'returns expected Multi::Index' do
      expect(subject).to eq(expected_index)
    end

    it 'updates dataframe vectors to the expected Multi::Index' do
      expect { subject }.to change { df.vectors }.to(expected_index)
    end
  end

  context "#transpose" do
    context DaruLite::Index do
      it "transposes a DataFrame including row and column indexing" do
        expect(df.transpose).to eq(DaruLite::DataFrame.new({
          one: [1,11,11],
          two: [2,12,22],
          three: [3,13,33],
          four: [4,14,44],
          five: [5,15,55]
          }, index: [:a, :b, :c],
          order: [:one, :two, :three, :four, :five])
        )
      end
    end

    context DaruLite::MultiIndex do
      it "transposes a DataFrame including row and column indexing" do
        expect(df_mi.transpose).to eq(DaruLite::DataFrame.new([
          vector_arry1,
          vector_arry2,
          vector_arry1,
          vector_arry2].transpose, index: order_mi, order: multi_index))
      end
    end
  end

  context "#shape" do
    it "returns an array containing number of rows and columns" do
      expect(df.shape).to eq([5,3])
    end
  end

  context "#nest" do
    it "nests in a hash" do
      df = DaruLite::DataFrame.new({
        :a => DaruLite::Vector.new(%w(a a a b b b)),
        :b => DaruLite::Vector.new(%w(c c d d e e)),
        :c => DaruLite::Vector.new(%w(f g h i j k))
      })
      nest = df.nest :a, :b
      expect(nest['a']['c']).to eq([{ :c => 'f' }, { :c => 'g' }])
      expect(nest['a']['d']).to eq([{ :c => 'h' }])
      expect(nest['b']['e']).to eq([{ :c => 'j' }, { :c => 'k' }])
    end
  end

  context "#bootstrap" do
    let(:source) do
      index = %i[v w x y z]
      DaruLite::DataFrame.new(
        [
          DaruLite::Vector.new([10, 20, 30, 40, 50], index: index),
          DaruLite::Vector.new(%w[s m l m s], type: :category, categories: %w[s m l xl], ordered: true, index: index)
        ],
        order: %i[a b], index: index
      )
    end

    # Draws the given row positions, in order, and checks each draw is taken among every row
    def draw_positions(*positions)
      allow(source).to receive(:rand).with(source.nrows).and_return(*positions)
    end

    context "with a sample smaller than the data frame" do
      before { draw_positions(4, 0, 4) }

      it "draws among every row and numbers the drawn rows from 0" do
        expect(source.bootstrap(3)).to eq(DaruLite::DataFrame.new({ a: [50, 10, 50], b: %w[s s s] }, order: %i[a b]))
      end
    end

    context "with a sample larger than the data frame" do
      before { draw_positions(2, 2, 0, 1, 2, 4, 3) }

      it "draws as many rows as asked" do
        expect(source.bootstrap(7)).to eq(
          DaruLite::DataFrame.new({ a: [30, 30, 10, 20, 30, 50, 40], b: %w[l l s m l s m] }, order: %i[a b])
        )
      end
    end

    context "without a sample size" do
      before { draw_positions(1, 1, 3, 0, 2) }

      it "draws as many rows as the data frame has" do
        expect(source.bootstrap).to eq(
          DaruLite::DataFrame.new({ a: [20, 20, 40, 10, 30], b: %w[m m m s l] }, order: %i[a b])
        )
      end
    end

    context "with a category vector" do
      before { draw_positions(2, 0) }

      let(:sample) { source.bootstrap(2)[:b] }

      it "keeps it a category vector with its categories and their order" do
        expect([sample.to_a, sample.type, sample.categories, sample.ordered?])
          .to eq([%w[l s], :category, %w[s m l xl], true])
      end
    end

    context "with a MultiIndex of vectors" do
      let(:source) do
        DaruLite::DataFrame.new(
          [[1, 2, 3], [4, 5, 6]],
          order: DaruLite::MultiIndex.from_tuples([%i[a x], %i[a y]]),
          index: %i[p q r]
        )
      end

      before { draw_positions(2, 0) }

      it "keeps the vectors" do
        expect(source.bootstrap(2)).to eq(
          DaruLite::DataFrame.new([[3, 1], [6, 4]], order: DaruLite::MultiIndex.from_tuples([%i[a x], %i[a y]]))
        )
      end
    end

    context "with a sample size that is not a non-negative Integer" do
      it "raises ArgumentError for a negative size" do
        expect { source.bootstrap(-1) }.to raise_error(ArgumentError, /non-negative Integer, got -1/)
      end

      it "raises ArgumentError for a Float" do
        expect { source.bootstrap(2.5) }.to raise_error(ArgumentError, /non-negative Integer, got 2.5/)
      end
    end

    context "with a sample of 0 rows" do
      it "returns the vectors with no rows" do
        expect(source.bootstrap(0)).to eq(DaruLite::DataFrame.new({ a: [], b: [] }, order: %i[a b]))
      end
    end

    context "with a data frame that has no rows" do
      let(:source) { DaruLite::DataFrame.new({ a: [] }) }

      it "returns no rows when no row is asked" do
        expect(source.bootstrap.nrows).to eq(0)
      end

      it "raises ArgumentError when rows are asked" do
        expect { source.bootstrap(2) }.to raise_error(ArgumentError, /no rows/)
      end
    end

    context "with random draws" do
      around do |example|
        previous_seed = srand(42)
        example.run
        srand(previous_seed)
      end

      let(:source) { DaruLite::DataFrame.new({ a: (0...100).to_a }) }

      it "reaches rows beyond the sample size" do
        expect(Array.new(200) { source.bootstrap(5)[:a].to_a }.flatten.max).to be > 90
      end
    end
  end

  context "#add_vectors_by_split_recode" do
    before do
      @ds = DaruLite::DataFrame.new({
        :id   => DaruLite::Vector.new([1, 2, 3, 4, 5]),
        :name => DaruLite::Vector.new(%w(Alex Claude Peter Franz George)),
        :age  => DaruLite::Vector.new([20, 23, 25, 27, 5]),
        :city => DaruLite::Vector.new(['New York', 'London', 'London', 'Paris', 'Tome']),
        :a1   => DaruLite::Vector.new(['a,b', 'b,c', 'a', nil, 'a,b,c']) },
        order: [:id, :name, :age, :city, :a1])
    end

    it "" do
      @ds.add_vectors_by_split_recode(:a1, '_')
      expect(@ds.vectors.to_a)    .to eq([:id, :name, :age, :city ,:a1, :a1_1, :a1_2, :a1_3])
      expect(@ds[:a1_1].to_a).to eq([1, 0, 1, nil, 1])
      expect(@ds[:a1_2].to_a).to eq([1, 1, 0, nil, 1])
      expect(@ds[:a1_3].to_a).to eq([0, 1, 0, nil, 1])
    end
  end

  context "#add_vectors_by_split" do
    before do
      @ds = DaruLite::DataFrame.new({
        :id   => DaruLite::Vector.new([1, 2, 3, 4, 5]),
        :name => DaruLite::Vector.new(%w(Alex Claude Peter Franz George)),
        :age  => DaruLite::Vector.new([20, 23, 25, 27, 5]),
        :city => DaruLite::Vector.new(['New York', 'London', 'London', 'Paris', 'Tome']),
        :a1   => DaruLite::Vector.new(['a,b', 'b,c', 'a', nil, 'a,b,c'])
        }, order: [:id, :name, :age, :city, :a1])
    end

    it "" do
      @ds.add_vectors_by_split(:a1, '_')
      expect(@ds.vectors.to_a).to eq([:id, :name, :age, :city, :a1, :a1_a, :a1_b, :a1_c])
      expect(@ds[:a1_a].to_a).to eq([1, 0, 1, nil, 1])
      expect(@ds[:a1_b].to_a).to eq([1, 1, 0, nil, 1])
      expect(@ds[:a1_c].to_a).to eq([0, 1, 0, nil, 1])
    end
  end

  context ".crosstab_by_assignation" do
    it "" do
      v1 = DaruLite::Vector.new %w(a a a b b b c c c)
      v2 = DaruLite::Vector.new %w(a b c a b c a b c)
      v3 = DaruLite::Vector.new [0, 1, 0, 0, 1, 1, 0, 0, 1]
      df = DaruLite::DataFrame.crosstab_by_assignation(v1, v2, v3)

      expect(df[:_id].type).to eq(:object)
      expect(df['a'].type).to eq(:numeric)
      expect(df['b'].type).to eq(:numeric)

      ev_id = DaruLite::Vector.new %w(a b c)
      ev_a  = DaruLite::Vector.new [0, 0, 0]
      ev_b  = DaruLite::Vector.new [1, 1, 0]
      ev_c  = DaruLite::Vector.new [0, 1, 1]
      df2 = DaruLite::DataFrame.new({
        :_id => ev_id, 'a' => ev_a, 'b' => ev_b, 'c' => ev_c },
        order: ['a', 'b', 'c', :_id])

      expect(df2).to eq(df)
    end

    it 'handles nil values in the rows vector' do
      v1 = DaruLite::Vector.new [nil, 'a', nil, 'a']
      v2 = DaruLite::Vector.new %w[x x y y]
      v3 = DaruLite::Vector.new [1, 2, 3, 4]
      df = DaruLite::DataFrame.crosstab_by_assignation(v1, v2, v3)

      expect(df[:_id].to_a).to eq([nil, 'a'])
      expect(df['x'].to_a).to eq([1, 2])
      expect(df['y'].to_a).to eq([3, 4])
    end

    it 'raises IndexError when given duplicate (row, column) pairs' do
      rows    = DaruLite::Vector.new(%w[a a b])
      columns = DaruLite::Vector.new(%w[x x y])
      values  = DaruLite::Vector.new([1, 2, 3])

      expect {
        described_class.crosstab_by_assignation(rows, columns, values)
      }.to raise_error(IndexError, /Duplicate/)
    end
  end

  context '#inspect' do
    subject { df.inspect }

    context 'empty' do
      let(:df) { DaruLite::DataFrame.new({}, order: %w[a b c])}
      it { is_expected.to eq %Q{
        |#<DaruLite::DataFrame(0x3)>
        |   a   b   c
      }.unindent}
    end

    context 'without vectors' do
      let(:df) { DaruLite::DataFrame.new({}) }

      it { is_expected.to start_with('#<DaruLite::DataFrame(0x0)>') }
    end

    context 'with MultiIndex vectors longer than the spacing' do
      let(:df) do
        DaruLite::DataFrame.new(
          [[1, 2], [3, 4]],
          order: DaruLite::MultiIndex.from_tuples([[:a_very_long_vector_name, :x], [:a_very_long_vector_name, :y]])
        )
      end

      it { is_expected.to include('[:a_very_long_vector_name, :x] [:a_very_long_vector_name, :y]') }
    end

    context 'simple' do
      let(:df) { DaruLite::DataFrame.new({a: [1,2,3], b: [3,4,5], c: [6,7,8]}, name: 'test')}
      it { should == %Q{
        |#<DaruLite::DataFrame: test (3x3)>
        |       a   b   c
        |   0   1   3   6
        |   1   2   4   7
        |   2   3   5   8
       }.unindent}
    end

    context 'if index name is set' do
      context 'single index with name' do
        let(:df) { DaruLite::DataFrame.new({a: [1,2,3], b: [3,4,5], c: [6,7,8]},
        name: 'test')}
        before { df.index.name = 'index_name' }
        it { should == %Q{
          |#<DaruLite::DataFrame: test (3x3)>
          | index_name          a          b          c
          |          0          1          3          6
          |          1          2          4          7
          |          2          3          5          8
         }.unindent}
      end

      context 'MultiIndex with name' do
        let(:mi) { DaruLite::MultiIndex.new(
                levels: [[:a,:b,:c], [:one, :two]],
                labels: [[0,0,1,1,2,2], [0,1,0,1,0,1]], name: ['s1', 's2']) }
        let(:df) { DaruLite::DataFrame.new({
          a: [11, 12, 13, 14, 15, 16], b: [21, 22, 23, 24, 25, 26]},
            name: 'test', index: mi)}
        it { should == %Q{
          |#<DaruLite::DataFrame: test (6x2)>
          |  s1  s2   a   b
          |   a one  11  21
          |     two  12  22
          |   b one  13  23
          |     two  14  24
          |   c one  15  25
          |     two  16  26
         }.unindent}
      end

    end

    context 'no name' do
      let(:df) { DaruLite::DataFrame.new({a: [1,2,3], b: [3,4,5], c: [6,7,8]})}
      it { should == %Q{
        |#<DaruLite::DataFrame(3x3)>
        |       a   b   c
        |   0   1   3   6
        |   1   2   4   7
        |   2   3   5   8
       }.unindent}
    end

    context 'with nils' do
      let(:df) { DaruLite::DataFrame.new({a: [1,nil,3], b: [3,4,5], c: [6,7,nil]}, name: 'test')}
      it { is_expected.to eq %Q{
        |#<DaruLite::DataFrame: test (3x3)>
        |       a   b   c
        |   0   1   3   6
        |   1 nil   4   7
        |   2   3   5 nil
       }.unindent}
    end

    context 'with integers as vectors names' do
      let(:df) { DaruLite::DataFrame.new({ 1 => [1,2,3], b: [3,4,5], c: [6,7,8] }, name: 'test')}

      it { is_expected.to eq %Q{
        |#<DaruLite::DataFrame: test (3x3)>
        |       1   b   c
        |   0   1   3   6
        |   1   2   4   7
        |   2   3   5   8
       }.unindent}
    end

    context 'very long' do
      let(:df) { DaruLite::DataFrame.new({a: [1,1,1]*20, b: [1,1,1]*20, c: [1,1,1]*20}, name: 'test')}
      it { is_expected.to eq %Q{
        |#<DaruLite::DataFrame: test (60x3)>
        |       a   b   c
        |   0   1   1   1
        |   1   1   1   1
        |   2   1   1   1
        |   3   1   1   1
        |   4   1   1   1
        |   5   1   1   1
        |   6   1   1   1
        |   7   1   1   1
        |   8   1   1   1
        |   9   1   1   1
        |  10   1   1   1
        |  11   1   1   1
        |  12   1   1   1
        |  13   1   1   1
        |  14   1   1   1
        |  15   1   1   1
        |  16   1   1   1
        |  17   1   1   1
        |  18   1   1   1
        |  19   1   1   1
        |  20   1   1   1
        |  21   1   1   1
        |  22   1   1   1
        |  23   1   1   1
        |  24   1   1   1
        |  25   1   1   1
        |  26   1   1   1
        |  27   1   1   1
        |  28   1   1   1
        |  29   1   1   1
        | ... ... ... ...
       }.unindent}
    end

    context 'long data lines' do
      let(:df) { DaruLite::DataFrame.new({a: [1,2,3], b: [4,5,6], c: ['this is ridiculously long',nil,nil]}, name: 'test')}
      it { is_expected.to eq %Q{
        |#<DaruLite::DataFrame: test (3x3)>
        |                     a          b          c
        |          0          1          4 this is ri
        |          1          2          5        nil
        |          2          3          6        nil
       }.unindent}
    end

    context 'index is a MultiIndex' do
      let(:df) {
        DaruLite::DataFrame.new(
          {
            a:   [1,2,3,4,5,6,7],
            b: %w[a b c d e f g]
          }, index: DaruLite::MultiIndex.from_tuples([
                %w[foo one],
                %w[foo two],
                %w[foo three],
                %w[bar one],
                %w[bar two],
                %w[bar three],
                %w[baz one],
             ]),
             name: 'test'
        )
      }

      it { is_expected.to eq %Q{
        |#<DaruLite::DataFrame: test (7x2)>
        |                 a     b
        |   foo   one     1     a
        |         two     2     b
        |       three     3     c
        |   bar   one     4     d
        |         two     5     e
        |       three     6     f
        |   baz   one     7     g
      }.unindent}
    end

    context 'vectors is a MultiIndex' do
    end

    context 'spacing and threshold settings' do
    end
  end

  describe 'row index label lookup' do
    [nil, %w[r0 r1 r2 r3 r4 r5]].each do |labels|
      context "with #{labels ? 'labels' : 'the default index'}" do
        let(:df) { DaruLite::DataFrame.new({ a: [1, 2, 3, 4, 5, 6], b: %w[u v w x y z] }, index: labels) }

        it 'is not built by filtering or slicing by position' do
          results = [
            df.row_at(1..3), df.row_at(0, 2), df.head(2), df.tail(2),
            df.where(df[:a].gt(2)), df.filter_rows { |row| row[:a].even? }, df.filter(:row) { |row| row[:a].odd? },
            df.sort([:b], ascending: false), df.dup, df[:a].at(1..2), df[:a].where(df[:a].lt(3))
          ]

          expect([df, *results].map(&:index)).to all(not_have_built_label_lookup)
        end
      end
    end
  end

  context "#by_single_key" do
    let(:df) { DaruLite::DataFrame.new(a: [1, 2, 3], b: [4, 5, 6] ) }

    it 'raise error when vector is missing from dataframe' do
      expect { df[:c] }.to raise_error(IndexError, /Specified vector c does not exist/)
    end
  end
end if mri?
