# 0.6.0
**Upgrading from 0.5.0.** This release has many breaking changes, marked `[Breaking change]` below. These are the
ones most likely to affect existing code:
* Removed APIs: `DaruLite::Accessors::ArrayWrapper` (`vector.data` is now the Array, so replace `vector.data.data`
  with `vector.data`), the `Array`, `Hash`, `Range` and `Matrix` core extensions deprecated in 0.4.0 (`#dv`,
  `#daru_lite_vector`, `#to_index`, `Matrix#elementwise_division`), and `DataFrame#compute` with a String
* Category vectors are now `DaruLite::CategoryVector`, a subclass of `Vector`. Code checking `instance_of?` or
  `#class`, or relying on the removed `DaruLite::Category` module, must change. Missing values are no longer a
  category, and arithmetic and numeric statistics on a category vector raise `TypeError`
* `MultiIndex`: a bare Integer the first level holds is read as a label, not a position (use `#at` for positions),
  an Integer position the index does not hold raises `IndexError`, `MultiIndex.new` refuses invalid labels, and
  `#key` returns `nil` outside the index
* Label ranges raise `IndexError` for a bound that is not a label of an unsorted index, and always return a
  vector, a dataframe or an Array, even when they cover a single label
* `#at` and `#set_at` raise for a negative position before the start and for a position that is not an Integer
* `DataFrame.new` aligns vectors on the given `:index` by label; `Vector.new` from a Vector keeps its index;
  arithmetic between equal indexes pairs values by position and keeps the index order
* Labels repeated by a `CategoricalIndex` or a `MultiIndex` act on every matching vector or row, as in pandas
* `DataFrame#sort` no longer hides errors raised by a `by:` block
* Results change for `DataFrame#cov`, `#corr`, `#union` and `#bootstrap`, which gave wrong results before

**All changes:**
* Fixed `MultiIndex#[]`, `#pos`, `#valid?` and `#positions_for` on a key of three values or more whose first
  values never go together, such as `[:a, :two, :bar]` when no tuple starts with `[:a, :two]`: they matched every
  tuple holding the remaining values, so `DataFrame#[]` returned other vectors, and `DataFrame#[]=`,
  `DataFrame#row[]=` and `Vector#[]=` overwrote them. The same happened with a level value no tuple holds, in an
  index built with `MultiIndex.new`. `#positions_for` returns `[]`, `#valid?` is false, and `#[]` and `#pos`
  raise `IndexError`; `DataFrame#[]=` and `#row[]=` add the tuple as a new vector or row, and `Vector#[]=`
  raises `IndexError`
* Fixed `MultiIndex#include?` raising `NoMethodError` for a tuple longer than the levels, a Range or an
  Enumerator: it is false. `DataFrame#delete_vector` with a Range, on a `MultiIndex` of vectors, raises
  `IndexError` like on an `Index`
* Fixed `MultiIndex#[]` with a Range that has no end or runs past the last tuple, and so `Vector#[]` and
  `DataFrame#row[]` on a `MultiIndex`: `vector[1..]` never returned and `vector[1..9]` raised `TypeError`.
  The Range stops at the last tuple, as on an `Index`. With a Range inside an Array, such as `pos([5..9])`,
  `#pos` raises `IndexError` and `#valid?` is false; they raised `TypeError` or `ArgumentError`
* Fixed `MultiIndex#pos` and `#include?` on a tuple holding an Array as a value, such as `[[:a, :b], :x]`:
  `#include?` did not find it, and `#pos` raised `IndexError` when the index repeats it
* Faster `MultiIndex` lookups by an incomplete tuple: `#positions_for` and `#include?` scanned every label for
  each new key, and `#include?` on every call. 400 different keys on an index of 20,000 tuples take 2.3 ms
  instead of 500 ms. A single lookup on an index that is not asked again takes longer, 2.2 ms instead of 1 ms
* `MultiIndex#pos` and `#valid?` no longer build an index to throw it away when a key matches several tuples.
  For a key matching 45 tuples out of 2,000, `#pos` takes 0.5 µs instead of 74 µs, `vector[key] = value`
  1.7 µs instead of 75 µs, and `#[]` 26 µs instead of 72 µs
* Faster `DataFrame#reindex` on a `MultiIndex`, which looks each label up once instead of twice: 0.57 µs per row
  instead of 1.1 µs on an index of 20,000 tuples over 3 levels, like the figures below. Giving a frame a `Vector`
  on another `MultiIndex` (`df[:name] = vector`) takes 0.58 µs per row instead of 1.21 µs
* Faster `DataFrame#row[]=` on a row the frame holds: the row is looked up once for the frame, not twice in each
  vector. With 5 vectors, 4.4 µs instead of 11.7 µs on a `MultiIndex` and 2.9 µs instead of 5.8 µs on an `Index`
* Faster `MultiIndex#subset`, and so `Vector#[]` and `DataFrame#row[]`, with an incomplete tuple: the levels left
  are read from the positions, where an index of the whole tuples was built first. For 10 matching tuples,
  `#subset` takes 3.6 µs instead of 13.5 µs and `Vector#[]` 5.1 µs instead of 15.2 µs. With 1,000 positions,
  `#subset` takes 0.28 ms instead of 1.27 ms
