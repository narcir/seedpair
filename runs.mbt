///|
/// A single validated measurement. Key components remain strings so that
/// run IDs such as "03" and "3" can coexist in the same export.
#derive(Debug, Eq, ToJson)
pub(all) struct Run {
  key : Array[String]
  value : Double
}

///|
/// Parse a single export. Report data errors by nonblank logical record
/// (header = 1). Quoted newlines count as part of the same record.
pub fn read_runs(
  text : String,
  keys~ : Array[String],
  metric~ : String,
) -> Result[Array[Run], String] {
  let rows = match parse_csv(text) {
    Err(e) => return Err(e)
    Ok(raw) => raw
  }
  guard rows.length() > 1 else {
    return Err("expected a header and at least one run")
  }
  let header : Map[String, Int32] = Map([])
  for i, raw in rows[0] {
    let name = raw.trim().to_owned()
    guard name != "" else { return Err("empty column name at position \{i+1}") }
    guard !header.contains(name) else {
      return Err("duplicate column '\{name}'")
    }
    header[name] = i
  }
  let target = metric.trim().to_owned()
  guard header.get(target) is Some(measure) else {
    return Err("missing metric column '\{target}'")
  }
  guard !keys.is_empty() else { return Err("specify at least one key column") }
  let cols = []
  for raw in keys {
    let name = raw.trim().to_owned()
    guard header.get(name) is Some(col) else {
      return Err("missing key column '\{name}'")
    }
    guard col != measure && !cols.contains(col) else {
      return Err("select '\{name}' only once across keys and metric")
    }
    cols.push(col)
  }
  let result = []
  let seen : Map[String, Int32] = Map([])
  for i in 1..<rows.length() {
    let row = rows[i]
    let record = i + 1
    guard row.length() == header.length() else {
      return Err(
        "record \{record}: expected \{header.length()} fields, got \{row.length()}",
      )
    }
    let key = cols.map(c => row[c].trim().to_owned())
    guard !key.contains("") else {
      return Err("record \{record}: empty key component")
    }
    // JSON arrays encode component boundaries, commas, quotes and escapes.
    let id = Json::Json(key).stringify()
    if seen.get(id) is Some(first) {
      return Err("duplicate key \{id} at records \{first} and \{record}")
    }
    seen[id] = record
    let invalid = "record \{record}: expected a finite number in '\{target}'"
    let value = @string.parse_double(row[measure].trim()) catch {
      _ => return Err(invalid)
    }
    guard value.is_finite() else { return Err(invalid) }
    result.push({ key, value, })
  }
  Ok(result)
}
