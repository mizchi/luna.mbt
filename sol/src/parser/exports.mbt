// Export Parser
//
// Finds functions that a MoonBit source file exports to JavaScript.

///|
/// Functions annotated with `#export_name("...")`, in source order, as
/// (MoonBit name, JavaScript name) pairs.
///
/// The two names can differ. Generated wrappers, island URLs, and Props types
/// use the MoonBit name; only imports of the compiled module use the other.
/// Returns nothing for the parts of a file that do not parse.
pub fn parse_exported_funcs(
  content : String,
  filename : String,
) -> Array[(String, String)] {
  let (impls, _) = @moonbit_parser.parse_string(content, name=filename)
  let funcs : Array[(String, String)] = []
  for item in impls {
    if item is TopFuncDef(fun_decl~, ..) &&
      fun_decl.type_name is None &&
      find_export_name(fun_decl.attrs) is Some(js_name) {
      funcs.push((fun_decl.name.name, js_name))
    }
  }
  funcs
}

///|
fn find_export_name(attrs : @list.List[@attribute.Attribute]) -> String? {
  for attr in attrs {
    if attr.parsed is Some(Apply({ name: "export_name", .. }, props)) &&
      props.head() is Some(Expr(String(js_name))) {
      return Some(js_name)
    }
  }
  None
}