* Faster `MultiIndex#key`, 0.32 µs instead of 1.0 µs, and `#to_a`, 2.0 ms instead of 2.14 ms: each level is
  decoded in one pass
* Faster `MultiIndex#pos` with an Integer the first level holds, which read the key twice: 0.52 µs instead of 1.08 µs
* Faster `Vector#==`, which listed every label of the index again for each value: 1.3 ms instead of 1.6 s on a
  `MultiIndex` of 4,000 tuples, and 1.6 ms instead of 8.2 ms on an `Index` of 20,000 labels
* [Breaking change] `MultiIndex#pos` and `#[]` raise `IndexError` for an Integer position the index does not
  hold, and `#valid?` is false, as on an `Index`; they returned the Integer whatever its value. `vector[99] = 5`
  on a `MultiIndex` of 3 tuples left 100 values under 3 tuples, and `df.row[99] = values` did the same to every
  vector: both raise `IndexError` and change nothing, and `vector[99]` raises instead of returning `nil`
* [Breaking change] `MultiIndex#pos`, `#valid?` and `#subset` read a bare Integer the first level holds as a
  value, like `#[]` and like an `Index`; they read it as a position. With tuples `[7, :x]`, `[:a, :y]` and
  `[7, :z]`, `vector[7]` returns the two values under `7` and `vector[7, :z]` the third; both raised or returned
  `nil`. On a `MultiIndex` whose first level holds small Integers, `vector[1]` is now the values under `1`, not
  the value at position 1: use `Vector#at` for a position. An Integer no tuple starts with is still a position
* [Breaking change] `MultiIndex.new` raises `ArgumentError` for a label that is not a position in its level: a
  negative one, one past the last value, or one that is not an Integer. It accepted them, and lookups then matched
  tuples the key does not name. `MultiIndex.from_tuples` and `.from_arrays` build their own labels and skip the check
* [Breaking change] `Vector.new` keeps a copy of the index of a Vector it is built from;
  it numbered the values from 0. An `index:` still relabels the values by position. A category vector built from a Vector keeps that index too,
  and one built from a Hash takes the keys as its index; it stored `[key, value]` pairs as its values
* [Breaking change] `Vector` and `DataFrame` arithmetic between equal indexes pairs the values by position and keeps
  the index and its order; it sorted the labels. This fixes arithmetic on an index that repeats a
  label, such as a `CategoricalIndex`: `Vector` raised `SystemStackError` and `DataFrame` gave wrong rows. Between
  different indexes, a label one side repeats gives a row for each of its values, paired with the other side's
  value; a label both sides repeat raises `ArgumentError`
* Fixed `Vector` and `DataFrame` arithmetic on labels that mix Strings and Integers: it raised `NoMethodError` or
  `ArgumentError`. They sort with numbers first, in numeric order, then the other labels as Strings
* `MultiIndex.from_tuples` accepts a Vector of tuples
* Fixed `DataFrame#[]=` raising `TypeError` when it adds a new tuple to an empty DataFrame with a `MultiIndex` of
  vectors: the tuple was joined into one String before it was added to the vectors
* Fixed `CategoricalIndex.new` and category vectors built from a Vector with a non-default index: they took the
  vector's labels for positions, so `pos`, `reindex`, `index_of` and row lookups failed or read the wrong rows
* [Breaking change] `DataFrame#sort` and `#sort!` no longer rescue every error a `by:` block raises: only an error
  on a nil value is turned into a nil key, and only with `handle_nils: true`. A block that raises on any other
  value, or on a nil without `handle_nils`, now raises instead of leaving those rows in a silent, arbitrary order
* `DataFrame#sort` and `#sort!` give a `by:` block a category vector's values; it got their integer codes, so a
  block like `->(s) { s.length }` raised, was rescued, and left the rows unsorted
* `DataFrame#sort` and `#sort!` are several times faster on large frames (6 to 11 times in our benchmarks,
  depending on the columns): each row's sort key is built once instead of on every comparison, so a `by:` block
  is now called once per row
* Fixed `Vector#delete_at` and `#concat` on a category vector with a `CategoricalIndex` that repeats a label:
  they left an index shorter than the values. `Vector#concat` on such an index overwrote a value instead of
  appending one. Both keep the index's class and name
* A category vector stores every NaN as `Float::NAN`, so `#count`, `#count_values`, `#include_values?`,
  `#positions`, `#reject_values` and `#replace_values` find NaN values whichever NaN object they are given; each
  NaN computed or parsed was its own key, which none of them found. `CategoricalIndex#include?`, `#pos` and `#[]`
  find a NaN label the same way, and so does a category vector loaded with `Marshal.load`
* `Index#add` and `MultiIndex#add` keep the index's name: `Index#add` on a named index
  returned an unnamed one, and `MultiIndex#add` an unnamed `MultiIndex`. A tuple added to an empty named `Index`
  still makes an unnamed `MultiIndex`
* `#lt`, `#lteq`, `#mt`, `#mteq` (and `#<`, `#<=`, `#>`, `#>=`) of a category vector rank the other vector's values
  by this vector's categories, and `#eq` and `#not_eq` compare values: they compared the codes of each vector's own
  categories. Comparing with a vector that is not a category vector now works instead of raising `NoMethodError`,
  and comparing with a vector of another size raises `SizeError`. A value equal to a category under `==` ranks as
  it (`2.0` as `2`). As in pandas, no value is equal to a missing value (nil or NaN), a missing value included:
  `#eq` with one is false and `#not_eq` true
