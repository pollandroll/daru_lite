RSpec::Matchers.define :be_boolean do
  match do |actual|
    expect(actual.is_a?(TrueClass) || actual.is_a?(FalseClass)).to be true
  end
end

# Whether an Index has built its label-to-position Hash, which it does on the first label lookup that needs it
RSpec::Matchers.define :have_built_label_lookup do
  match do |index|
    index.instance_variable_get(:@label_positions).built?
  end
end

RSpec::Matchers.define_negated_matcher :not_have_built_label_lookup, :have_built_label_lookup
