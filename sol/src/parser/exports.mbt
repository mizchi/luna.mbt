// Export Parser
//
// Finds functions that a MoonBit source file exports to JavaScript.

///|
/// Names of the functions annotated with `#export_name("...")`, in source order.
///
/// Returns the MoonBit function name, not the exported symbol: generated
/// wrappers call the function, and island URLs and Props types derive from it.
/// Returns no names for the parts of a file that do not parse.
pub fn parse_exported_funcs(content : String, filename : String) -> Array[String] {
  let (impls, _) = @moonbit_parser.parse_string(content, name=filename)
  let names : Array[String] = []
  for item in impls {
    if item is TopFuncDef(fun_decl~, ..) &&
      fun_decl.type_name is None &&
      fun_decl.attrs.iter().any(attr => attr.name() is Some("export_name")) {
      names.push(fun_decl.name.name)
    }
  }
  names
}
