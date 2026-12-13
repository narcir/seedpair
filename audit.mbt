///|
/// A matched run with an improvement-oriented change in metric units.
#derive(Eq, Debug, ToJson)
pub(all) struct Pair {
  key : Array[String]
  baseline : Double
  candidate : Double
  delta : Double
}

///|
/// The audit retains every unmatched key even when intersection mode is on.
/// A missing summary means there was no common key or strict matching failed.
#derive(Eq, Debug, ToJson)
pub(all) struct Report {
  pairs : Array[Pair]
  baseline_only : Array[Array[String]]
  candidate_only : Array[Array[String]]
  summary : Summary?
  groups : Array[Group]
  macro_mean : Double?
}

///|
/// Compare two CSV strings. Rows are aligned by key tuple in baseline order.
/// Lower-is-better metrics use baseline minus candidate for their deltas.
pub fn compare(
  baseline : String,
  candidate : String,
  keys~ : Array[String],
  metric~ : String,
  lower~ : Bool = false,
  intersection~ : Bool = false,
) -> Result[Report, String] {
  let left = match read_runs(baseline, keys~, metric~) {
    Ok(rows) => rows
    Err(e) => return Err("baseline: " + e)
  }
  let right = match read_runs(candidate, keys~, metric~) {
    Ok(rows) => rows
    Err(e) => return Err("candidate: " + e)
  }
  let index : Map[String, Int32] = Map([])
  for i, run in right {
    index[Json::Json(run.key).stringify()] = i
  }
  let hit = Array::make(right.length(), false)
  let baseline_only = []
  let candidate_only = []
  let pairs : Array[Pair] = []
  for a in left {
    let id = Json::Json(a.key).stringify()
    match index.get(id) {
      None => baseline_only.push(a.key)
      Some(i) => {
        hit[i] = true
        let b = right[i].value
        let delta = if lower { a.value - b } else { b - a.value }
        guard delta.is_finite() else {
          return Err("difference overflow for key " + id)
        }
        pairs.push({ key: a.key, baseline: a.value, candidate: b, delta, })
      }
    }
  }
  for i, run in right {
    if !hit[i] {
      candidate_only.push(run.key)
    }
  }
  let complete = baseline_only.is_empty() && candidate_only.is_empty()
  let summary = if intersection || complete {
    summarize(pairs.map(p => p.delta))
  } else {
    None
  }
  let (groups, macro_mean) = if summary is Some(_) && keys.length() > 1 {
    group_means(pairs)
  } else {
    ([], None)
  }
  Ok({ pairs, baseline_only, candidate_only, summary, groups, macro_mean, })
}
