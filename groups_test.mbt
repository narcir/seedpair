///|
test "an oversampled group can reverse the direction of the pooled mean" {
  let a = "d,s,v\nZ,1,2\nA,1,7\nZ,2,2\nZ,3,2"
  let b = "d,s,v\nA,1,3\nZ,1,4\nZ,2,4\nZ,3,4"
  let r = @seedpair.compare(a, b, keys=["d", "s"], metric="v").unwrap()
  assert_eq(r.summary.unwrap().mean, 0.5)
  assert_eq(r.macro_mean, Some(-1.0))
  assert_eq(r.groups.map(g => g.name), ["Z", "A"])
  assert_eq(r.groups.map(g => g.count), [3, 1])
  assert_eq(r.groups.map(g => g.mean), [2.0, -4.0])
}

///|
test "missing groups never count as zero in intersection mode" {
  let a = "d,s,v\nX,1,1\nY,1,2"
  let b = "d,s,v\nY,1,6"
  let strict = @seedpair.compare(a, b, keys=["d", "s"], metric="v").unwrap()
  assert_eq(strict.macro_mean, None)
  assert_eq(strict.groups.length(), 0)
  let r = @seedpair.compare(
    a,
    b,
    keys=["d", "s"],
    metric="v",
    intersection=true,
  ).unwrap()
  assert_eq(r.macro_mean, Some(4.0))
  assert_eq(r.groups.length(), 1)
  assert_eq(r.groups[0].name, "Y")
}

///|
test "a single key has no implicit grouping variable" {
  let csv = "id,v\na,2\nb,4"
  let r = @seedpair.compare(csv, csv, keys=["id"], metric="v").unwrap()
  assert_eq(r.macro_mean, None)
  assert_true(r.groups.is_empty())
}