* Fixed `Vector#sample_with_replacement` and `#sample_without_replacement` on a vector with a missing value: they
  never drew one value and drew another twice as often, and without replacement could return a value twice
* [Breaking change] `DataFrame.new` aligns vectors on the given `:index` by label, as pandas does, with nil where a
  vector lacks a label, whether or not the vectors share one index. Vectors that shared an index kept it under an
  `:index` with other labels, so the values stayed in their order and looking one up by the frame's labels raised
  `IndexError`. A vector that has none of the labels of the `:index` raises `ArgumentError`, where pandas would make
  it all missing: give the vector that index, or pass its values as an Array to take them by position. With
  `clone: false`, aligned columns are copies, so the caller's vectors keep their index
* Fixed `DataFrame#[]=` on an empty DataFrame sharing the inserted vector's values, so that changing the column
  changed the vector
* `DataFrame#concat` and `#join` keep a category vector one when every source of the column is a category vector
  with the same categories and order flag (in the same order when ordered), as pandas does; otherwise the column is
  a plain `Vector`. They always made it a `Vector`
* `DataFrame.new` with a Hash that mixes vectors and arrays keeps a category vector one, padded with nil to the
  index's size like an array: it made it a `Vector`
* Deprecated `DataFrame#update`, which raised `NoMethodError` when `DaruLite.lazy_update` was set: it now does
  nothing, and `DaruLite.lazy_update` has no effect
* `DataFrame#join` is about 35 times faster (0.05s instead of 1.7s to join 200,000 rows to 1,000 on one
  Integer key). Rows come out in the same key order; rows that share a key now keep their order in their
  DataFrame instead of an arbitrary one
* Fixed `DataFrame#join` with `indicator:` raising `NoMethodError` for an inner, left or right join that drops
  unmatched rows, and with several `on:` vectors raising `NoMethodError` when a later vector held NaN in keys that
  an earlier vector already ordered. A NaN key next to another number in the same vector still raises
* `DataFrame#join` matches a Rational or BigDecimal key with a Float key only when the Float is exactly that
  number: `BigDecimal('0.1')` and `Rational(1, 10)` no longer match `0.1`, which is not exactly one tenth
* [Breaking change] Removed `DaruLite::Accessors::ArrayWrapper`. `Vector#data` now returns the Array of the
  vector's values: replace `vector.data.data` with `vector.data`. The wrapper's `mean`, `sum`, `product`, `max` and
  `min`, which skipped missing values, are gone with it: call them on the vector instead
* [Breaking change] Removed the methods deprecated in 0.4.0: `Array#daru_lite_vector`, `Array#dv` and
  `Range#daru_lite_vector`, `Range#dv` (use `DaruLite::Vector.new`), `Hash#daru_lite_vector` and `Hash#dv`
  (use `DaruLite::Vector.new(hash.values.first, name: hash.keys.first)`), `Array#to_index` and `Range#to_index`
  (use `DaruLite::Index.new`) and `Matrix#elementwise_division` (use `Matrix#combine`).
  daru Lite no longer patches `Array`, `Hash`, `Range` or `Matrix`
* [Breaking change] `DataFrame#compute` no longer accepts a String, which it `eval`'ed: pass a block instead
* Deprecated the `:dtype` option of `Vector.new`, the `dtype` argument of `Vector#recode` and `#recode!`, and
  `Vector#cast`, `#dtype` and `#nm_dtype`. Vectors always store an Array, so they have no effect; any dtype other
  than `:array` still raises `ArgumentError`
* Fixed `Vector#delete_if` keeping every value, with an empty index, when the block deletes all of them. A
  `MultiIndex` stays a `MultiIndex`, and `MultiIndex#reorder` with no positions returns an empty one
* Fixed `GroupBy#get_group` and `#reduce` reading the rows at the positions given by the row labels, which
  returned empty or wrong rows, or raised `IndexError`, for a DataFrame whose index is not `0...n`
* `DataFrame#get_sub_dataframe` with a single row keeps the index kind (a `MultiIndex` stays one) and the
  DataFrame's name, like it does for several rows, instead of transposing the row
* Fixed `Vector#where`, `#apply_where` and `DataFrame#where` returning an unordered vector for an ordered
  category vector, so `sort`, `min` and `max` raised on the result. The result also keeps the source's
  `base_category` and `coding_scheme`
* `DataFrame#keep_vector_if` keeps an empty `MultiIndex`, with its levels, when no vector is kept, like
  `Vector#delete_if`; it returned a plain `Index`. Adding a vector to that frame now follows the `MultiIndex`
  rules (a tuple name) instead of the plain `Index` ones. `MultiIndex#delete_at` returns an empty `MultiIndex`
  when it deletes the last element, so `DataFrame#delete_vector`, `#keep_row_if` and
  `Vector#delete_at_position` no longer raise `ArgumentError` when they empty a `MultiIndex`
* `MultiIndex#empty?` is true for an index with no labels, even when it keeps its levels, and such an index can
  be inspected. `MultiIndex#to_df` names the vectors by level position when the index has no name, and gives a frame
  with no rows for an empty index; both raised `NoMethodError`
