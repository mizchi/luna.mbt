// Island Collector - Collect island exports and Props types

// =============================================================================
// Export Types
// =============================================================================

///|
/// Exported function with signature
pub(all) struct FuncExport {
  name : String
  js_name : String // Export name in the compiled client module; usually `name`
  signature : String
  contract : ClientComponentContract
  package_path : String
  import_alias : String
  source_pattern : String // The island pattern from config (e.g., "app/client")
}

///|
/// Exported struct definition (Props types)
pub(all) struct StructExport {
  name : String
  raw_definition : String
  package_path : String
  import_alias : String
}

///|
#derive(Eq, Show, Debug)
pub(all) enum ClientReturnKind {
  ClientReturnDomNode
  ClientReturnVNode
  ClientReturnUnsupported
}

///|
pub extend ClientReturnKind with @debug.Debug::{to_repr}

///|
pub extend ClientReturnKind with Show::{to_string, output}

///|
pub extend ClientReturnKind with Eq::{not_equal, equal}

///|
pub(all) struct ClientComponentContract {
  props_type : String?
  return_kind : ClientReturnKind
}

///|
fn ClientComponentContract::can_hydrate(self : ClientComponentContract) -> Bool {
  match self.props_type {
    None => false
    Some(_) =>
      match self.return_kind {
        ClientReturnDomNode | ClientReturnVNode => true
        ClientReturnUnsupported => false
      }
  }
}

///|
fn client_component_contract_from_signature(
  signature : String,
) -> ClientComponentContract {
  {
    props_type: extract_client_props_type(signature),
    return_kind: classify_client_return_type(signature),
  }
}

///|
fn extract_client_props_type(signature : String) -> String? {
  match signature.find("(") {
    None => None
    Some(start) =>
      match find_matching_paren(signature, start) {
        None => None
        Some(end) => {
          let params_str = signature[start + 1:end].to_owned()
          let params = split_params(params_str)
          if params.length() != 1 {
            return None
          }
          let param = normalize_param_type(params[0])
          if is_props_type_name(param) {
            Some(param)
          } else {
            None
          }
        }
      }
  }
}

///|
fn normalize_param_type(param : String) -> String {
  let trimmed = param.trim().to_owned()
  match trimmed.find(":") {
    Some(colon) => trimmed[colon + 1:].trim().to_owned()
    None => trimmed
  }
}

///|
fn is_props_type_name(type_name : String) -> Bool {
  type_name.has_suffix("Props")
}

///|
fn classify_client_return_type(signature : String) -> ClientReturnKind {
  match extract_signature_return_type(signature) {
    None => ClientReturnUnsupported
    Some(ret) =>
      if ret == "DomNode" || ret.has_suffix(".DomNode") {
        ClientReturnDomNode
      } else if ret == "Node[Unit, String]" ||
        ret.has_prefix("@luna.Node[") ||
        ret.has_prefix("@core.Node[") {
        ClientReturnVNode
      } else {
        ClientReturnUnsupported
      }
  }
}

///|
fn extract_signature_return_type(signature : String) -> String? {
  match signature.find("(") {
    None => None
    Some(start) =>
      match find_matching_paren(signature, start) {
        None => None
        Some(end) => {
          let tail = signature[end + 1:].to_owned()
          match tail.find("->") {
            None => None
            Some(arrow) => {
              let ret = tail[arrow + 2:].trim().to_owned()
              Some(strip_raise_suffix(ret))
            }
          }
        }
      }
  }
}

///|
fn strip_raise_suffix(type_name : String) -> String {
  match type_name.find(" raise ") {
    Some(idx) => type_name[:idx].trim().to_owned()
    None => type_name
  }
}

// =============================================================================
// Island Name Utilities
// =============================================================================

///|
/// Extract clean island name from export name
/// Removes "island_client_" or "island_" prefix
pub fn extract_island_name(name : String) -> String {
  if name.has_prefix("island_client_") {
    name[14:].to_owned()
  } else if name.has_prefix("island_") {
    name[7:].to_owned()
  } else {
    name
  }
}

///|
/// Generate import alias from package path
pub fn generate_import_alias(
  package_path : String,
  category : String,
) -> String {
  // e.g., "myproject/islands/counter" -> "island_counter"
  // e.g., "myproject/pages/home" -> "page_home"
  // e.g., "myproject/components" -> "components"
  let parts = package_path.split("/").to_array()
  if parts.length() == 0 {
    return "unknown"
  }
  let last = parts[parts.length() - 1].to_owned()
  match category {
    "island" => "island_\{last}"
    "page" => "page_\{last}"
    _ => last
  }
}

