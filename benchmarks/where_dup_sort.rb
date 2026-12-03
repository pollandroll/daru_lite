$:.unshift File.expand_path("../../lib", __FILE__)

require 'benchmark'
require 'daru_lite'

# Shapes from crosstab-style reporting code: a long input table filtered many times with #where,
# and a small wide result table (MultiIndex columns) that gets copied and sorted.
srand 1

input = DaruLite::DataFrame.rows(
  Array.new(1040) do |i|
    [1, "answer#{i % 40}", "segment#{i % 26}", i < 1000 ? 'results' : 'bases', rand(100).to_f, rand(100), 'item', 'item']
  end,
  order: %w[iteration_id row_label column_label output weighted_count raw_count row_klass column_klass]
)

answers = DaruLite::DataFrame.rows(
  Array.new(10_000) { |i| [i % 50, "variable#{i / 50}", rand(5)] },
  order: %w[interview_id variable value]
)

columns = DaruLite::MultiIndex.from_tuples(
  %i[weighted_count percentage raw_count].product(Array.new(26) { |i| "segment#{i}" })
)
table = DaruLite::DataFrame.new(
  Array.new(columns.size) { Array.new(41) { rand(100) } },
  order: columns,
  index: [:base] + Array.new(40) { |i| "answer#{i}" }
)

Benchmark.bm(44) do |x|
  x.report("where on 1040x8, x100") { 100.times { input.where(input['output'].eq('bases')) } }

  x.report("where per row label, x40") do
    40.times { |i| input.where(input['row_label'].eq("answer#{i}") & input['output'].eq('bases')) }
  end

  x.report("where per interview on 10000x3, x250") do
    50.times { |id| 5.times { answers.where(answers['interview_id'].eq(id)) } }
  end

  x.report("dup 41x78, x100") { 100.times { table.dup } }

  x.report("sort 41x78, x100") { 100.times { table.sort([[:weighted_count, 'segment0']]) } }
end

#                      ==== Benchmarks ====
#
# Ruby 4.0, Apple Silicon.
#                                                    user     system      total        real
# Before (0.5.0 + #70):
# where on 1040x8, x100                          0.046598   0.000351   0.046949 (  0.046987)
# where per row label, x40                       0.021846   0.000123   0.021969 (  0.021975)
# where per interview on 10000x3, x250           0.476003   0.002514   0.478517 (  0.478715)
# dup 41x78, x100                                0.076848   0.000565   0.077413 (  0.077430)
# sort 41x78, x100                               0.165181   0.001206   0.166387 (  0.176602)
#
# After computing where's positions and index once, single-copy dup sharing one index copy, and
# values-only reorder in sort!:
# where on 1040x8, x100                          0.007916   0.000150   0.008066 (  0.008076)
# where per row label, x40                       0.006953   0.000106   0.007059 (  0.007062)
# where per interview on 10000x3, x250           0.155597   0.001658   0.157255 (  0.157299)
# dup 41x78, x100                                0.008646   0.000285   0.008931 (  0.008932)
# sort 41x78, x100                               0.032968   0.000219   0.033187 (  0.033286)