* `DataFrame#keep_vector_if` keeps the level names of a `MultiIndex` of vectors, like pandas
* `Vector#delete_if` and `#keep_if` keep the index type and name, like pandas: a `MultiIndex` or a
  `CategoricalIndex` became a plain `Index` without its name when some values were kept
* Fixed `DataFrame#map!` returning `nil` and leaving the data frame unchanged when given an unknown axis: it now
  raises `ArgumentError`, like `#map`, `#each` and `#collect`
* Fixed `Index#is_values` and `#sort` raising `NoMethodError` on a `CategoricalIndex` or a `MultiIndex`. `#sort`
  now keeps the index's name
* `CategoricalIndex#sort` sorts by category like pandas: numbers first, then the other values, each sorted, and
  `nil` and NaN last in either direction, so an index of mixed types no longer raises
* [Breaking change] A vector label repeated by a `CategoricalIndex`, by duplicate `MultiIndex` tuples or by a
  partial `MultiIndex` key now behaves like pandas:
  - `DataFrame#delete_vector` deletes every vector with that label: it deleted only the first, or raised
    `TypeError` for a `CategoricalIndex`. `delete_vector([:a])` on `[[:a, :one], [:a, :two], [:b, :one]]` now
    leaves `[[:b, :one]]`
  - `#sort` by that label raises `ArgumentError` because it is ambiguous: it sorted by the first vector, or raised
    `TypeError`. `#sort` by a name that is not a label raises `IndexError`, an integer included: it raised
    `TypeError`
  - `#[]`, `#[]=` and `#dup(names)` act on every vector with that label: they raised `TypeError`, and `#[]`
    named the vectors by position. A name given twice selects its vectors once, and a positional range selects
    the vectors at those positions only
  - `#[]` and `#dup(names)` name the vectors of the result after their labels when given positions:
    `df[0, 1].vectors` on `[:a, :b]` is now `[:a, :b]`, not `[0, 1]`
  - `MultiIndex#pos` returns every position of a duplicated tuple, also among several tuples
* Fixed `Vector#apply_where` raising `IndexError` on a vector with a `MultiIndex`, and applying the block to the
  wrong values when a `CategoricalIndex` repeats a label
* `Vector#apply_where` on a category vector names the offending value when the block returns a value that is not a
  category or a missing value, as pandas does: add it with `#add_category` first. It raised "Input categories and
  speculated categories mismatch"
* `Index#reorder` and `MultiIndex#reorder` keep the index name, so `Vector#where`, `DataFrame#where` and
  `Vector#sort` on a category vector no longer drop it
* Fixed `Vector#map!` and `#recode!` leaving the vector's missing-value positions and type out of date
* Fixed `Vector#mean`, `#sum`, `#product` and `#max_index` counting a NaN computed by arithmetic, which is not the
  `Float::NAN` object, as a value
* Faster `DataFrame#row[]` and `#row[]=`, which no longer go through `DataFrame#[]` and `#[]=` to find the row axis
* Faster `MultiIndex` lookups: `#[]`, `#pos` and `#positions_for` memoize their results, `.from_tuples` and
  `.from_arrays` find labels through a hash instead of scanning each level, and `#to_a` and `#key` no longer rebuild
  every level's keys on each call
* Faster single-row reads (`DataFrame#row[]`, `#row_at`, `#each_row` and their variants), which no longer go
  through `Vector#at`'s coercion and validation for each column
* `Vector#category?` no longer scans the vector's data
* Faster `DataFrame#where`: matching positions and the new row index are computed once for the whole dataframe
  instead of once per vector, and the vectors' type is no longer computed by scanning their data. `Vector#eq` with a
  scalar no longer calls `respond_to?` and `send` for each value
* Faster `DataFrame#dup`, which no longer copies every vector twice and copies the row index once for all its
  vectors instead of once per vector
* `DaruLite::Index` builds its label-to-position Hash (`#relation_hash`) on the first label lookup instead of in
  `.new`, once for all its copies. Positional operations (`#at`, `#reorder`, `#key`, iterating, `DataFrame#row_at`,
  `#head`, `#where`, `#filter_rows`, `#sort`...) never build it, and an index whose labels are its positions
  (`0...n`) answers label lookups without it. `Index.new(1_000_000)` takes 8 MB and about 20 ms instead of 42 MB
  and about 100 ms. An `Index` dumped with `Marshal` now holds its labels only; older dumps still load
* Faster `DataFrame#sort!`, `#sort` and `#reorder_rows`, which reorder each vector's values without also reordering
  its index, and move a category vector's codes instead of decoding and re-encoding them
* `Index#==` returns `true` straight away when both sides are the same object
* Fixed `MultiIndex.from_arrays` and `.from_tuples` mapping a value to another one it is `==` but not `eql?` to,
  e.g. `1.0` to `1`
* Fixed `DataFrame#where` and `Vector#where` raising `TypeError` on a `MultiIndex` row index
* Fixed `DataFrame#sort!`, `#sort` and `#reorder_rows` rebuilding a category vector's categories from its values, which dropped
  unused categories and changed the order of an ordered category
