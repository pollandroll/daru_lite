describe DaruLite::ArrayHelper do
  context '#recode_repeated' do
    let(:source) { [1,'a',1,'a','b',:c,2] }
    subject { described_class.recode_repeated(source) }

    it { is_expected.to eq ['1_1','a_1', '1_2','a_2','b',:c,2] }

    context 'when a recoded name is already in use' do
      let(:source) { [:a, :a_1, :a, 'b', 'b_2', 'b'] }

      it 'skips it' do
        is_expected.to eq [:a_2, :a_1, :a_3, 'b_1', 'b_2', 'b_3']
      end
    end

    context 'when a repeated name looks like a recoded one' do
      let(:source) { [:a, :a, :a_1, :a_1] }

      it { is_expected.to eq [:a_1, :a_2, :a_1_1, :a_1_2] }
    end
  end
end
