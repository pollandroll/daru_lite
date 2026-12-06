describe DaruLite::DataFrame do
  context "#join" do
    before do
      @left = DaruLite::DataFrame.new({
        :id   => [1,2,3,4],
        :name => ['Pirate', 'Monkey', 'Ninja', 'Spaghetti']
      })
      @right = DaruLite::DataFrame.new({
        :id => [1,2,3,4],
        :name => ['Rutabaga', 'Pirate', 'Darth Vader', 'Ninja']
      })
      @right_many = DaruLite::DataFrame.new({
        :id => [1,1,1,1],
        :name => ['Rutabaga', 'Pirate', 'Darth Vader', 'Ninja']
      })
      @empty = DaruLite::DataFrame.new({
        :id => [],
        :name => []
      })
    end

    it "performs an inner join of two dataframes" do
      answer = DaruLite::DataFrame.new({
        :id_1   => [3,1],
        :name => ['Ninja', 'Pirate'],
        :id_2   => [4,2]
      }, order: [:id_1, :name, :id_2])
      expect(@left.join(@right, how: :inner, on: [:name])).to eq(answer)
    end

    it "performs an inner join of two dataframes that has one to many mapping" do
      answer = DaruLite::DataFrame.new({
        :name_1 => ['Pirate', 'Pirate', 'Pirate', 'Pirate'],
        :id => [1,1,1,1],
        :name_2 => ['Rutabaga', 'Pirate', 'Darth Vader', 'Ninja']
      }, order: [:name_1, :id, :name_2])
      expect(@left.join(@right_many, how: :inner, on: [:id])).to eq(answer)
    end

    it "performs an inner join of two dataframes that has many to one mapping" do
      left_many = @right_many
      right = @left

      answer = DaruLite::DataFrame.new({
        :name_2 => ['Pirate', 'Pirate', 'Pirate', 'Pirate'],
        :id => [1,1,1,1],
        :name_1 => ['Rutabaga', 'Pirate', 'Darth Vader', 'Ninja']
      }, order: [:name_1, :id, :name_2])
      expect(left_many.join(right, how: :inner, on: [:id])).to eq(answer)
    end

    it "performs an inner join of two dataframes that has many to many mapping" do
      @left[:id].recode! { |v| v == 2 ? 1 : v }
      answer = DaruLite::DataFrame.new({
        :name_1 => ['Pirate', 'Pirate', 'Pirate', 'Pirate', 'Monkey', 'Monkey', 'Monkey', 'Monkey'],
        :id => [1,1,1,1,1,1,1,1],
        :name_2 => ['Rutabaga', 'Pirate', 'Darth Vader', 'Ninja', 'Rutabaga', 'Pirate', 'Darth Vader', 'Ninja']
      }, order: [:name_1, :id, :name_2])
      expect(@left.join(@right_many, how: :inner, on: [:id])).to eq(answer)
    end

    it "performs a full outer join" do
      answer = DaruLite::DataFrame.new({
        :id_1 => [nil,2,3,1,nil,4],
        :name => ["Darth Vader", "Monkey", "Ninja", "Pirate", "Rutabaga", "Spaghetti"],
        :id_2 => [3,nil,4,2,1,nil]
      }, order: [:id_1, :name, :id_2])
      expect(@left.join(@right, how: :outer, on: [:name])).to eq(answer)
    end

    it "adds a left/right indicator" do
      answer = DaruLite::DataFrame.new({
        :id_1 => [nil,2,3,1,nil,4],
        :name => ["Darth Vader", "Monkey", "Ninja", "Pirate", "Rutabaga", "Spaghetti"],
        :id_2 => [3,nil,4,2,1,nil]
      }, order: [:id_1, :name, :id_2])

      outer = @left.join(@right, how: :outer, on: [:name], indicator: :my_indicator)
      expect(outer[:my_indicator].to_a).to eq [:right_only, :left_only, :both, :both, :right_only, :left_only]
    end


    it "performs a full outer join when the right join keys have nils" do
      @right[:name].recode! { |v| v == 'Rutabaga' ? nil : v }
      answer = DaruLite::DataFrame.new({
        :id_1 => [nil, nil,2,3,1,4],
        :name => [nil, "Darth Vader", "Monkey", "Ninja", "Pirate", "Spaghetti"],
        :id_2 => [1,3,nil,4,2,nil]
      }, order: [:id_1, :name, :id_2])
      expect(@left.join(@right, how: :outer, on: [:name])).to eq(answer)
    end

    it "performs a full outer join when the left join keys have nils" do
      @left[:name].recode! { |v| v == 'Monkey' ? nil : v }
      answer = DaruLite::DataFrame.new({
        :id_1 => [2,nil,3,1,nil,4],
        :name => [nil, "Darth Vader", "Ninja", "Pirate", "Rutabaga", "Spaghetti"],
        :id_2 => [nil,3,4,2,1,nil]
      }, order: [:id_1, :name, :id_2])
      expect(@left.join(@right, how: :outer, on: [:name])).to eq(answer)
    end

    it "performs a full outer join when both left and right join keys have nils" do
      @left[:name].recode! { |v| v == 'Monkey' ? nil : v }
      @right[:name].recode! { |v| v == 'Rutabaga' ? nil : v }

      answer = DaruLite::DataFrame.new({
        :id_1 => [nil,2,nil,3,1,4],
        :name => [nil, nil, "Darth Vader", "Ninja", "Pirate", "Spaghetti"],
        :id_2 => [1,nil,3,4,2,nil]
      }, order: [:id_1, :name, :id_2])
      expect(@left.join(@right, how: :outer, on: [:name])).to eq(answer)
    end

    it "performs a left outer join" do
      answer = DaruLite::DataFrame.new({
        :id_1 => [2,3,1,4],
        :name => ["Monkey", "Ninja", "Pirate", "Spaghetti"],
        :id_2 => [nil,4,2,nil]
      }, order: [:id_1, :name, :id_2])
      expect(@left.join(@right, how: :left, on: [:name])).to eq(answer)
    end

    it "performs a left join with an empty dataframe" do

      answer = DaruLite::DataFrame.new({
        :id_1 => [2,3,1,4],
        :name => ["Monkey", "Ninja", "Pirate", "Spaghetti"],
        :id_2 => [nil,nil,nil,nil]
      }, order: [:id_1, :name, :id_2])

      expect(@left.join(@empty, how: :left, on: [:name])).to eq(answer)
    end

    it "performs a right outer join" do
      answer = DaruLite::DataFrame.new({
        :id_1 => [nil,3,1,nil],
        :name => ["Darth Vader", "Ninja", "Pirate", "Rutabaga"],
        :id_2 => [3,4,2,1]
      }, order: [:id_1, :name, :id_2])
      expect(@left.join(@right, how: :right, on: [:name])).to eq(answer)
    end

    it "doesn't convert false into nil when joining boolean values" do
      left = DaruLite::DataFrame.new({ key: [1,2,3], left_value: [true, false, true] })
      right = DaruLite::DataFrame.new({ key: [1,2,3], right_value: [true, false, true] })

      answer = DaruLite::DataFrame.new({
        left_value: [true, false, true],
        key: [1,2,3],
        right_value: [true, false, true]
      }, order: [:left_value, :key, :right_value] )

      expect(left.join(right, on: [:key], how: :inner)).to eq answer
    end

    it "adds the indicator to a join that drops unmatched rows" do
      left = @left.join(@right, how: :left, on: [:name], indicator: :my_indicator)
      expect(left[:my_indicator].to_a).to eq [:left_only, :both, :both, :left_only]

      inner = @left.join(@right, how: :inner, on: [:name], indicator: :my_indicator)
      expect(inner[:my_indicator].to_a).to eq [:both, :both]
    end

    it "matches Integer and Float keys that are equal" do
      left = DaruLite::DataFrame.new({ key: [1, 2.5, 3], a: [:x, :y, :z] })
      right = DaruLite::DataFrame.new({ key: [3.0, 2.5, 1.0], b: [:p, :q, :r] })

      answer = DaruLite::DataFrame.new({
        a: [:x, :y, :z],
        key: [1, 2.5, 3],
        b: [:r, :q, :p]
      }, order: [:a, :key, :b])
      expect(left.join(right, how: :inner, on: [:key])).to eq answer
    end

    it "does not match Rational or BigDecimal keys that only round to the same Float" do
      left = DaruLite::DataFrame.new({ key: [Rational(1, 3), BigDecimal('0.1000000000000000000001')], a: [1, 2] })
      right = DaruLite::DataFrame.new({ key: [Rational(1, 3) + Rational(1, 10**30), BigDecimal('0.1')], b: [3, 4] })

      expect(left.join(right, how: :inner, on: [:key]).nrows).to eq 0
    end

    it "matches Complex and Array keys that are == to the other side's" do
      left = DaruLite::DataFrame.new({ key: [Complex(1, 0)], a: [:x] })
      right = DaruLite::DataFrame.new({ key: [1], b: [:p] })
      expect(left.join(right, how: :inner, on: [:key])[:b].to_a).to eq [:p]

      left = DaruLite::DataFrame.new({ key: [[2]], a: [:y] })
      right = DaruLite::DataFrame.new({ key: [[2.0]], b: [:q] })
      expect(left.join(right, how: :inner, on: [:key])[:b].to_a).to eq [:q]
    end

    it "pairs every row with every row when :on is empty" do
      right = DaruLite::DataFrame.new({ key: [7, 8], other: [:p, :q] })

      joined = @left.join(right, how: :inner, on: [])
      expect(joined.nrows).to eq 8
      expect(joined[:other].to_a).to eq [:p, :q] * 4
    end

    it "keeps the order of the rows that share a key" do
      left = DaruLite::DataFrame.new({ key: Array.new(40) { |i| i % 2 }, a: (0...40).to_a })
      right = DaruLite::DataFrame.new({ key: [1, 0], b: [:one, :zero] })

      joined = left.join(right, how: :inner, on: [:key])
      expect(joined[:a].to_a).to eq((0...40).step(2).to_a + (1...40).step(2).to_a)
    end

    it "raises if :on field are absent in one of dataframes" do
      @right.vectors = DaruLite::Index.new [:id, :other_name]
      expect { @left.join(@right, how: :right, on: [:name]) }.to \
        raise_error(ArgumentError, /Both dataframes expected .* :name/)

      expect { @left.join(@right, how: :right, on: [:other_name]) }.to \
        raise_error(ArgumentError, /Both dataframes expected .* :other_name/)
    end

    it "is able to join by several :on fields" do
      @left.gender = ['m', 'f', 'm', nil]
      @right.gender = ['m', 'm', nil, 'f']

      answer = DaruLite::DataFrame.new({
        id_1: [1],
        name: ['Pirate'],
        gender: ['m'],
        id_2: [2]
      }, order: [:id_1, :name, :gender, :id_2])
      expect(@left.join(@right, how: :inner, on: [:name, :gender])).to eq(answer)
    end
  end
end