* Fixed DataFrame operations on a category vector, which read values a category vector does not store:
  `#group_by`, `#pivot_table`, `#uniq` and `Vector#to_df` read them all as nil, and `#add_row`, `#row[]=`,
  `#delete_row`, `#keep_row_if`, `#set_index` and `#create_sql` raised `NoMethodError`. `Vector#index_of`, `#uniq`,
  `#concat`, `#delete_at`, `#delete_at_position`, `#each_with_index`, `#in` and `#db_type` work on a category vector,
  and `#to_df` keeps it one. A new row adds a value that is not a category as the last category; changing an
  existing row to such a value raises `ArgumentError`, like `Vector#[]=`, before any vector of the row changes.
  A category vector's `#delete_at` deletes every value of a label a `CategoricalIndex` repeats and raises
  `IndexError` for an unknown label, and its `#delete_at_position` counts a negative position from the end and
  raises `IndexError` out of range. `#index_of`, `#uniq` and `#sort!` no longer pick the wrong row after `#[]=`
* `DataFrame#delete_at_position` raises `IndexError` for a position before the first row, which it ignored
* [Breaking change] A missing value (`nil` or NaN) in a category vector is still stored, but is no longer a
  category: `#categories` leaves it out, and `Vector.new`'s `:categories`, `#categories=`, `#add_category` and
  `#rename_categories` raise `ArgumentError` when given one, while a vector holding one no longer needs it listed in
  `:categories`. `#replace_values` can still replace values with one. `#frequencies` and `#describe` leave it out,
  and `:fraction` and `:percentage` divide by the number of values that are not missing. In `#contrast_code` it has
  no variable, is never the default base category nor the reference of deviation coding, and its rows are coded 0
  in every scheme. `#lt`, `#lteq`, `#mt` and `#mteq` are false for it on either side, and `#sort` and
  `DataFrame#sort` put it first, like in a non-category vector. Comparing with a missing value or a value that is
  not a category raises `ArgumentError`, and with a category vector of another size `SizeError`. `#[]=` and
  `#set_at` accept a missing value. `#base_category=` refuses one, and when `#replace_values` turns the base
  category into one, the first category becomes the base category
* [Breaking change] `#min` and `#max` of an ordered category vector return the smallest and largest value present,
  or `nil` when there is none: they returned the first and last category, even one no value uses
* `DataFrame#uniq` keeps a category vector one, with its categories, order, base category and coding scheme, and
  returns a data frame when a single row is left, where it returned that row. `Vector#dup` keeps a category
  vector's base category and coding scheme
* `Vector#sort` on an unordered category vector sorts by category order, as `DataFrame#sort` already did, instead of
  raising `ArgumentError`
* Category vectors and `CategoricalIndex` now share their category-code storage through the
  `DaruLite::Categorical` module, and the contrast coding schemes share one builder. No behaviour change
* [Breaking change] A category vector is now a `DaruLite::CategoryVector`, a subclass of `Vector`, instead of a
  `Vector` extended with the `DaruLite::Category` module, which is removed. `Vector.new(data, type: :category)`,
  `Vector#to_category` and `DataFrame#to_category` still build one and `is_a?(DaruLite::Vector)` is still true, but
  `#class` returns `DaruLite::CategoryVector` and `instance_of?(DaruLite::Vector)` is false. `.new` on a subclass of
  `Vector` that is not a `CategoryVector` raises `ArgumentError` for `type: :category`, where it built an instance
  of that subclass extended with `DaruLite::Category`. Every method a category vector inherits from `Vector` now
  works on its values or raises:
  - Now work, where they raised `NoMethodError` or read every value as nil: `#<`, `#<=`, `#>`, `#>=` (like `#lt`,
    `#lteq`, `#mt`, `#mteq`), `#data` (a copy of the values), `#map!`, `#recode` and `#recode!` (which map the
    categories, used or not, keep their order, merge those mapped to the same value, make the values of one
    mapped to nil missing and leave missing values as they are), `#delete_if`, `#keep_if`, `#lag`,
    `#clone_structure` and `#detach_index` (whose values stay a category vector), `#splitted`, `#split_by_separator`,
    `#split_by_separator_freq`, `#match`, `#any?`, `#all?`, `#verify`, `#ranked` (by category order),
    `#index_of_max`, `#index_of_min` and `#max_index` (by category order, whether the vector is ordered or not,
    like pandas `idxmax`), `#sorted_data`, `#rolling_count`, `#jackknife` and `Marshal`
  - `#minmax` without a block returns `[#min, #max]`, so it raises `ArgumentError` on an unordered vector like
    `#min` and `#max`, where it compared the values with `<=>`; with a block it still compares them with the block
  - `#value_counts` and `#proportions` count each category as `#frequencies` does, with 0 for a category no value
    uses, or for every one when all the values are missing, and missing values left out, and `#mode` returns the
    most frequent categories among the values present
  - `#count` takes a block, so `#proportion` no longer divides the size by the non-missing size; `#rolling_fillna`
    leaves a missing value with no value before it missing, where it raised `ArgumentError` for 0; `#reorder!`
    moves the index with the values and keeps the categories and their order, so `#reorder` and `#sort_by_index`
    no longer give values the wrong labels
  - `#[]`, `#at`, `#uniq` and so `#head`, `#tail`, `#last`, `#get_sub_vector`, `#reindex`, `#factors` and
    `#replace_nils` keep the base category and the coding scheme, where they reset them to the defaults
  - Now raise `TypeError`, naming the method: arithmetic (`#+`, `#-`, `#*`, `#/`, `#%`, `#**`, `#abs`, `#add`,
    `#exp`, `#round`, `#sqrt`, and `#divide_or_zero` with a divisor other than zero, nil or NaN), the numeric
    statistics (`#mean`, `#sum`, `#product`, `#range`, `#median`, `#percentile`, the variances, deviations and
    covariances, `#skew`, `#kurtosis`, `#coefficient_of_variation`, `#standard_error`), `#center`, `#standardize`,
    `#dichotomize`, `#box_cox_transformation`, the time series methods (`#cumsum`, `#diff`, `#percent_change`,
    `#ema`, `#emv`, `#emsd`, `#macd`, `#acf`, `#acvf`, `#rolling` and every `#rolling_*` but `#rolling_count`),
    `#cut`, `#numeric_summary` and `#object_summary`. They raised `NoMethodError` or another error, or returned
    nil or a wrong value
