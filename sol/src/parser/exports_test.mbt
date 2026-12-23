///|
test "parse_exported_funcs returns MoonBit and JavaScript names" {
  let content =
    #|///|
    #|/// Mentions #export_name("doc_only") in a comment.
    #|pub fn helper() -> Int { 1 }
    #|
    #|///|
    #|#export_name("contactForm")
    #|pub fn contact_form(props : ContactFormProps) -> DomNode {
    #|  render(props)
    #|}
    #|
    #|///|
    #|#deprecated("use contact_form")
    #|#export_name("counter")
    #|pub fn counter(props : CounterProps) -> DomNode {
    #|  let label = "#export_name(\"string_only\")"
    #|  render(props, label)
    #|}
  assert_eq(@parser.parse_exported_funcs(content, "client.mbt"), [
    ("contact_form", "contactForm"),
    ("counter", "counter"),
  ])
}

///|
test "parse_exported_funcs returns nothing without annotations" {
  assert_eq(
    @parser.parse_exported_funcs("pub fn counter() -> Int { 1 }", "client.mbt"),
    [],
  )
  assert_eq(@parser.parse_exported_funcs("", "client.mbt"), [])
}
