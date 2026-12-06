shared_examples_for 'a joinable DataFrame' do
  describe "#concat" do
    let(:df1) do
      DaruLite::DataFrame.new({
        a: [1, 2, 3],
        b: [1, 2, 3]
      })
    end
    let(:df2) do
      DaruLite::DataFrame.new({
        a: [4, 5, 6],
        c: [4, 5, 6]
      })
    end

    it 'does not modify the original dataframes' do
      df1_a = df1[:a].to_a.dup
      df2_a = df2[:a].to_a.dup

      df_concat = df1.concat df2
      expect(df1[:a].to_a).to eq df1_a
      expect(df2[:a].to_a).to eq df2_a
    end

    it 'creates a new dataframe that is a concatenation of the two dataframe arguments' do
      df1_a = df1[:a].to_a.dup
      df2_a = df2[:a].to_a.dup

      df_concat = df1.concat df2
      expect(df_concat[:a].to_a).to eq df1_a + df2_a
    end

    it 'fills in missing vectors with nils' do
      df1_b = df1[:b].to_a.dup
      df2_c = df2[:c].to_a.dup

      df_concat = df1.concat df2
      expect(df_concat[:b].to_a).to eq df1_b + [nil] * df2.size
      expect(df_concat[:c].to_a).to eq [nil] * df1.size + df2_c
    end
  end


  describe "#union" do
    let(:df1) do
      DaruLite::DataFrame.new({
        a: [1, 2, 3],
        b: [1, 2, 3]}
      )
    end
    let(:df2) do
      DaruLite::DataFrame.new({
        a: [4, 5, 6],
        c: [4, 5, 6]}
      )
    end
    let(:df3) do
      DaruLite::DataFrame.new({
        a: [4, 5, 6],
        c: [4, 5, 6]}
      )
    end

    shared_examples_for '#union' do
      it 'does not modify the original dataframes' do
        df1_a = df1[:a].to_a.dup
        df2_a = df2[:a].to_a.dup

        _ = df1.union df2
        expect(df1[:a].to_a).to eq df1_a
        expect(df2[:a].to_a).to eq df2_a
      end

      it 'creates a new dataframe that is a concatenation of the two dataframe arguments' do
        df1_a = df1[:a].to_a.dup
        df2_a = df2[:a].to_a.dup

        df_union = df1.union df2
        expect(df_union[:a].to_a).to eq df1_a + df2_a
      end

      it 'fills in missing vectors with nils' do
        df1_b = df1[:b].to_a.dup
        df2_c = df2[:c].to_a.dup

        df_union = df1.union df2
        expect(df_union[:b].to_a).to eq df1_b + [nil] * df2.size
        expect(df_union[:c].to_a).to eq [nil] * df1.size + df2_c
      end

      it 'overwrites part of the first dataframe if there are double indices' do
        vec = DaruLite::Vector.new({a: 4, b: nil, c: 4})
        expect(df1.union(df3).row[df1_df3_common_indice]).to eq vec
      end

      it 'concats the indices' do
        v1 = df1.index.to_a
        v2 = df2.index.to_a

        df_union = df1.union df2
        expect(df_union.index.to_a).to eq v1 + v2
      end

      it 'keeps the kind of index' do
        expect(df1.union(df3).index).to be_an_instance_of(df1.index.class)
      end
    end

    context 'with regular index' do
      let(:df1_df3_common_indice) { 5 }
      let(:df2_df3_common_indices) { [7, 9] }

      before do
        df1.index = [1, 3, df1_df3_common_indice]
        df2.index = [*df2_df3_common_indices, 11]
        df3.index = [df1_df3_common_indice, *df2_df3_common_indices]
      end

      it_behaves_like '#union'
    end

    context 'with multi index' do
      let(:df1_df3_common_indice) { [:c, 5] }
      let(:df2_df3_common_indices) { [[:a, 7],[:b, 9]] }

      before do
        df1.index = DaruLite::MultiIndex.from_tuples([[:a, 1], [:b, 3], df1_df3_common_indice])
        df2.index = DaruLite::MultiIndex.from_tuples([*df2_df3_common_indices, [:c, 11]])
        df3.index = DaruLite::MultiIndex.from_tuples([df1_df3_common_indice, *df2_df3_common_indices])
      end

      it_behaves_like '#union'
    end

    context 'with categorical index' do
      let(:df1_df3_common_indice) { :e }
      let(:df2_df3_common_indices) { %i[f g] }

      before do
        df1.index = DaruLite::CategoricalIndex.new([:a, :b, df1_df3_common_indice])
        df2.index = DaruLite::CategoricalIndex.new([*df2_df3_common_indices, :h])
        df3.index = DaruLite::CategoricalIndex.new([df1_df3_common_indice, *df2_df3_common_indices])
      end

      it_behaves_like '#union'
    end

    context 'with labels in both dataframes' do
      let(:left) { DaruLite::DataFrame.new({ v: %i[one five three] }, index: [1, 5, 3]) }

      it 'puts the overwriting rows last, under their own labels' do
        other = DaruLite::DataFrame.new({ v: %i[FIVE seven] }, index: [5, 7])
        df_union = left.union(other)

        expect(df_union.index.to_a).to eq [1, 3, 5, 7]
        expect(df_union[:v].to_a).to eq %i[one three FIVE seven]
        expect(df_union.row[5][:v]).to eq :FIVE
      end

      it 'keeps a single row of the first dataframe' do
        other = DaruLite::DataFrame.new({ v: %i[FIVE THREE] }, index: [5, 3])
        df_union = left.union(other)

        expect(df_union.index.to_a).to eq [1, 5, 3]
        expect(df_union[:v].to_a).to eq %i[one FIVE THREE]
      end

      it 'keeps no row of the first dataframe when the other has all its labels' do
        other = DaruLite::DataFrame.new({ v: %i[FIVE THREE ONE] }, index: [5, 3, 1])
        df_union = left.union(other)

        expect(df_union.index.to_a).to eq [5, 3, 1]
        expect(df_union[:v].to_a).to eq %i[FIVE THREE ONE]
      end

      it 'keeps every row of a label the first CategoricalIndex repeats' do
        left = DaruLite::DataFrame.new({ v: [1, 2, 3] }, index: DaruLite::CategoricalIndex.new(%i[x y x]))
        other = DaruLite::DataFrame.new({ v: [4, 5] }, index: DaruLite::CategoricalIndex.new(%i[y z]))
        df_union = left.union(other)

        expect(df_union.index).to eq DaruLite::CategoricalIndex.new(%i[x x y z])
        expect(df_union[:v].to_a).to eq [1, 3, 4, 5]
      end

      it 'keeps no row of the first dataframe when the other has all its MultiIndex labels' do
        index = DaruLite::MultiIndex.from_tuples([[:a, 1], [:b, 1]])
        left = DaruLite::DataFrame.new({ v: [1, 2] }, index: index)
        other = DaruLite::DataFrame.new({ v: [3, 4] }, index: index.dup)
        df_union = left.union(other)

        expect(df_union.index).to eq index
        expect(df_union[:v].to_a).to eq [3, 4]
      end

      it 'keeps the name of the first index' do
        left.index.name = 'id'
        other = DaruLite::DataFrame.new({ v: %i[FIVE seven] }, index: [5, 7])

        expect(left.union(other).index.name).to eq 'id'
      end
    end
  end
end
