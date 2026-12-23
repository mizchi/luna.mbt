///|
test "generate_server_pkg: uses modern import alias syntax" {
  let content = generate_server_pkg("tester/myapp/server")
  assert_true(content.contains("\"tester/myapp/server\" @app_server"))
  assert_true(content.contains("\"mizchi/sol_adapter_node\" @sol_node"))
  assert_true(!content.contains(" as @"))
  assert_true(!content.contains("\"mizchi/js_core\""))
  assert_true(content.contains("pkgtype(kind: \"executable\")"))
  assert_false(content.contains("is-main"))
  assert_false(content.contains("exports"))
}

///|
test "generate_server_pkg: cloudflare runtime does not import node adapter" {
  let content = generate_server_pkg(
    "tester/myapp/server",
    runtime=RuntimeCloudflare,
  )
  assert_true(
    content.contains("\"mizchi/sol_adapter_cloudflare\" @sol_cloudflare"),
  )
  assert_false(content.contains("sol_adapter_node"))
}

///|
test "generate_client_gen_pkg: uses modern import alias syntax" {
  let content = generate_client_gen_pkg("tester/myapp/client", "client")
  assert_true(content.contains("\"tester/myapp/client\" @client"))
  assert_true(content.contains("\"mizchi/js_browser/dom\" @js_dom"))
  assert_true(content.contains("\"mizchi/js_core\" @js"))
  assert_true(content.contains("\"mizchi/luna/dom/client\" @wc"))
  assert_true(!content.contains(" as @"))
  assert_true(content.contains("pkgtype(kind: \"foreign_library\")"))
  assert_false(content.contains("exports"))
}

///|
test "generate_hydrate_mbt: exports each wrapper with #export_name" {
  let content = generate_hydrate_mbt(
    [func_export_from_name("counter", "app/client")],
    "app_client",
  )
  assert_true(
    content.contains(
      "#export_name(\"__sol_internal__client_counter\")\npub fn __sol_internal__client_counter(",
    ),
  )
}

///|
test "generate_types_pkg: imports core/json for derive support" {
  let structs : Array[StructExport] = [
    {
      name: "CounterProps",
      raw_definition: "pub(all) struct CounterProps {\n  initial : Int\n}",
      package_path: "app/client",
      import_alias: "client",
    },
  ]
  let content = generate_types_pkg(structs)
  assert_true(content.contains("\"moonbitlang/core/json\""))
  assert_true(content.contains("\"mizchi/luna\" @luna"))
}
