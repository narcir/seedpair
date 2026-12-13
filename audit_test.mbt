///|
test "match by tuple in baseline order even if the other file reorders columns and rows" {
  let base = "task,s,ms\nx,00,9\nx,01,12\ny,00,10"
  let cand = "s,ms,task\n00,8,y\n01,13,x\n00,5,x"
  let r = @seedpair.compare(
    base,
    cand,
    keys=["task", "s"],
    metric="ms",
    lower=true,
  ).unwrap()
  assert_eq(r.pairs.map(p => p.delta), [4.0, -1.0, 2.0])
  assert_eq(r.pairs[0].key, ["x", "00"])
  assert_eq(r.summary.unwrap().wins, 2)
  assert_true(r.baseline_only.is_empty() && r.candidate_only.is_empty())
}

///|
test "equal row counts can conceal different seed sets" {
  let a = "s,v\n1,1\n2,2"
  let b = "s,v\n2,5\n3,20"
  let strict = @seedpair.compare(a, b, keys=["s"], metric="v").unwrap()
  assert_eq(strict.summary, None)
  assert_eq(strict.baseline_only, [["1"]])
  assert_eq(strict.candidate_only, [["3"]])
  let matched = @seedpair.compare(
    a,
    b,
    keys=["s"],
    metric="v",
    intersection=true,
  ).unwrap()
  assert_eq(strict.pairs, matched.pairs)
  assert_eq(matched.summary.unwrap().mean, 3.0)
  assert_eq(strict.baseline_only, matched.baseline_only)
  assert_eq(strict.candidate_only, matched.candidate_only)
}

///|
test "intersection mode does not invent a zero effect when all keys differ" {
  let r = @seedpair.compare(
    "s,v\n1,5",
    "s,v\n2,0",
    keys=["s"],
    metric="v",
    intersection=true,
  ).unwrap()
  assert_eq(r.summary, None)
  assert_eq(r.pairs.length(), 0)
}

///|
test "identify the invalid side and prevent nonfinite differences" {
  let a = "s,v\n1,1e308"
  let err = @seedpair.compare(a, "s,v\n1,?", keys=["s"], metric="v").unwrap_err()
  assert_true(err.contains("candidate: record 2"))
  let b = "s,v\n1,-1e308"
  assert_true(
    @seedpair.compare(a, b, keys=["s"], metric="v")
    .unwrap_err()
    .contains("overflow"),
  )
}

///|
test "swapping inputs and reversing orientation preserves gains" {
  for n in 1..<=30 {
    let rows = Array::makei(n, i => "\{i},\{i*i}")
    let a = "s,v\n" + rows.join("\n")
    let b = "s,v\n" + Array::makei(n, i => "\{n-1-i},\{2*i}").join("\n")
    let forward = @seedpair.compare(a, b, keys=["s"], metric="v").unwrap().summary
    let reverse = @seedpair.compare(b, a, keys=["s"], metric="v", lower=true).unwrap().summary
    assert_eq(forward, reverse)
  }
}
