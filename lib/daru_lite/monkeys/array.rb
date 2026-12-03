class Array
  def daru_lite_vector(name = nil, index = nil, dtype = :array)
    DaruLite.deprecation_warning(
      'Array#daru_lite_vector and Array#dv will be removed in a future release, use DaruLite::Vector.new instead'
    )
    DaruLite::Vector.new self, name: name, index: index, dtype: (dtype unless dtype == :array)
  end

  alias dv daru_lite_vector

  def to_index
    DaruLite.deprecation_warning('Array#to_index will be removed in a future release, use DaruLite::Index.new instead')
    DaruLite::Index.new self
  end
end
