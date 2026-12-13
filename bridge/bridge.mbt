///|
/// Keep the configuration together with its results, including blocked runs.
/// This JSON contract is shared by the CLI and the offline HTML application.
#export_name("analyze")
pub fn analyze(
  baseline : String,
  candidate : String,
  key_list : String,
  metric : String,
  lower : Bool,
  intersection : Bool,
) -> String {
  let keys = key_list.split(",").map(k => k.trim().to_owned()).collect()
  let metric = metric.trim().to_owned()
  let out : Json = match
    @seedpair.compare(
      baseline,
      candidate,
      keys~,
      metric~,
      lower~,
      intersection~,
    ) {
    Err(message) => { "error": Json::string(message) }
    Ok(r) =>
      {
        "config": {
          "keys": Json::Json(keys),
          "metric": Json::string(metric),
          "lower": Json::boolean(lower),
          "intersection": Json::boolean(intersection),
        },
        "pairs": Json::Json(r.pairs),
        "baseline_only": Json::Json(r.baseline_only),
        "candidate_only": Json::Json(r.candidate_only),
        "summary": match r.summary {
          Some(s) =>
            {
              "mean": Json::number(s.mean),
              "median": Json::number(s.median),
              "wins": Json::Json(s.wins),
              "ties": Json::Json(s.ties),
              "losses": Json::Json(s.losses),
              "sign_p": match s.sign_p {
                Some(p) => Json::number(p)
                None => @json.null
              },
            }
          None => @json.null
        },
        "groups": Json::Json(r.groups),
        "macro_mean": match r.macro_mean {
          Some(v) => Json::number(v)
          None => @json.null
        },
      }
  }
  out.stringify()
}
