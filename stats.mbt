///|
/// Paired results in improvement units. Positive deltas are wins, zeros are ties.
/// `sign_p` is the two-sided exact sign-test p-value, excluding ties. It is
/// absent if there are no non-ties or more than 1,000 non-ties.
#derive(Debug, Eq, ToJson)
pub(all) struct Summary {
  mean : Double
  median : Double
  wins : Int32
  ties : Int32
  losses : Int32
  sign_p : Double?
}

///|
/// Summarize oriented differences without reordering the caller's data.
/// Empty arrays and arrays containing NaN or infinity return `None`.
pub fn summarize(deltas : Array[Double]) -> Summary? {
  let n = deltas.length()
  guard n > 0 else { return None }
  let mut wins = 0
  let mut losses = 0
  for x in deltas {
    guard x.is_finite() else { return None }
    if x > 0.0 {
      wins += 1
    } else if x < 0.0 {
      losses += 1
    }
  }
  let sorted = deltas.copy()
  sorted.sort()
  let mid = n / 2
  let median = if n % 2 == 1 {
    sorted[mid]
  } else {
    let a = sorted[mid - 1]
    let b = sorted[mid]
    let sum = a + b
    if sum.is_finite() {
      sum / 2.0
    } else {
      a / 2.0 + b / 2.0
    }
  }
  Some({
    mean: paired_mean(sorted),
    median,
    wins,
    ties: n - wins - losses,
    losses,
    sign_p: exact_sign_p(wins, losses),
  })
}

///|
/// Scale by powers of two only when the sum could approach overflow.
/// Neumaier compensation recovers small terms lost to cancellation.
fn paired_mean(sorted : Array[Double]) -> Double {
  let n = sorted.length().to_double()
  let lo = sorted[0]
  let hi = sorted[sorted.length() - 1]
  let peak = lo.abs().max(hi.abs())
  let mut scale = 1.0
  while peak / scale > 1.0e308 / n {
    scale *= 2.0
  }
  let mut total = 0.0
  let mut correction = 0.0
  for x in sorted {
    let term = x / scale
    let next = total + term
    correction += if total.abs() >= term.abs() {
      total - next + term
    } else {
      term - next + total
    }
    total = next
  }
  // Keep the last rounding step inside the range of observed values.
  ((total + correction) / n * scale).clamp(min=lo, max=hi)
}

///|
/// For X ~ Binomial(n, 1/2), return min(1, 2 P(X <= min(wins, losses))).
/// Start at twice the probability of zero wins, then use the ratio of
/// successive binomial masses. The bound keeps 2^(-n) in the normal range.
fn exact_sign_p(wins : Int32, losses : Int32) -> Double? {
  let n = wins + losses
  guard n > 0 && n <= 1000 else { return None }
  let k = wins.min(losses)
  if k == n / 2 {
    return Some(1.0)
  }
  let mut term = 2.0
  for _ in 0..<n {
    term *= 0.5
  }
  let mut tail = term
  for i in 0..<k {
    term = term * (n - i).to_double() / (i + 1).to_double()
    tail += term
  }
  Some(tail)
}