* `Vector.new_with_size` and `Vector.[]` build an instance of the class they are called on, so a subclass's
  build that subclass, where they always built a `Vector`
* [Breaking change] Fixed `DataFrame#[]=` and `DataFrame.new` turning a category vector into a plain vector when its
  index differs from the dataframe's or the dataframe is empty: it stays a category vector with its categories, their
  order, `ordered`, `base_category` and `coding_scheme`; a row label the vector lacks gives `nil`, which is no
  category
* [Breaking change] `DataFrame#merge` turned category vectors into plain vectors: it now keeps each vector's type,
  and a category vector keeps its categories (unused ones included), their order, `ordered`, `base_category` and
  `coding_scheme`. A numeric category vector is no longer numeric after a merge: `numeric_vectors`, `describe`,
  `to_matrix` and `vector_sum` leave it out and `sum` on it raises
* Fixed `DataFrame#merge` (vector names), `DataFrame.rows` from vectors (row names) and the CSV reader (headers)
  recoding a repeated name to one already in use, e.g. `[:a, :a_1, :a]` to `[:a_1, :a_1, :a_2]`, which lost a vector
  or a row: the recoding now skips names in use (`[:a_2, :a_1, :a_3]`)
* [Breaking change] Faster `DataFrame#keep_row_if`, `#reindex` and `#one_to_many`, which build their result in one
  pass instead of adding or deleting one row at a time. `#keep_row_if` now keeps the index name and no longer raises
  on a category vector, and `#reindex` keeps a category vector a category instead of turning it into a plain one
* [Breaking change] Fixed `DataFrame#bootstrap(n)` drawing only among the first `n` rows, and raising `IndexError`
  when `n` was larger than the number of rows: it now draws among every row, by position. The drawn rows are still
  numbered from 0, and a category vector stays a category vector with its categories, where it became an object
  vector. Drawing rows from a data frame with no rows raises `ArgumentError`, and so does a number of rows that is
  not a non-negative Integer: a negative one returned an empty data frame
* [Breaking change] `Vector#at`, `DataFrame#at`, `#row_at`, `Index#at` and the `set_at` methods read and check
  their positions with the new public `Index#normalize_positions`, instead of three copies that differed:
  - a negative position before the start raises `IndexError`: `Vector#at(-99)` and `DataFrame#at(-99)` returned
    `nil`, and a category vector raised `TypeError`
  - a range is cut at both ends of the index, so one starting past the end gives an empty result, like one
    starting at the end: it raised `NoMethodError`, and `MultiIndex#at` raised `ArgumentError`. `at(-5..1)` on 3
    values gives the first two instead of an empty result
  - any position that is not an Integer raises `ArgumentError` with "Unknown position type." (was "Unkown" for
    Vector and Index), also among several positions: `at(0.5, 1)` returned the first two values, and `at(nil, 0)`
    raised `NoMethodError`
  - a position given twice raises `ArgumentError` when the result's index is an `Index`, which cannot repeat a
    label: it raised an unrelated `IndexError`. A `CategoricalIndex` or `MultiIndex` repeats the label
  - the index of the result keeps its name, and `Vector#at` keeps the vector's name like `Category#at`
  - `set_at` and `set_row_at` also take a range, alone or in an Array, like `at`: a bare range was read as a list
    of positions, so `set_at(0..-1, value)` changed nothing. `Category#set_at` with a negative position no longer
    corrupts the category counts
  - the new `Index#normalize_position_list` does the same for the setters' one positions argument
* [Breaking change] `MultiIndex#key` returns `nil` for a position outside the index, like `Index#key` and
  `CategoricalIndex#key`: it raised `ArgumentError` after the end and `TypeError` before the start
* Fixed `Vector#head(0)`, `DataFrame#head(0)` and `DataFrame#tail(0)` returning every value or row: they return
  none. `Vector#tail` with a negative quantity returns all but the first ones, like `DataFrame#tail`; it raised
  `NoMethodError`
* [Breaking change] A label range (`Vector#[]`, `DataFrame#[]`, `DataFrame#row[]`, `Index#pos`, `#subset`) raises
  `IndexError` for a bound that is not a label of an unsorted index, instead of slicing to the end or returning the
  whole vector; on a sorted (ascending or descending) index, it slices from where the bound would sort. `Index#[]`
  and `#slice` return `nil` for such a bound. Except in `Index#[]`, which reads labels only, an integer range is read
  as labels when both its bounds are labels (it was always read as positions) and as positions otherwise: on an
  integer index, an integer bound that is not a label is not placed by sort order. `Vector#head` and `#tail` stay
  positional
