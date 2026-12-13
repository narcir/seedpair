///|
#derive(Eq)
priv enum CsvField {
  Start
  Plain
  Quoted
  AfterQuote
}

///|
/// Parse comma-separated text, stripping one initial BOM and skipping blank
/// lines. Spaces, empty fields, and line endings inside quotes are preserved.
/// Errors refer to one-based physical source lines. Row widths may differ.
pub fn parse_csv(text : String) -> Result[Array[Array[String]], String] {
  let rows = []
  let mut row = []
  let field = StringBuilder()
  let mut state = CsvField::Start
  let mut line = 1
  let mut quote_line = 1
  let mut previous_cr = false
  for offset, ch in text.iter2() {
    if offset == 0 && ch == '\u{FEFF}' {
      continue
    }
    // Count CRLF once, even when both characters belong to a quoted field.
    let newline = ch == '\r' || ch == '\n'
    if newline && !(previous_cr && ch == '\n') {
      line += 1
    }
    previous_cr = ch == '\r'
    if ch == '"' {
      match state {
        Start => {
          quote_line = line
          state = Quoted
        }
        Plain =>
          return Err("CSV line \{line}: unexpected quote in unquoted field")
        Quoted => state = AfterQuote
        AfterQuote => {
          field.write_char('"')
          state = Quoted
        }
      }
    } else if state == Quoted {
      field.write_char(ch)
    } else if ch == ',' || newline {
      if newline && row.is_empty() && state == Start {
        continue
      }
      row.push(field.to_string())
      field.reset()
      state = Start
      if newline {
        rows.push(row)
        row = []
      }
    } else if state == AfterQuote {
      return Err("CSV line \{line}: unexpected character after closing quote")
    } else {
      field.write_char(ch)
      state = Plain
    }
  }
  if state == Quoted {
    return Err("CSV line \{quote_line}: unterminated quoted field")
  }
  if !row.is_empty() || state != Start {
    row.push(field.to_string())
    rows.push(row)
  }
  Ok(rows)
}
