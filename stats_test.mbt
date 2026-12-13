///|
test "sorted median leaves oriented pairs in their original order" {
  let deltas = [3.0, -1.0, 0.0, 2.0, 0.0, 5.0]
  let before = deltas.copy()
  let s = @seedpair.summarize(deltas).unwrap()
  assert_eq(deltas, before)
  assert_eq(s.mean, 1.5)
  assert_eq(s.median, 1.0)
  assert_eq((s.wins, s.ties, s.losses), (3, 2, 1))
  // 2 * (C(4, 0) + C(4, 1)) / 16, excluding two ties.
  assert_eq(s.sign_p, Some(0.625))
}

///|
test "empty or non-finite input invalidates the whole sample" {
  assert_eq(@seedpair.summarize([]), None)
  for bad in [0.0 / 0.0, 1.0 / 0.0, -1.0 / 0.0] {
    assert_eq(@seedpair.summarize([1.0, bad, 2.0]), None)
  }
}

///|
test "ties, singletons, balanced signs and an odd sample" {
  let ties = @seedpair.summarize([-0.0, 0.0]).unwrap()
  assert_eq((ties.wins, ties.ties, ties.losses), (0, 2, 0))
  assert_eq(ties.sign_p, None)
  let single = @seedpair.summarize([-2.0]).unwrap()
  assert_eq(
    (single.mean, single.median, single.sign_p),
    (-2.0, -2.0, Some(1.0)),
  )
  assert_eq(@seedpair.summarize([-4.0, 3.0]).unwrap().sign_p, Some(1.0))
  let odd = @seedpair.summarize([-3.0, 1.0, -1.0]).unwrap()
  assert_eq((odd.median, odd.sign_p), (-1.0, Some(1.0)))
}

///|
test "two-sided sign test is invariant to which candidate wins" {
  let deltas = [1.0, 1.0, 1.0, 1.0, -1.0, -1.0, 1.0, 1.0]
  // 2 * (1 + 8 + 28) / 256.
  assert_eq(@seedpair.summarize(deltas).unwrap().sign_p, Some(0.2890625))
  assert_eq(
    @seedpair.summarize(deltas.map(x => -x)).unwrap().sign_p,
    Some(0.2890625),
  )
}

///|
test "the sign test limit applies only to non-tied pairs" {
  let deltas = Array::make(1000, 1.0)
  deltas.push(0.0)
  let p = @seedpair.summarize(deltas).unwrap().sign_p.unwrap()
  assert_true(p.is_close(1.8665272370064378e-301))
  deltas.push(1.0)
  let s = @seedpair.summarize(deltas).unwrap()
  assert_eq((s.wins, s.ties, s.sign_p), (1001, 1, None))
}

///|
test "finite summaries survive overflow and cancellation" {
  let huge = 1.7976931348623157e308
  let s = @seedpair.summarize([huge, huge]).unwrap()
  assert_eq((s.mean, s.median), (huge, huge))
  let mixed = @seedpair.summarize([huge, -huge, 1.0, huge, -huge]).unwrap()
  assert_eq((mixed.mean, mixed.median), (0.2, 1.0))
  let small = @seedpair.summarize([1.0e16, 1.0, -1.0e16]).unwrap()
  assert_eq(small.mean, 1.0 / 3.0)
}

///|
test "two-sided tail near the centre of a thousand trials" {
  let deltas = Array::makei(1000, i => if i < 499 { 1.0 } else { -1.0 })
  let p = @seedpair.summarize(deltas).unwrap().sign_p.unwrap()
  // With 499 wins and 501 losses, only the central mass is omitted.
  assert_true(p.is_close(0.9747749818216392, relative_tolerance=1.0e-13))
}