///|
/// Generate export name
pub fn generate_export_name(
  fn_name : String,
  import_alias : String,
  category : String,
) -> String {
  match category {
    "island" =>
      // hydrate -> hydrate_counter
      if fn_name == "hydrate" {
        import_alias // island_counter
      } else {
        "\{import_alias}_\{fn_name}"
      }
    "page" =>
      // page -> page_home
      if fn_name == "page" {
        import_alias // page_home
      } else {
        "\{import_alias}_\{fn_name}"
      }
    _ => fn_name
  }
}

// =============================================================================
// Function Collection
// =============================================================================

///|
/// Collect all pub functions from island directories
fn collect_island_functions(
  cwd : String,
  config : SolConfig,
) -> Array[FuncExport] {
  let exports : Array[FuncExport] = []
  let island_files = find_mbti_files(cwd, config.islands)
  for tuple in island_files {
    let (source_pattern, dir_path, content) = tuple
    guard extract_package_path(content) is Some(pkg_path) else { continue }
    // Use last part of package path as alias
    let parts = pkg_path.split("/").to_array()
    let import_alias = if parts.length() > 0 {
      parts[parts.length() - 1].to_owned()
    } else {
      "unknown"
    }
    let js_names = Map::from_array(
      collect_annotated_exports_with_fs(
        @fs_adapter.NodeFsAdapter::new(),
        dir_path,
      ),
    )
    let funcs = parse_mbti(content)
    for func in funcs {
      let (name, sig) = func
      exports.push(FuncExport::{
        name,
        js_name: js_names.get(name).unwrap_or(name),
        signature: sig,
        contract: client_component_contract_from_signature(sig),
        package_path: pkg_path,
        import_alias,
        source_pattern,
      })
    }
  }
  exports
}

// =============================================================================
// Struct Collection
// =============================================================================

///|
/// Collect Props struct definitions from island source files (.mbt)
/// This parses source directly, not mbti, to avoid circular dependency
fn collect_island_structs_from_source(
  cwd : String,
  config : SolConfig,
) -> Array[StructExport] {
  let fs = @fs_adapter.NodeFsAdapter::new()
  collect_island_structs_from_source_with_fs(fs, cwd, config)
}

///|
fn[FS : @env.FileSystem] collect_island_structs_from_source_with_fs(
  fs : FS,
  cwd : String,
  config : SolConfig,
) -> Array[StructExport] {
  let exports : Array[StructExport] = []
  for pattern in config.islands {
    let base_path = @path.join2(cwd, pattern)
    // List all .mbt files in the directory
    if fs.exists_sync(base_path) {
      try {
        let entries = fs.readdir_sync(base_path)
        for entry in entries {
          if entry.has_suffix(".mbt") && !entry.has_suffix("_test.mbt") {
            let file_path = @path.join2(base_path, entry)
            let content = fs.read_file_sync(file_path)
            // Parse struct definitions from source
            let structs = @parser.parse_struct_defs(content, entry)
            let props_structs = @parser.get_props_structs(structs)
            // Get package info from moon.pkg
            let pkg_path = @path.join2(base_path, "moon.pkg")
            let import_alias = get_dir_name(base_path)
            for s in props_structs {
              exports.push(StructExport::{
                name: s.name,
                raw_definition: s.raw_definition,
                package_path: pattern, // Will be resolved later
                import_alias,
              })
            }
            let _ = pkg_path
          }
        }
      } catch {
        _ => ()
      }
    }
  }
  exports
}

///|
/// Extract component name from Props type name
/// e.g., "CounterProps" -> "counter", "MyWidgetProps" -> "my_widget"
pub fn extract_component_name_from_props(props_name : String) -> String {
  // Remove "Props" suffix
  let name = if props_name.has_suffix("Props") {
    props_name[:props_name.length() - 5].to_owned()
  } else {
    props_name
  }
  // Convert PascalCase to snake_case
  let buf = StringBuilder()
  let chars = name.to_array()
  for i, c in chars {
    if c >= 'A' && c <= 'Z' {
      if i > 0 {
        buf.write_char('_')
      }
      // Convert to lowercase
      buf.write_char((c.to_int() + 32).unsafe_to_char())
    } else {
      buf.write_char(c)
    }
  }
  buf.to_string()
}

///|
/// Check if component is a Web Component (Wc prefix in Props name or wc_ prefix in component name)
pub fn is_web_component(component_name : String) -> Bool {
  component_name.has_prefix("wc_")
}

