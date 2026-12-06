$:.unshift File.expand_path("../../lib", __FILE__)

require 'benchmark'
require 'daru_lite'

# Check scaling
base_n = 10000
0.upto(2) do |iscale|
  n = base_n * 2**iscale
  keys = (1..(n)).to_a
  base_data = { idx: 1.upto(n).to_a, keys: 1.upto(n).map { |v| keys[Random.rand(n)]}}
  lookup_hash = keys.map { |k| [k, k * 100]}.to_h

  base_data_df = DaruLite::DataFrame.new(base_data)
  lookup_df = DaruLite::DataFrame.new({ keys: lookup_hash.keys, values: lookup_hash.values })

  Benchmark.bm do |bm|
    bm.report("Inner join (n=#{n})") do
      base_data_df.join(lookup_df, on: [:keys], how: :inner)
    end

    bm.report("Outer join (n=#{n})") do
      base_data_df.join(lookup_df, on: [:keys], how: :outer)
    end
  end
end

# Many rows joined to a small lookup table on one Integer key
srand(42)
n = 200_000
m = 1_000
many_df = DaruLite::DataFrame.new({
  key: Array.new(n) { Random.rand(1..m) }, value: Array.new(n) { Random.rand }, label: Array.new(n) { |i| "row#{i}" }
})
lookup_df = DaruLite::DataFrame.new({ key: (1..m).to_a, price: Array.new(m) { Random.rand }, code: (1..m).to_a })

Benchmark.bm(32) do |bm|
  %i[inner left outer].each do |how|
    bm.report("#{how} join (#{n} x #{m} rows)") { many_df.join(lookup_df, on: [:key], how: how) }
  end
end

#                   ===== Benchmarks (hash join) =====
# System: Apple M3, Ruby 4.0
#
#                           user     system      total        real
# Inner join (n=10000)  0.008823   0.000105   0.008928 (  0.008926)
# Outer join (n=10000)  0.008299   0.000234   0.008533 (  0.008533)
# Inner join (n=20000)  0.017495   0.000489   0.017984 (  0.018110)
# Outer join (n=20000)  0.017941   0.000386   0.018327 (  0.018435)
# Inner join (n=40000)  0.033140   0.000672   0.033812 (  0.033816)
# Outer join (n=40000)  0.036549   0.000384   0.036933 (  0.037000)
#                                        user     system      total        real
# inner join (200000 x 1000 rows)    0.048848   0.003275   0.052123 (  0.052182)
# left join (200000 x 1000 rows)     0.044517   0.001638   0.046155 (  0.046185)
# outer join (200000 x 1000 rows)    0.050404   0.000710   0.051114 (  0.051149)
#
#                   ===== Prior Benchmarks (sort-merge of one Hash per row), same system =====
#                           user     system      total        real
# Inner join (n=10000)  0.094082   0.001649   0.095731 (  0.096700)
# Outer join (n=10000)  0.093075   0.001215   0.094290 (  0.095434)
# Inner join (n=20000)  0.197301   0.002446   0.199747 (  0.201650)
# Outer join (n=20000)  0.199148   0.001879   0.201027 (  0.202561)
# Inner join (n=40000)  0.438967   0.007196   0.446163 (  0.461323)
# Outer join (n=40000)  0.457604   0.005570   0.463174 (  0.469259)
#                                        user     system      total        real
# inner join (200000 x 1000 rows)    1.750498   0.026623   1.777121 (  1.838408)
# left join (200000 x 1000 rows)     1.699206   0.018836   1.718042 (  1.749795)
# outer join (200000 x 1000 rows)    1.628737   0.011159   1.639896 (  1.648110)

#                   ===== Older Benchmarks (sort-merge) =====
# System: MacBook Pro Mid 2014 3GHz Core i7
#
#       user     system      total        real
#Inner join (n=10000)  0.170000   0.000000   0.170000 (  0.182254)
#Outer join (n=10000)  0.200000   0.000000   0.200000 (  0.203022)
#       user     system      total        real
#Inner join (n=20000)  0.380000   0.000000   0.380000 (  0.387600)
#Outer join (n=20000)  0.410000   0.000000   0.410000 (  0.415644)
#       user     system      total        real
#Inner join (n=40000)  0.720000   0.010000   0.730000 (  0.743787)
#Outer join (n=40000)  0.810000   0.010000   0.820000 (  0.840871)


#                   ===== Prior Benchmarks (Daru 0.1.2 - prior to sorted merge algorithm) =====
# Note that the n here is 10x smaller than above
#       user     system      total        real
#Inner join (n=1000)  0.170000   0.010000   0.180000 (  0.175585)
#Outer join (n=1000)  0.990000   0.000000   0.990000 (  1.004305)
#       user     system      total        real
#Inner join (n=2000)  0.440000   0.010000   0.450000 (  0.446748)
#Outer join (n=2000)  3.880000   0.010000   3.890000 (  3.926399)
#       user     system      total        real
#Inner join (n=4000)  1.670000   0.010000   1.680000 (  1.680742)
#Outer join (n=4000) 15.640000   0.060000  15.700000 ( 15.855202)
