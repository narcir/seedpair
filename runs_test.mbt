///|
test "leading zeros and Unicode keys survive normalization and column projection" {
  let input = "score,备注, seed ,dataset\n1.2e2,x, 01 ,鲸\n-2,y,1,鲸"
  let runs = @seedpair.read_runs(
    input,
    keys=["dataset", "seed"],
    metric="score",
  ).unwrap()
  assert_eq(runs[0].key, ["鲸", "01"])
  assert_eq(runs[0].value, 120.0)
  assert_eq(runs[1].key, ["鲸", "1"])
}

///|
test "all selected columns must exist and be distinct" {
  let csv = "id,score\nx,3"
  for keys in [[], ["score"], ["id", "id"], ["bad"]] {
    assert_true(@seedpair.read_runs(csv, keys~, metric="score") is Err(_))
  }
  for
    text in [
      "", "id,score", "id,id ,score\nx,y,1", "id,,score\nx,,1", "id,val\nx,2",
    ] {
    assert_true(
      @seedpair.read_runs(text, keys=["id"], metric="score") is Err(_),
    )
  }
}

///|
test "ambiguous rows fail with logical record numbers" {
  let bad = @seedpair.read_runs("id,m\n a,2\n\na ,3", keys=["id"], metric="m")
  assert_eq(bad.unwrap_err(), "duplicate key [\"a\"] at records 2 and 3")
  for
    row in [
      "x", "x,1,2", " ,3", "a,", "a,NaN", "a,inf", "a,not-a-number", "a,1e999",
    ] {
    let res = @seedpair.read_runs("id,m\n" + row, keys=["id"], metric="m")
    assert_true(res is Err(_))
  }
}

///|
test "commas embedded in composite keys cannot create false duplicates" {
  let csv = "a,b,m\n\"x,y\",z,1\nx,\"y,z\",2"
  assert_eq(
    @seedpair.read_runs(csv, keys=["a", "b"], metric="m").unwrap().length(),
    2,
  )
}