///|
/// Collect the island functions of a client package (for user-managed exports
/// mode): functions annotated with `#export_name`, after any names listed in the
/// deprecated `link.js.exports` manifest option. Returns
/// (MoonBit name, JavaScript name) pairs.
fn collect_exported_islands(island_dir : String) -> Array[(String, String)] {
  let fs = @fs_adapter.NodeFsAdapter::new()
  collect_exported_islands_with_fs(fs, island_dir)
}

///|
fn[FS : @env.FileSystem] collect_exported_islands_with_fs(
  fs : FS,
  island_dir : String,
) -> Array[(String, String)] {
  let annotated = collect_annotated_exports_with_fs(fs, island_dir)
  // For a function in both places, MoonBit exports only the annotated name.
  let exports = read_exports_from_pkg_with_fs(fs, island_dir)
    .filter(name => !annotated.iter().any(item => item.0 == name))
    .map(name => (name, name))
  exports.append(annotated)
  exports
}

///|
/// Collect the functions annotated with `#export_name` in a package directory.
fn[FS : @env.FileSystem] collect_annotated_exports_with_fs(
  fs : FS,
  package_dir : String,
) -> Array[(String, String)] {
  let exports : Array[(String, String)] = []
  let entries = fs.readdir_sync(package_dir) catch { _ => return exports }
  // Directory order depends on the file system; keep generated code stable.
  entries.sort()
  for entry in entries {
    guard entry.has_suffix(".mbt") &&
      !entry.has_suffix("_test.mbt") &&
      !entry.has_suffix("_wbtest.mbt") else {
      continue
    }
    let content = fs.read_file_sync(@path.join2(package_dir, entry)) catch {
      _ => continue
    }
    exports.append(@parser.parse_exported_funcs(content, entry))
  }
  exports
}

///|
/// Read `link.js.exports` from moon.pkg or moon.pkg.json. MoonBit deprecates
/// this option in favor of `#export_name`; existing projects may still use it.
/// Prefer moon.pkg, matching MoonBit's manifest selection.
fn[FS : @env.FileSystem] read_exports_from_pkg_with_fs(
  fs : FS,
  island_dir : String,
) -> Array[String] {
  let pkg_path = @path.join2(island_dir, "moon.pkg")
  if fs.exists_sync(pkg_path) {
    let content = fs.read_file_sync(pkg_path) catch { _ => return [] }
    let { ast, diagnostics, .. } = @moon_config.parse_moon_pkg(content)
    guard diagnostics.errors.is_empty() else { return [] }
    guard @moon_config.find_field_in_options(ast, "link") is Some(Map(fields~, ..)) else {
      return []
    }
    guard @moon_config.find_field(fields, "js") is Some(Map(fields=js_fields, ..)) else {
      return []
    }
    guard @moon_config.find_field(js_fields, "exports") is Some(Array(items~, ..)) else {
      return []
    }
    let exports : Array[String] = []
    for item in items {
      if item is String(str~, ..) {
        exports.push(str)
      }
    }
    return exports
  }
  let legacy_path = @path.join2(island_dir, "moon.pkg.json")
  let content = fs.read_file_sync(legacy_path) catch { _ => return [] }
  let json = @json.parse(content.clamped_view()) catch { _ => return [] }
  guard json is Object(obj) else { return [] }
  match obj.get("link") {
    Some(Object(link)) =>
      match link.get("js") {
        Some(Object(js)) =>
          match js.get("exports") {
            Some(Array(exports)) => {
              let result : Array[String] = []
              for e in exports {
                guard e is String(s) else { continue }
                result.push(s)
              }
              result
            }
            _ => []
          }
        _ => []
      }
    _ => []
  }
}

///|
/// Generate FuncExport from export name (for user-managed exports mode)
/// Derives Props type from function name using convention:
/// counter -> CounterProps, contact_form -> ContactFormProps
fn func_export_from_name(
  name : String,
  source_pattern : String,
  js_name? : String = name,
) -> FuncExport {
  // Convert snake_case to PascalCase for Props type
  let props_type = snake_to_pascal(name) + "Props"
  FuncExport::{
    name,
    js_name,
    signature: "(\{props_type}) -> DomNode", // Assumed signature
    contract: {
      props_type: Some(props_type),
      return_kind: ClientReturnDomNode,
    },
    package_path: source_pattern,
    import_alias: get_dir_name(source_pattern),
    source_pattern,
  }
}
