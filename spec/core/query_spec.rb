describe DaruLite::Core::Query::BoolArray do
  before do
    @klass = DaruLite::Core::Query::BoolArray
    @left = @klass.new([true, true, true, false, false, true])
    @right = @klass.new([false, false, false, false, true, false])
  end

  context "#&" do
    it "computes and logic of each element in the array" do
      expect(@left & @right).to eq(
        @klass.new([false, false, false, false, false, false]))
    end
  end

  context "#|" do
    it "computes or logic of each element in arrays" do
      expect(@left | @right).to eq(
        @klass.new([true, true, true, false, true, true]))
    end
  end

  context "#!" do
    it "computes not logic of each element" do
      expect(!@left).to eq(
        @klass.new([false, false, false, true, true, false])
        )
    end
  end

  context '#inspect' do
    it 'is reasonable' do
      expect(@left.inspect).to eq "#<DaruLite::Core::Query::BoolArray:#{@left.object_id} bool_arry=[true, true, true, false, false, true]>"
    end
  end
end

describe "Arel-like syntax" do
  describe "comparison operators" do
    describe DaruLite::Vector do
      describe "non-categorical type" do
        before do
          @vector = DaruLite::Vector.new([23,51,1214,352,32,11])
          @comparator = DaruLite::Vector.new([45,22,1214,55,32,9])
          @klass = DaruLite::Core::Query::BoolArray
        end

        context "#eq" do
          it "accepts scalar value" do
            expect(@vector.eq(352)).to eq(
              @klass.new([false,false,false,true,false,false]))
          end

          it "returns booleans for nil, NaN, other types and == across numeric types" do
            vector = DaruLite::Vector.new([1, nil, Float::NAN, '1', 1.0])

            expect(vector.eq(1).to_a).to eq([true, false, false, false, true])
          end

          it "accepts vector and compares corrensponding elements" do
            expect(@vector.eq(@comparator)).to eq(
              @klass.new([false,false,true,false,true,false]))
          end
        end

        context "#not_eq" do
          it "accepts scalar value" do
            expect(@vector.not_eq(51)).to eq(
              @klass.new([true, false, true, true, true, true]))
          end

          it "accepts vector and compares corrensponding elements" do
            expect(@vector.not_eq(@comparator)).to eq(
              @klass.new([true, true, false, true, false, true]))
          end
        end

        context "#lt" do
          it "accepts scalar value" do
            expect(@vector.lt(51)).to eq(
              @klass.new([true, false, false, false, true, true]))
          end

          it "accepts vector and compares corrensponding elements" do
            expect(@vector.lt(@comparator)).to eq(
              @klass.new([true,false,false,false,false,false]))
          end
        end

        context "#lteq" do
          it "accepts scalar value" do
            expect(@vector.lteq(51)).to eq(
              @klass.new([true, true, false, false, true, true]))
          end

          it "accepts vector and compares corrensponding elements" do
            expect(@vector.lteq(@comparator)).to eq(
              @klass.new([true,false,true,false,true,false]))
          end
        end

        context "#mt" do
          it "accepts scalar value" do
            expect(@vector.mt(51)).to eq(
              @klass.new([false, false, true, true, false, false]))
          end

          it "accepts vector and compares corrensponding elements" do
            expect(@vector.mt(@comparator)).to eq(
              @klass.new([false,true,false,true,false,true]))
          end
        end

        context "#mteq" do
          it "accepts scalar value" do
            expect(@vector.mteq(51)).to eq(
              @klass.new([false, true, true, true, false, false]))
          end

          it "accepts vector and compares corrensponding elements" do
            expect(@vector.mteq(@comparator)).to eq(
              @klass.new([false,true,true,true,true,true]))
          end
        end

        context "#in" do
          it "checks if any of elements in the arg are present in the vector" do
            expect(@vector.in([23,55,1,33,32])).to eq(
              @klass.new([true, false, false, false, true, false]))
          end
        end
      end

      describe "categorical type" do
        let(:dv) { DaruLite::Vector.new ['e', 'd', 'd', 'x', 'x'],
          categories: ['a', 'x', 'c', 'd', 'e'], type: :category }
        let(:comp) { DaruLite::Vector.new ['a', 'd', 'x', 'e', 'x'],
          categories: ['a', 'x', 'c', 'd', 'e'], type: :category }
        let(:query_bool_class) { DaruLite::Core::Query::BoolArray }

        context "#eq" do
          context "scalar" do
            subject { dv.eq 'd' }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [false, true, true, false, false] }
          end

          context "vector" do
            subject { dv.eq comp }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [false, true, false, false, true] }
          end
        end

        context "#not_eq" do
          context "scalar" do
            subject { dv.not_eq 'd' }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [true, false, false, true, true] }
          end

          context "vector" do
            subject { dv.not_eq comp }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [true, false, true, true, false] }
          end
        end

        context "#lt" do
          context "scalar" do
            subject { dv.lt 'd' }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [false, false, false, true, true] }
          end

          context "vector" do
            subject { dv.lt comp }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [false, false, false, true, false] }
          end
        end

        context "#lteq" do
          context "scalar" do
            subject { dv.lteq 'd' }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [false, true, true, true, true] }
          end

          context "vector" do
            subject { dv.lteq comp }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [false, true, false, true, true] }
          end
        end

        context "#mt" do
          context "scalar" do
            subject { dv.mt 'd' }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [true, false, false, false, false] }
          end

          context "vector" do
            subject { dv.mt comp }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [true, false, true, false, false] }
          end
        end

        context "#mteq" do
          context "scalar" do
            subject { dv.mteq 'd' }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [true, true, true, false, false] }
          end

          context "vector" do
            subject { dv.mteq comp }

            it { is_expected.to be_a query_bool_class }
            its(:to_a) { is_expected.to eq [true, true, true, false, true] }
          end
        end

        context "with missing values" do
          let(:dv) do
            DaruLite::Vector.new ['lo', 'hi', nil, Float::NAN], type: :category, ordered: true,
                                                                categories: ['lo', 'hi']
          end
          let(:comp) do
            DaruLite::Vector.new [nil, 'lo', 'lo', 'hi'], type: :category, ordered: true,
                                                          categories: ['lo', 'hi']
          end

          it "never orders a missing value before or after a category" do
            expect(dv.gt('lo').to_a).to eq [false, true, false, false]
            expect(dv.gteq('lo').to_a).to eq [true, true, false, false]
            expect(dv.lt('hi').to_a).to eq [true, false, false, false]
            expect(dv.lteq('hi').to_a).to eq [true, true, false, false]
            expect(dv.where(dv.gt('lo')).to_a).to eq ['hi']
          end

          it "compares as false against a missing value of another vector" do
            expect(dv.gt(comp).to_a).to eq [false, true, false, false]
            expect(dv.lteq(comp).to_a).to eq [false, false, false, false]
          end

          it "raises when compared with a missing value or a value that is not a category" do
            expect { dv.gt(nil) }.to raise_error(ArgumentError, 'Cannot compare with a value that is not a category: nil')
            expect { dv.gt('zz') }.to raise_error(ArgumentError, 'Cannot compare with a value that is not a category: "zz"')
          end

          it "raises SizeError when compared with a vector of another size" do
            expect { dv.gt(comp.at(0..2)) }.to raise_error(SizeError)
            expect { comp.at(0..2).lteq(dv) }.to raise_error(SizeError)
          end

          it "keeps #eq and #not_eq on the values themselves" do
            expect(dv.eq('lo').to_a).to eq [true, false, false, false]
            expect(dv.not_eq('lo').to_a).to eq [false, true, true, true]
          end
        end

        # context "#in" do
        #   subject { dv.in ['b', 'd'] }
        #   it { is_expected.to be_a query_bool_class }
        #   its(:to_a) { is_expected.to eq [false, true, true, true, true] }
        # end
      end
    end
  end

  describe "where clause" do
    context DaruLite::DataFrame do
      before do
        @df = DaruLite::DataFrame.new({
          number: [1,2,3,4,5,6,Float::NAN],
          sym: [:one, :two, :three, :four, :five, :six, :seven],
          names: ['sameer', 'john', 'james', 'omisha', 'priyanka', 'shravan',nil]
        })
      end

      it "accepts simple single eq statement" do
        answer = DaruLite::DataFrame.new({
          number: [4],
          sym: [:four],
          names: ['omisha']
          }, index: DaruLite::Index.new([3])
        )
        expect(@df.where(@df[:number].eq(4))).to eq(answer)
      end

      it "accepts somewhat complex comparison operator chaining" do
        answer = DaruLite::DataFrame.new({
          number: [3,4],
          sym: [:three, :four],
          names: ['james', 'omisha']
        }, index: DaruLite::Index.new([2,3]))
        expect(
          @df.where (@df[:names].eq('james') | @df[:sym].eq(:four))
          ).to eq(answer)
      end

      it "shares one set of row index tables between the result's columns" do
        result = @df.where(@df[:number].gt(2))
        result.each_vector do |vector|
          expect(vector.index.relation_hash).to equal(result.index.relation_hash)
        end
      end

      let(:dv) { DaruLite::Vector.new([1,11,32,Float::NAN,nil]) }
      it "handles empty data" do
        expect(dv.where(dv.lt(14))).to eq(DaruLite::Vector.new([1,11]))
      end

      it "does not give SystemStackError" do
        v = DaruLite::Vector.new [1]*300_000
        expect { v.where v.eq(1) }.not_to raise_error
      end

      it "keeps every vector, empty, when nothing matches" do
        result = @df.where(@df[:number].eq(42))

        expect(result.vectors.to_a).to eq(%i[number sym names])
        expect(result.nrows).to eq(0)
      end

      it "gives every vector the result's row index" do
        result = @df.where(@df[:number].lt(3))

        expect(result.index.to_a).to eq([0, 1])
        result.each_vector { |vector| expect(vector.index).to eq(result.index) }
      end

      context "with a MultiIndex row index" do
        let(:df) do
          DaruLite::DataFrame.new(
            { x: [1, 2, 3] }, index: DaruLite::MultiIndex.from_tuples([[:a, 1], [:a, 2], [:b, 1]])
          )
        end

        it "keeps the matching tuples" do
          result = df.where(df[:x].gt(1))

          expect(result.index).to eq(DaruLite::MultiIndex.from_tuples([[:a, 2], [:b, 1]]))
          expect(result[:x].to_a).to eq([2, 3])
        end

        it "returns an empty MultiIndex when nothing matches" do
          result = df.where(df[:x].gt(9))

          expect(result.index).to be_a(DaruLite::MultiIndex)
          expect(result.nrows).to eq(0)
        end

        it "works on a single vector" do
          expect(df[:x].where(df[:x].gt(1)).index.to_a).to eq([[:a, 2], [:b, 1]])
        end
      end

      context "with a category vector and a CategoricalIndex" do
        let(:df) do
          index = DaruLite::CategoricalIndex.new(%i[p q p r])
          DaruLite::DataFrame.new(
            [
              DaruLite::Vector.new(%w[x y x z], type: :category, categories: %w[z y x], index: index),
              DaruLite::Vector.new([1, 2, 3, 4], index: index)
            ],
            order: %i[a b],
            index: index
          )
        end

        subject { df.where(df[:b].gt(1)) }

        its(:index) { is_expected.to be_a DaruLite::CategoricalIndex }
        its(:'index.to_a') { is_expected.to eq %i[q p r] }
        its(:'a.type') { is_expected.to eq :category }
        its(:'a.to_a') { is_expected.to eq %w[y x z] }
        its(:'a.categories') { is_expected.to eq %w[z y x] }
        its(:'b.to_a') { is_expected.to eq [2, 3, 4] }
      end
    end

    context DaruLite::Vector do
      context "non-categorical type" do
        before do
          @vector = DaruLite::Vector.new([2,5,1,22,51,4,nil,Float::NAN])
        end

        it "accepts a simple single statement" do
          expect(@vector.where(@vector.lt(10))).to eq(
            DaruLite::Vector.new([2,5,1,4], index: DaruLite::Index.new([0,1,2,5])))
        end

        it "accepts somewhat complex operator chaining" do
          expect(@vector.where((@vector.lt(6) | @vector.eq(51)))).to eq(
            DaruLite::Vector.new([2,5,1,51,4], index: DaruLite::Index.new([0,1,2,4,5])))
        end
      end

      context "categorical type" do
        let(:dv) { DaruLite::Vector.new ['a', 'c', 'x', 'x', 'c'],
          categories: ['a', 'x', 'c'], type: :category }

        context "simple single statement" do
          subject { dv.where(dv.lt('x')) }

          it { is_expected.to be_a DaruLite::Vector }
          its(:type) { is_expected.to eq :category }
          its(:to_a) { is_expected.to eq ['a'] }
          its(:'index.to_a') { is_expected.to eq [0] }
        end

        context "complex operator chaining" do
          subject { dv.where((dv.lt('x') | dv.eq('c'))) }

          it { is_expected.to be_a DaruLite::Vector }
          its(:type) { is_expected.to eq :category }
          its(:to_a) { is_expected.to eq ['a', 'c', 'c'] }
          its(:'index.to_a') { is_expected.to eq [0, 1, 4] }
        end

        context "preserve categories" do
          subject { dv.where((dv.lt('x') | dv.eq('c'))) }

          it { is_expected.to be_a DaruLite::Vector }
          its(:type) { is_expected.to eq :category }
          its(:to_a) { is_expected.to eq ['a', 'c', 'c'] }
          its(:'index.to_a') { is_expected.to eq [0, 1, 4] }
          its(:categories) { is_expected.to eq ['a', 'x', 'c'] }
        end

        context "ordered" do
          let(:ordered_dv) { DaruLite::Vector.new %w[lo hi lo], type: :category, ordered: true, categories: %w[lo hi] }

          it "keeps the vector ordered" do
            filtered = ordered_dv.where(ordered_dv.eq('lo'))

            expect(filtered).to be_ordered
            expect(filtered.sort.to_a).to eq %w[lo lo]
          end

          it "keeps the vector ordered in a DataFrame" do
            df = DaruLite::DataFrame.new({ v: [1, 2, 3] })
            df[:c] = ordered_dv

            expect(df.where(df[:v].gt(1))[:c]).to be_ordered
          end

          it "keeps an unordered vector unordered" do
            unordered = DaruLite::Vector.new %w[lo hi lo], type: :category

            expect(unordered.where(unordered.eq('lo'))).not_to be_ordered
          end
        end

        context "base category and coding scheme" do
          let(:coded_dv) do
            DaruLite::Vector.new(%w[lo hi lo], type: :category, categories: %w[lo hi]).tap do |vector|
              vector.base_category = 'hi'
              vector.coding_scheme = :deviation
            end
          end

          subject { coded_dv.where(coded_dv.eq('lo')) }

          its(:base_category) { is_expected.to eq 'hi' }
          its(:coding_scheme) { is_expected.to eq :deviation }
        end
      end

      it "preserves name" do
        named_vector = DaruLite::Vector.new([1,2,3], name: 'named')
        expect(named_vector.where(named_vector.lteq(2)).name).to eq('named')
      end
    end
  end

  describe "apply_where" do
    context "with an ordered category vector" do
      subject { dv.apply_where(dv.eq('lo')) { 'hi' } }

      let(:dv) { DaruLite::Vector.new %w[lo hi lo], type: :category, ordered: true, categories: %w[lo hi] }

      it { is_expected.to be_ordered }
    end

    context "matches regexp with block input" do
      subject { dv.apply_where(dv.match /weeks/) { |x| "#{x.split.first.to_i * 7} days" } }

      let(:dv) { DaruLite::Vector.new ['3 days', '5 weeks', '2 weeks'] }

      it { is_expected.to eq(DaruLite::Vector.new ['3 days', '35 days', '14 days']) }
    end

    context "with a MultiIndex" do
      subject { dv.apply_where(dv.gt(1)) { |x| x * 10 } }

      let(:index) { DaruLite::MultiIndex.from_tuples([[:a, :x], [:a, :y], [:b, :x]]) }
      let(:dv) { DaruLite::Vector.new [1, 2, 3], index: index, name: :v }

      it { is_expected.to eq(DaruLite::Vector.new([1, 20, 30], index: index, name: :v)) }
      its(:index) { is_expected.to be_a(DaruLite::MultiIndex) }
      its(:index) { is_expected.not_to equal(dv.index) }
    end

    context "with a CategoricalIndex that repeats a label" do
      subject { dv.apply_where(dv.gt(1)) { |x| x * 10 } }

      let(:index) { DaruLite::CategoricalIndex.new([:a, :b, :a]) }
      let(:dv) { DaruLite::Vector.new [1, 2, 3], index: index }

      its(:to_a) { is_expected.to eq([1, 20, 30]) }
      its(:index) { is_expected.to eq(index) }
    end

    context "with a category vector" do
      subject { dv.apply_where(dv.eq('a')) { |x| x.upcase } }

      let(:dv) { DaruLite::Vector.new %w[a b a], type: :category, categories: %w[b a A] }

      its(:to_a) { is_expected.to eq(%w[A b A]) }
      its(:categories) { is_expected.to eq(%w[b a A]) }

      context "when the block returns a value that is not a category" do
        let(:dv) { DaruLite::Vector.new %w[a b a c], type: :category, categories: %w[c b a] }

        it "raises and leaves the vector unchanged" do
          expect { dv.apply_where(dv.eq('a')) { 'Z' } }
            .to raise_error(ArgumentError, 'Cannot set a value that is not a category ("Z"): add it with #add_category first')
          expect(dv.to_a).to eq(%w[a b a c])
        end

        it "accepts a missing value" do
          expect(dv.apply_where(dv.eq('a')) { nil }.to_a).to eq([nil, 'b', nil, 'c'])
          expect(dv.apply_where(dv.eq('a')) { Float::NAN }.to_a.first).to be_nan
        end

        it "works once the value has been added as a category" do
          dv.add_category 'Z'

          expect(dv.apply_where(dv.eq('a')) { 'Z' }.to_a).to eq(%w[Z b Z c])
        end
      end
    end
  end
end