* [Breaking change] A range given to `Vector#[]`, `DataFrame#row[]` or `Index#pos` returns a vector, a dataframe or
  an Array even when it covers a single label, e.g. `v[:a..:a]`, instead of the value or the row itself
* [Breaking change] Faster `MultiIndex#include?` and full-tuple lookups, `Vector#reindex!`, `Vector#uniq`,
  `Index#valid?` on an existing label (so `df.row[label] =` on an existing row), and `DataFrame#each_row_with_index`,
  `#filter_rows`, `#map_rows!`, `#recode_rows` and `#vector_mean`, which no longer scan the index for each row. The
  row methods now work by position: on an index that repeats a label they handle one row per position instead of
  every row of that label (or raising), and `#verify` numbers rows by position. `Vector#uniq` keeps the index's
  type and name, and keeps a NaN under the label of its first position instead of `nil`
* [Breaking change] Fixed `DataFrame#cov` and `#corr` pairing values from different rows when vectors have missing
  values (nil or NaN) in different rows, which gave wrong results, or raised `IndexError` when the vectors missed a
  different number of values. Each pair of vectors now uses only the rows where both values are present, and gives
  NaN when fewer than two rows have both. `#corr` also computes each pair's standard deviations on those rows,
  and no longer gives 0 or Infinity for values of very large or very small magnitude. Both keep every vector of a
  label repeated by a `MultiIndex` or a `CategoricalIndex`, where they raised `NoMethodError`.
  `Vector#covariance_sample` (`#covariance`) and `#covariance_population` follow the same rule: they centred each
  vector on the mean of all its own present values, did not skip NaN, and divided by the receiver's number of present
  values. The population covariance gives NaN when no position has both values
* [Breaking change] Fixed `DataFrame#union` putting rows under the wrong labels when a label of both frames is not
  the receiver's last one: the overwriting row came last but its label kept the receiver's position. The receiver's
  rows whose label the other frame lacks now come first, then the other frame's rows, each under its own label.
  `#union` no longer raises for a label repeated by a `CategoricalIndex`, when a single receiver row is kept, or when
  the other frame has every label of a `MultiIndex`, and it keeps the receiver's index name
* Fixed `DataFrame#add_missing_vectors` raising `IndexError`, and `#symbolize_vectors!` raising `ArgumentError`, when
  a `CategoricalIndex` of vectors repeats a label: the result keeps every vector under a `CategoricalIndex`. With
  unique labels both still give a plain `Index`. `#symbolize_vectors!` no longer raises `ArgumentError` on an empty
  `MultiIndex` of vectors: it keeps an empty `MultiIndex` with its level names and no level values
* [Breaking change] `DataFrame#rename_vectors` (and `#rename_vectors!`) keeps the name of the vectors index, and
  the level names of a `MultiIndex`, which it dropped; an empty `MultiIndex` stays one instead of becoming a plain
  `Index`. It and `#rename_blank_vectors!` no longer raise `ArgumentError` when a `CategoricalIndex` of vectors
  repeats a label: the result keeps every vector under a `CategoricalIndex`

# 0.5.0
* [Breaking change] Removed `DateTimeIndex`, the date offsets and the `DaruLite::DAYS_OF_WEEK` and
  `DaruLite::MONTH_DAYS` constants. `Index.new` given `DateTime` objects now returns a plain `Index`
* [Breaking change] Removed the Excel, SQL, ActiveRecord and plain text readers and writers
  (`from_excel`, `write_excel`, `from_sql`, `write_sql`, `from_activerecord`, `from_plaintext`)
  and `DaruLite::IOHelpers.process_row`. CSV reading and writing is unchanged
* [Breaking change] Removed `DataFrame#save`, `Vector#save` and `DaruLite::IO.load`.
  `Marshal.dump` and `Marshal.load` still work on dataframes, vectors and indexes
* [Breaking change] Removed `#to_html` on `DataFrame`, `Vector` and `MultiIndex` and the IRuby templates
* [Breaking change] Removed the `which` DSL extension, which was never loaded by default
* [Breaking change] `Vector#acvf`'s `unbiased` argument was inverted and now means what it says: `true` divides
  lag k by n - k, `false` by n. Its default becomes `false`, so `acvf` without that argument returns the same values.
  Swap the value wherever it is passed explicitly
* Fixed `DataFrame#inspect` and `DataFrame#rotate_vectors` raising `NoMethodError` when ActiveSupport is not loaded
* Fixed `Marshal.load` raising `NoMethodError` on a `MultiIndex`, a `CategoricalIndex`, and any `Vector` or `DataFrame`
  built on one
* Fixed `DataFrame#inspect` raising `ArgumentError` on a DataFrame without vectors, and truncating
  `MultiIndex` vector names
* Fixed `Vector#proportion` for a value absent from the vector and for Integer/Float mismatches
* Fixed `Vector#percentile(100)` with the `:midpoint` strategy raising `TypeError`
* Fixed `Vector#skew`, `#kurtosis` and `#sum_of_squared_deviation` raising on vectors with missing values
* Fixed `Vector#index_of_max`, `#index_of_min` and their `_by` variants repeating an index for tied values
* Fixed `Vector#ema`, `#emv`, `#emsd` and `#macd` on vectors with `nil`, shorter than the window or with a custom index.
  A `nil` in the first window is now ignored instead of counting as 0
