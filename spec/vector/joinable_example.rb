shared_examples_for 'a joinable Vector' do |dtype|
  describe "#concat" do
    let(:vector) do
      DaruLite::Vector.new(
        [1, 2, 3, 4, 5],
        name: :yoga,
        index: [:warwick, :thompson, :jackson, :fender, :esp],
        dtype:
      )
    end

    it "concatenates a new element at the end of vector with index" do
      vector.concat(6, :ibanez)

      expect(vector.index)   .to eq(
        DaruLite::Index.new([:warwick, :thompson, :jackson, :fender, :esp, :ibanez]))
      expect(vector[:ibanez]).to eq(6)
      expect(vector[5])      .to eq(6)
    end

    it "keeps an index that repeats a label" do
      vector = DaruLite::Vector.new([1, 2], index: DaruLite::CategoricalIndex.new([:a, :a]))
      vector.concat(3, :b)

      expect(vector.to_a).to eq([1, 2, 3])
      expect(vector.index).to eq(DaruLite::CategoricalIndex.new([:a, :a, :b]))
    end

    it "keeps the index name" do
      vector.index.name = :guitars
      vector.concat(6, :ibanez)

      expect(vector.index.name).to eq(:guitars)
    end

    it "raises error if index not specified" do
      expect { vector.concat(6) }.to raise_error
    end
  end
end
