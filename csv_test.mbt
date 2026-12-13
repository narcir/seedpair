///|
test "CSV retains empty fields, whitespace and rows with different widths" {
  assert_true(
    @seedpair.parse_csv(",a, b ,\n   \n\"\"\r\n,\nend,") ==
    Ok([["", "a", " b ", ""], ["   "], [""], ["", ""], ["end", ""]]),
  )
}

///|
test "CSV skips only blank lines and strips only the leading BOM" {
  assert_true(@seedpair.parse_csv("") == Ok([]))
  assert_true(@seedpair.parse_csv("\u{FEFF}\r\n\n\r") == Ok([]))
  assert_true(
    @seedpair.parse_csv("\u{FEFF}\"中文\",🌱\r\n\r\n\nx,\u{FEFF}y\rz\r") ==
    Ok([["中文", "🌱"], ["x", "\u{FEFF}y"], ["z"]]),
  )
}

///|
test "CSV preserves commas, escaped quotes and embedded line endings" {
  assert_true(
    @seedpair.parse_csv("\"a,b\",\"foo\"\"bar\"\r\n\"a\r\n\nb\rc\",\"\"\"\"") ==
    Ok([["a,b", "foo\"bar"], ["a\r\n\nb\rc", "\""]]),
  )
}

///|
test "CSV rejects quotes in unquoted fields with physical line numbers" {
  assert_true(
    @seedpair.parse_csv("\r\n\"a\nb\",bad\"field") ==
    Err("CSV line 3: unexpected quote in unquoted field"),
  )
  assert_true(
    @seedpair.parse_csv(" \"a\"") ==
    Err("CSV line 1: unexpected quote in unquoted field"),
  )
}

///|
test "CSV rejects stray text and spaces after a closing quote" {
  for suffix in ["x", " ", "\t"] {
    assert_true(
      @seedpair.parse_csv("a\r\n\"b\r\nc\"" + suffix) ==
      Err("CSV line 3: unexpected character after closing quote"),
    )
  }
}

///|
test "CSV reports the line where an unclosed quoted field started" {
  assert_true(
    @seedpair.parse_csv("a\rb\r\n,\"c\r\n\"\"still open") ==
    Err("CSV line 3: unterminated quoted field"),
  )
}