* Fixed `Vector#acvf` raising on short vectors and subtracting the mean when `demean` is false
* Added `DataFrame#reorder_rows`, which moves rows to given positions while keeping the index order
* Added `DataFrame#add_missing_vectors`, which adds the vectors a dataframe lacks, filled with `nil`
* Added `DataFrame#symbolize_vectors!`, `DataFrame#rename_blank_vectors!` and `DataFrame#rename_blank_rows!`
* Added `Vector#divide_or_zero`, a division returning `0.0` instead of failing when the divisor is zero or `nil`

# 0.4.0
* [Breaking change] Removed the methods deprecated since 2016:
  `Vector#has_missing_data?`, `#flawed?`, `#n_valid`, `#only_valid`, `#only_missing`, `#missing_positions` and `#freqs`,
  `DataFrame#has_missing_data?`, `#flawed?` and `#dup_only_valid`. Use `#include_values?`, `#count_values`,
  `#reject_values`, `#indexes` and `#frequencies` instead
* [Breaking change] Removed `DaruLite::Core::GroupBy.get_positions_group_map_on`, deprecated since 2019.
  Use `DaruLite::Core::GroupBy.group_by_index_to_positions` instead
* [Breaking change] Removed the global `jruby?` method, the `MDArray` class (whose `#daru_lite_vector` and `#dv`
  only raised `NotImplementedError`) and the `Object#itself` shim that daru Lite defined in every application
  loading it
* [Breaking change] `Vector.new(dtype: :mdarray)` raises `ArgumentError` instead of `NotImplementedError`
* [Breaking change] `DataFrame.new` given a Hash of vectors, an `:order` and `clone: false` raises `ArgumentError`
  when `:order` names a vector missing from the Hash (it used to relabel the vectors positionally) or lists
  the same vector twice (it used to raise `IndexError`)
* Fixed vectors extracted from a DataFrame built from a Hash of vectors having the wrong name or no name:
  they are now named after their column (#28)
* Fixed `DataFrame.new` with `clone: false` and an `:order` misaligning columns with their labels
* Deprecated `Array#daru_lite_vector`, `Array#dv`, `Array#to_index`, `Hash#daru_lite_vector`, `Hash#dv`,
  `Range#daru_lite_vector`, `Range#dv`, `Range#to_index` and `Matrix#elementwise_division`.
  They will be removed in a future release
* Deprecated `DataFrame#compute` with a String, which is `eval`'ed: pass a block instead.
  `DataFrame#compute` can now be called with a block only
* Deprecation warnings use Ruby's `:deprecated` category: enable them with `Warning[:deprecated] = true` or `ruby -w`

# 0.3.5
* Declared `csv` and `matrix` as runtime dependencies
* Fixed `Vector#standardize`, `Vector#to_json` and `DataFrame#to_json` raising `NoMethodError` when ActiveSupport is not loaded
* Required Ruby 3.4 or later
* Stopped packaging specs, fixtures, benchmarks and images in the gem
* CI now runs on Ruby 3.4 and 4.0

# 0.3.4 (2026-07-20)
* Fixed latently-broken `CategoricalIndex` methods relying on `@relation_hash`
* Fixed DataFrame operations on a `MultiIndex` with duplicate tuples

# 0.3.3 (2026-07-01)
* Fixed `keep_vector_if` `TypeError` on a `MultiIndex` with duplicate tuples, preserving the vectors' index type

# 0.3.2 (2026-06-12)
* Fixed `NoMethodError` on single-key lookup with a `CategoricalIndex`

# 0.3.1 (2026-04-17)
* Raise `IndexError` on duplicate (row, column) pairs when using `crosstab_by_assignation`

# 0.3.0 (2026-04-14)
* Preserve `nil` rows when using `crosstab_by_assignation`

# 0.2.4 (2026-04-10)
* Updated rubocop and fixed offenses

# 0.2.3 (2026-03-27)
* Fixed regression when accessing a `MultiIndex` vector with an array among the arguments

# 0.2.2 (2026-03-27)
* Fixed regression when accessing a `MultiIndex` with an array among the arguments

# 0.2.1 (2026-03-26)
* Fixed `DataFrame#union` and row subsets via `#[]` when using a `MultiIndex`
* Dropped Code Climate

# 0.2.0 (2025-04-21)
* Updated dependencies
* [Breaking change] Dropped DBI
* [Security] Fixed polynomial ReDoS

# 0.1.3 (2024-09-09)
* Fixed `DataFrame#keep_row_if`, `Index#to_a` and `MultiIndex#delete_at`

# 0.1.2 (2024-09-05)
* Split the `DataFrame` and `Vector` classes into modules
* Fixed `rotate_vectors` with vectors of mixed classes
* Fixed `keep_row_if` for categorical indexes

# 0.1.1 (2024-02-26)
* First version of the daru Lite readme
* Fixed `inspect` when vector names are integers
* Fixed `order=` when vectors are of different classes

# 0.1.0 (2024-02-16)
* Renamed the gem to daru_lite
* Dropped gruff
* Added `DataFrame#rotate_vectors!` and `DataFrame#add_level_to_vectors`
* Added column to categorical index conversion

# 0.0.1
* Forked from Daru
* Fixed incompatibilities with Ruby 3.1
* Removed plotting features
