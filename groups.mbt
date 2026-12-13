///|
/// For a composite key, report one group per distinct first component.
/// Groups appear in the order they first occur among matched baseline rows.
#derive(Eq, Debug, ToJson)
pub(all) struct Group {
  name : String
  count : Int32
  mean : Double
}

///|
/// All inputs have finite deltas. Each matched group has at least one pair.
/// The macro average gives each observed group the same weight.
fn group_means(pairs : Array[Pair]) -> (Array[Group], Double?) {
  let buckets : Map[String, Array[Double]] = Map([])
  let names = []
  for p in pairs {
    let name = p.key[0]
    if !buckets.contains(name) {
      names.push(name)
      buckets[name] = []
    }
    buckets[name].push(p.delta)
  }
  let groups : Array[Group] = []
  for name in names {
    let values = buckets[name]
    values.sort()
    groups.push({ name, count: values.length(), mean: paired_mean(values), })
  }
  let means = groups.map(g => g.mean)
  means.sort()
  (groups, Some(paired_mean(means)))
}
