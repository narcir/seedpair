///|
/// A synthetic latency study. The larger group improves, but the smaller
/// group slows down enough to reverse the equal-group result.
fn main {
  let baseline =
    #|workload,seed,latency_ms
    #|search,01,12
    #|search,02,11
    #|search,03,13
    #|export,01,20
  let candidate =
    #|workload,seed,latency_ms
    #|export,01,24
    #|search,02,9
    #|search,03,11
    #|search,01,10
  match
    @seedpair.compare(
      baseline,
      candidate,
      keys=["workload", "seed"],
      metric="latency_ms",
      lower=true,
    ) {
    Err(e) => println(e)
    Ok(report) => {
      if report.summary is Some(s) {
        println("Average time saved per matched run (ms): \{s.mean}")
      }
      for group in report.groups {
        println("\{group.name} (\{group.count} pairs): \{group.mean} ms saved")
      }
      if report.macro_mean is Some(m) {
        println("Average time saved per workload (ms): \{m}")
      }
    }
  }
}
