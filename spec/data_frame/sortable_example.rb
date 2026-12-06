shared_examples_for 'a sortable DataFrame' do
  describe '#order=' do
    subject { df.order = new_order }

    let(:df) do
      DaruLite::DataFrame.new({
        a: [1, 2, 3],
        b: [4, 5, 6]
      }, order: [:a, :b])
    end

    context 'correct order' do
      let(:new_order) { [:b, :a] }

      it "sets correct order" do
        expect { subject }.to change { df.vectors.to_a }.to(new_order)
      end

      it 'vector data is unchanged' do
        expect { subject }.not_to change { [df[:a].to_a, df[:b].to_a] }
      end
    end

    context 'insufficient vectors' do
      it { expect { df.order = [:a] }.to raise_error }
    end

    context 'wrong vectors' do
      it { expect { df.order = [:a, :b, 'b'] }.to raise_error }
    end

    context "vectors labels are of mixed classes" do
      let(:df) do
        DaruLite::DataFrame.new({
          a: [1, 2, 3],
          'b' => [4, 5, 6],
          nil => [5, 7, 9],
          1 => [10, 11, 12]
        })
      end
      let(:new_order) { [nil, :a, 1, 'b'] }

      it "sets correct order" do
        expect { subject }.to change { df.vectors.to_a }.to(new_order)
      end
    end
  end

  describe '#reorder_rows' do
    subject { df.reorder_rows(positions) }

    let(:df) { DaruLite::DataFrame.new({ a: [1, 2, 3], b: %w[x y z] }, index:) }
    let(:index) { %i[one two three] }
    let(:positions) { [2, 0, 1] }

    it 'moves the rows to the given positions and keeps the index order' do
      expect(subject).to eq(DaruLite::DataFrame.new({ a: [3, 1, 2], b: %w[z x y] }, index:))
    end

    it 'does not change the receiver' do
      subject

      expect(df[:a].to_a).to eq([1, 2, 3])
    end

    it 'does not share its index with the receiver' do
      expect(subject.index).not_to equal(df.index)
    end

    context 'with a category vector' do
      let(:df) do
        DaruLite::DataFrame.new(
          [DaruLite::Vector.new(%w[x y x], type: :category, index:), DaruLite::Vector.new([1, 2, 3], index:)],
          order: %i[a b], index:
        )
      end

      it 'keeps the vector a category' do
        expect(subject[:a].type).to eq(:category)
      end

      it 'moves its values' do
        expect(subject[:a].to_a).to eq(%w[x x y])
      end
    end

    context 'with a single row' do
      let(:df) { DaruLite::DataFrame.new({ a: [1], b: %w[x] }, index: %i[one]) }
      let(:positions) { [0] }

      it { is_expected.to eq(df) }
      it { is_expected.not_to equal(df) }
    end

    context 'when a position is missing' do
      let(:positions) { [2, 0] }

      it { expect { subject }.to raise_error(ArgumentError, 'Invalid order') }
    end

    context 'when a position is repeated' do
      let(:positions) { [2, 0, 0] }

      it { expect { subject }.to raise_error(ArgumentError, 'Invalid order') }
    end

    context 'with a MultiIndex' do
      let(:index) { DaruLite::MultiIndex.from_tuples([%i[a x], %i[a y], %i[b x]]) }

      it 'moves the rows to the given positions and keeps the index order' do
        expect(subject).to eq(DaruLite::DataFrame.new({ a: [3, 1, 2], b: %w[z x y] }, index:))
      end

      it 'does not rebuild the index for each vector' do
        df
        allow(DaruLite::MultiIndex).to receive(:from_tuples).and_call_original
        subject

        expect(DaruLite::MultiIndex).not_to have_received(:from_tuples)
      end
    end

    context 'with a CategoricalIndex' do
      let(:index) { DaruLite::CategoricalIndex.new(%i[a b a]) }

      it { expect { subject }.to raise_error(NotImplementedError) }
    end
  end

  describe "#rotate_vectors" do
    subject { df.rotate_vectors(-1) }

    context "only one vector in the dataframe" do
      let(:df) { DaruLite::DataFrame.new({ a: [1,2,3] }) }

      it "return the dataframe without any change" do
        expect { subject }.not_to change { df.vectors.to_a }
      end
    end

    context "several vectors in the dataframe" do
      let(:df) do
        DaruLite::DataFrame.new({
          a: [1, 2, 3],
          b: [4, 5, 6],
          total: [5, 7, 9]
        })
      end
      let(:new_order) { [:total, :a, :b] }

      it "return the dataframe with the position of the last vector change to first" do
        expect { subject }.to change { df.vectors.to_a }.to(new_order)
      end
    end

    context "vectors labels are of mixed classes" do
      let(:df) do
        DaruLite::DataFrame.new({
          a: [1, 2, 3],
          'b' => [4, 5, 6],
          nil => [5, 7, 9],
          1 => [10, 11, 12]
        })
      end
      let(:new_order) { [1, :a, 'b', nil] }

      it "return the dataframe with the position of the last vector change to first" do
        expect { subject }.to change { df.vectors.to_a }.to(new_order)
      end
    end
  end


  describe "#sort!" do
    context DaruLite::Index do
      let(:df) do
        DaruLite::DataFrame.new(
          {
            a: [5,1,-6,7,5,5],
            b: [-2,-1,5,3,9,1],
            c: ['a','aa','aaa','aaaa','aaaaa','aaaaaa']
          }
        )
      end

      it "sorts according to given vector order (bang)" do
        a_sorter = lambda { |a| a }

        expect(df.sort!([:a], by: { a: a_sorter })).to eq(
          DaruLite::DataFrame.new({a: [-6,1,5,5,5,7], b: [5,-1,-2,9,1,3],
            c: ['aaa','aa','a','aaaaa','aaaaaa','aaaa']}, index: [2,1,0,4,5,3])
          )
      end

      it "sorts according to vector order using default lambdas (index re ordered according to the last vector) (bang)" do
        expect(df.sort!([:a, :b])).to eq(
          DaruLite::DataFrame.new({a: [-6,1,5,5,5,7], b: [5,-1,-2,1,9,3], c: ['aaa','aa','a','aaaaaa','aaaaa','aaaa']},
            index: [2,1,0,5,4,3])
          )
      end

      it "sorts both vectors in descending order" do
        expect(df.sort!([:a,:b], ascending: [false, false])).to eq(
          DaruLite::DataFrame.new({a: [7,5,5,5,1,-6], b: [3,9,1,-2,-1,5], c: ['aaaa','aaaaa','aaaaaa', 'a','aa', 'aaa'] },
            index: [3,4,5,0,1,2])
          )
      end

      it "sorts one vector in desc and other is asc" do
        expect(df.sort!([:a, :b], ascending: [false, true])).to eq(
          DaruLite::DataFrame.new({a: [7,5,5,5,1,-6], b: [3,-2,1,9,-1,5], c: ['aaaa','a','aaaaaa','aaaaa','aa','aaa']},
            index: [3,0,5,4,1,2])
          )
      end

      it "sorts many vectors" do
        d = DaruLite::DataFrame.new({a: [1,1,1,222,44,5,5,544], b: [44,44,333,222,111,554,22,3], c: [3,2,5,3,3,1,5,5]})

        expect(d.sort!([:a, :b, :c], ascending: [false, true, false])).to eq(
          DaruLite::DataFrame.new({a: [544,222,44,5,5,1,1,1], b: [3,222,111,22,554,44,44,333], c: [5,3,3,5,1,3,2,5]},
            index: [7,3,4,6,5,0,1,2])
          )
      end

      it "places nils at the beginning when sorting ascedingly" do
        d = DaruLite::DataFrame.new({a: [1,1,1,nil,44,5,5,nil], b: [44,44,333,222,111,554,22,3], c: [3,2,5,3,3,1,5,5]})

        expect(d.sort!([:a, :b, :c], ascending: [true, true, false])).to eq(
          DaruLite::DataFrame.new({a: [nil,nil,1,1,1,5,5,44], b: [3,222,44,44,333,22,554,111], c: [5,3,3,2,5,5,1,3]},
            index: [7,3,0,1,2,6,5,4])
          )
      end

      it "places nils at the beginning when sorting decendingly" do
        d = DaruLite::DataFrame.new({a: [1,1,1,nil,44,5,5,nil], b: [44,44,333,222,111,554,22,3], c: [3,2,5,3,3,1,5,5]})

        expect(d.sort!([:a, :b, :c], ascending: [false, true, false])).to eq(
          DaruLite::DataFrame.new({a: [nil,nil,44,5,5,1,1,1], b: [3,222,111,22,554,44,44,333], c: [5,3,3,5,1,3,2,5]},
            index: [7,3,4,6,5,0,1,2])
          )
      end

      it "sorts vectors of non-numeric types with nils in ascending order" do
        non_numeric = DaruLite::DataFrame.new({a: [5,1,-6,7,5,5], b: [nil,-1,1,nil,-1,1],
          c: ['aaa','aaa',nil,'baaa','xxx',nil]})

        expect(non_numeric.sort!([:c], ascending: [true])).to eq(
          DaruLite::DataFrame.new({a: [-6, 5, 5, 1, 7, 5], b: [1, 1, nil, -1, nil, -1],
            c: [nil, nil, "aaa", "aaa", "baaa", "xxx"]},
            index: [2, 5, 0, 1, 3, 4])
          )
      end

      it "sorts vectors of non-numeric types with nils in descending order" do
        non_numeric = DaruLite::DataFrame.new({a: [5,1,-6,7,5,5], b: [nil,-1,1,nil,-1,1],
          c: ['aaa','aaa',nil,'baaa','xxx',nil]})

        expect(non_numeric.sort!([:c], ascending: [false])).to eq(
          DaruLite::DataFrame.new({a: [-6, 5, 5, 7, 5, 1], b: [1, 1, -1, nil, nil, -1],
            c: [nil, nil, "xxx", "baaa", "aaa", "aaa"]},
            index: [2, 5, 4, 3, 0, 1])
          )
      end

      it "sorts vectors with block provided and handle nils automatically" do
        non_numeric = DaruLite::DataFrame.new({a: [5,1,-6,7,5,5], b: [nil,-1,1,nil,-1,1],
          c: ['aaa','aaa',nil,'baaa','xxx',nil]})

        expect(non_numeric.sort!([:b], by: {b: lambda { |a| a.abs } }, handle_nils: true)).to eq(
          DaruLite::DataFrame.new({a: [5, 7, 1, -6, 5, 5], b: [nil, nil, -1, 1, -1, 1],
            c: ["aaa", "baaa", "aaa", nil, "xxx", nil]},
            index: [0, 3, 1, 2, 4, 5])
          )
      end

      it "sorts vectors with block provided and nils handled manually" do
        non_numeric = DaruLite::DataFrame.new({a: [5,1,-6,7,5,5], b: [nil,-1,1,nil,-1,1],
          c: ['aaa','aaa',nil,'baaa','xxx',nil]})

      expect(non_numeric.sort!([:b], by: {b: lambda { |a| (a.nil?)?[1]:[0, a.abs]} }, handle_nils: false)).to eq(
        DaruLite::DataFrame.new({a: [1, -6, 5, 5, 5, 7], b: [-1, 1, -1, 1, nil, nil],
          c: ["aaa", nil, "xxx", nil, "aaa", "baaa"]},
          index: [1, 2, 4, 5, 0, 3])
        )
      end

      it "calls the by block once per row" do
        calls = []
        df.sort!([:a, :c], by: { c: lambda { |c| calls << c; c.size } }, ascending: [true, false])

        expect(calls).to match_array(['a','aa','aaa','aaaa','aaaaa','aaaaaa'])
        expect(df[:c].to_a).to eq(['aaa','aa','aaaaaa','aaaaa','a','aaaa'])
      end

      it "sorts strings in descending order after a tie" do
        d = DaruLite::DataFrame.new({a: [1,2,1,2,1], b: ['x','y','z',nil,'y']})

        expect(d.sort!([:a, :b], ascending: [true, false], handle_nils: true).index.to_a).to eq([2, 4, 0, 3, 1])
      end

      it "raises what the by block raises on a nil when nils are not handled" do
        d = DaruLite::DataFrame.new({b: ['aaa', 'aa', nil]})

        expect { d.sort!([:b], by: { b: lambda { |b| b.length } }) }.to raise_error(NoMethodError)
      end

      it "raises what the by block raises on a value that is not nil, even when nils are handled" do
        d = DaruLite::DataFrame.new({b: ['aaa', 'boom', nil]})
        by = lambda { |b| b == 'boom' ? raise(ArgumentError, 'boom') : b.length }

        expect { d.sort!([:b], by: { b: by }, handle_nils: true) }.to raise_error(ArgumentError, 'boom')
      end
    end

    context DaruLite::MultiIndex do
      it "sorts the DataFrame when specified full tuple" do
        sorted_arry1 = [11,11,11,12,12,12,13,13,13,14,14,14]
        sorted_arry2 = [1,1,1,2,2,2,3,3,3,4,4,4]

        expect(df_mi.sort!([[:a,:one,:bar]])).to eq(
          DaruLite::DataFrame.new(
            [sorted_arry1, sorted_arry2, sorted_arry1, sorted_arry2],
            order: order_mi,
            index: DaruLite::MultiIndex.from_tuples([
              [:a,:one,:bar], [:b,:one,:bar], [:c,:one,:bar],
              [:a,:one,:baz], [:b,:two,:bar], [:c,:one,:baz],
              [:a,:two,:bar], [:b,:two,:baz], [:c,:two,:foo],
              [:a,:two,:baz], [:b,:one,:foo], [:c,:two,:bar]
            ])
          )
        )
      end
    end

    context "with a category vector that is not a sort key" do
      let(:df) do
        DaruLite::DataFrame.new(
          [
            DaruLite::Vector.new([3, 1, 2], index: %i[x y z]),
            DaruLite::Vector.new(%w[c a b], type: :category, categories: %w[c b a z], ordered: true, index: %i[x y z])
          ],
          order: %i[a b], index: %i[x y z]
        )
      end

      before { df.sort!([:a]) }

      it "moves its values along" do
        expect(df[:b].to_a).to eq(%w[a b c])
        expect(df[:b].type).to eq(:category)
      end

      it "keeps its categories and their order" do
        expect(df[:b].categories).to eq(%w[c b a z])
        expect(df[:b].lt('b').to_a).to eq([false, false, true])
      end

      it "gives every vector the sorted index" do
        expect(df.index.to_a).to eq(%i[y z x])
        df.each_vector { |vector| expect(vector.index).to eq(df.index) }
      end
    end

    context "by a category vector" do
      let(:df) do
        DaruLite::DataFrame.new(
          c: DaruLite::Vector.new(['b', nil, 'a', 'c', Float::NAN, 'a'], type: :category, categories: ['c', 'b', 'a']),
          x: DaruLite::Vector.new([1, 2, 3, 4, 5, 6])
        )
      end

      it "sorts an unordered vector by category order, missing values first like in a non-category vector" do
        df.sort!([:c])
        expect(df[:x].to_a).to eq [2, 5, 4, 1, 3, 6]
        expect(df[:c].to_a).to eq [nil, Float::NAN, 'c', 'b', 'a', 'a']
      end

      it "puts missing values first in descending order too" do
        df.sort!([:c], ascending: false)
        expect(df[:x].to_a).to eq [2, 5, 3, 6, 1, 4]
      end

      it "sorts an ordered vector the same way" do
        df[:c].ordered = true
        expect(df.sort([:c])[:x].to_a).to eq [2, 5, 4, 1, 3, 6]
      end

      it "gives a by block the values, not their codes" do
        expect(df.sort([:c], by: { c: lambda { |c| -c.ord if c.is_a?(String) } }, handle_nils: true)[:x].to_a).to eq [2, 5, 4, 1, 3, 6]
      end
    end
  end

  describe "#sort" do
    context DaruLite::Index do
      let(:df) do
        DaruLite::DataFrame.new({a: [5,1,-6,7,5,5], b: [-2,-1,5,3,9,1], c: ['a','aa','aaa','aaaa','aaaaa','aaaaaa']})
      end

      it "sorts according to given vector order (bang)" do
        a_sorter = lambda { |a| a }
        ans = df.sort([:a], by: { a: a_sorter })

        expect(ans).to eq(
          DaruLite::DataFrame.new({a: [-6,1,5,5,5,7], b: [5,-1,-2,9,1,3], c: ['aaa','aa','a','aaaaa','aaaaaa','aaaa']},
            index: [2,1,0,4,5,3])
          )
        expect(ans).to_not eq(df)
      end

      it "sorts according to vector order using default lambdas (index re ordered according to the last vector) (bang)" do
        ans = df.sort([:a, :b])
        expect(ans).to eq(
          DaruLite::DataFrame.new({a: [-6,1,5,5,5,7], b: [5,-1,-2,1,9,3], c: ['aaa','aa','a','aaaaaa','aaaaa','aaaa']},
            index: [2,1,0,5,4,3])
          )
        expect(ans).to_not eq(df)
      end
    end

    context DaruLite::MultiIndex do
      context "with duplicate tuples" do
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

        it "raises on a duplicated vector" do
          expect { dup_df.sort([[:percentage, 'Wave']], ascending: [false]) }
            .to raise_error(ArgumentError, 'The vector label [:percentage, "Wave"] is not unique')
        end
      end
    end

    context "with a CategoricalIndex that repeats a vector label" do
      let(:dup_df) do
        DaruLite::DataFrame.new([[3, 1, 2], [9, 8, 7], [1, 2, 3]], order: DaruLite::CategoricalIndex.new([:a, :b, :a]))
      end

      it "raises on the repeated label" do
        expect { dup_df.sort([:a]) }.to raise_error(ArgumentError, 'The vector label :a is not unique')
      end

      it "sorts by a label that appears once" do
        expect(dup_df.sort([:b]).index.to_a).to eq([2, 1, 0])
      end
    end

    context "with an integer that is a position, not a label" do
      let(:df) { DaruLite::DataFrame.new({ a: [2, 1, 3], b: [1, 3, 2] }, order: [:a, :b]) }

      it "raises instead of sorting by that position" do
        expect { df.sort([1]) }.to raise_error(IndexError, 'Specified vector 1 does not exist')
      end
    end

    context DaruLite::CategoricalIndex do
      let(:idx) { DaruLite::CategoricalIndex.new [:a, 1, :a, 1, :c] }
      let(:df) do
        DaruLite::DataFrame.new({
          a: [2, -1, 3, 4, 5],
          b: ['x', 'y', 'x', 'a', 'y'],
          c: [nil, nil, -2, 2, 1]
        }, index: idx)
      end

      context "ascending order" do
        context "single vector" do
          subject { df.sort [:a] }

          its(:'index.to_a') { is_expected.to eq [1, :a, :a, 1, :c] }
          its(:'a.to_a') { is_expected.to eq [-1, 2, 3, 4, 5] }
          its(:'b.to_a') { is_expected.to eq ['y', 'x', 'x', 'a', 'y'] }
          its(:'c.to_a') { is_expected.to eq [nil, nil, -2, 2, 1] }
        end

        context "multiple vectors" do
          subject { df.sort [:c, :b] }

          its(:'index.to_a') { is_expected.to eq [:a, 1, :a, :c, 1] }
          its(:'a.to_a') { is_expected.to eq [2, -1, 3, 5, 4] }
          its(:'b.to_a') { is_expected.to eq ['x', 'y', 'x', 'y', 'a'] }
          its(:'c.to_a') { is_expected.to eq [nil, nil, -2, 1, 2] }
        end

        context "block" do
          context "automatic handle nils" do
            subject do
              df.sort [:c], by: {c: lambda { |a| a.abs } }, handle_nils: true
            end

            its(:'index.to_a') { is_expected.to eq [:a, 1, :c, :a, 1] }
            its(:'a.to_a') { is_expected.to eq [2, -1, 5, 3, 4] }
            its(:'b.to_a') { is_expected.to eq ['x', 'y', 'y', 'x', 'a'] }
            its(:'c.to_a') { is_expected.to eq [nil, nil, 1, -2, 2] }
          end

          context "manually handle nils" do
            subject do
              df.sort [:c], by: {c: lambda { |a| (a.nil?)?[1]:[0,a.abs] } }
            end

            its(:'index.to_a') { is_expected.to eq [:c, :a, 1, :a, 1] }
            its(:'a.to_a') { is_expected.to eq [5, 3, 4, 2, -1] }
            its(:'b.to_a') { is_expected.to eq ['y', 'x', 'a', 'x', 'y'] }
            its(:'c.to_a') { is_expected.to eq [1, -2, 2, nil, nil] }
          end
        end
      end

      context "descending order" do
        context "single vector" do
          subject { df.sort [:a], ascending: false }

          its(:'index.to_a') { is_expected.to eq [:c, 1, :a, :a, 1] }
          its(:'a.to_a') { is_expected.to eq [5, 4, 3, 2, -1] }
          its(:'b.to_a') { is_expected.to eq ['y', 'a', 'x', 'x', 'y'] }
          its(:'c.to_a') { is_expected.to eq [1, 2, -2, nil, nil] }
        end

        context "multiple vectors" do
          subject { df.sort [:c, :b], ascending: false }

          its(:'index.to_a') { is_expected.to eq [1, :a, 1, :c, :a] }
          its(:'a.to_a') { is_expected.to eq [-1, 2, 4, 5, 3] }
          its(:'b.to_a') { is_expected.to eq ['y', 'x', 'a', 'y', 'x'] }
          its(:'c.to_a') { is_expected.to eq [nil, nil, 2, 1, -2] }
        end

        context "block" do
          context "automatic handle nils" do
            subject do
              df.sort [:c],
                by: {c: lambda { |a| a.abs } },
                handle_nils: true,
                ascending: false
            end

            its(:'index.to_a') { is_expected.to eq [:a, 1, :a, 1, :c] }
            its(:'a.to_a') { is_expected.to eq [2, -1, 3, 4, 5] }
            its(:'b.to_a') { is_expected.to eq ['x', 'y', 'x', 'a', 'y'] }
            its(:'c.to_a') { is_expected.to eq [nil, nil, -2, 2, 1] }
          end

          context "manually handle nils" do
            subject do
              df.sort [:c],
                by: {c: lambda { |a| (a.nil?)?[1]:[0,a.abs] } },
                ascending: false
            end

            its(:'index.to_a') { is_expected.to eq [:a, 1, :a, 1, :c] }
            its(:'a.to_a') { is_expected.to eq [2, -1, 3, 4, 5] }
            its(:'b.to_a') { is_expected.to eq ['x', 'y', 'x', 'a', 'y'] }
            its(:'c.to_a') { is_expected.to eq [nil, nil, -2, 2, 1] }
          end
        end
      end
    end
  end
end
