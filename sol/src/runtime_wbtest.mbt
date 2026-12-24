// Runtime internal tests

///|
test "select_bootstrap_mode - adapter on non-node uses export-only path" {
  let mode = select_bootstrap_mode(is_adapter=true, is_node=false)
  assert_true(mode is RuntimeBootstrapMode::AdapterExportOnly)
}

///|
test "select_bootstrap_mode - adapter on node initializes fs" {
  let mode = select_bootstrap_mode(is_adapter=true, is_node=true)
  assert_true(mode is RuntimeBootstrapMode::InitFsAndMaybeServe)
}

///|
test "select_bootstrap_mode - explicit edge runtime wins over node compat" {
  let mode = select_bootstrap_mode(
    is_adapter=true,
    is_node=true,
    is_edge_runtime=true,
  )
  assert_true(mode is RuntimeBootstrapMode::AdapterExportOnly)
}

///|
test "select_bootstrap_mode - standalone on node initializes fs" {
  let mode = select_bootstrap_mode(is_adapter=false, is_node=true)
  assert_true(mode is RuntimeBootstrapMode::InitFsAndMaybeServe)
}

///|
test "content_type_for_file maps common web assets" {
  assert_eq(content_type_for_file("app.js"), "application/javascript")
  assert_eq(content_type_for_file("app.mjs"), "application/javascript")
  assert_eq(content_type_for_file("app.css"), "text/css")
  assert_eq(content_type_for_file("logo.svg"), "image/svg+xml")
  assert_eq(content_type_for_file("index.html"), "text/html")
  assert_eq(content_type_for_file("data.json"), "application/json")
  assert_eq(content_type_for_file("app.js.map"), "application/json")
  assert_eq(
    content_type_for_file("site.webmanifest"),
    "application/manifest+json",
  )
  assert_eq(content_type_for_file("island.wasm"), "application/wasm")
  assert_eq(content_type_for_file("feed.xml"), "application/xml")
  assert_eq(content_type_for_file("photo.png"), "image/png")
  assert_eq(content_type_for_file("photo.jpeg"), "image/jpeg")
  assert_eq(content_type_for_file("photo.webp"), "image/webp")
  assert_eq(content_type_for_file("favicon.ico"), "image/x-icon")
  assert_eq(content_type_for_file("font.woff2"), "font/woff2")
  assert_eq(content_type_for_file("clip.mp4"), "video/mp4")
  assert_eq(content_type_for_file("doc.pdf"), "application/pdf")
  // Unknown extensions still fall back to text/plain.
  assert_eq(content_type_for_file("binary.unknownext"), "text/plain")
}

///|
priv struct RuntimeResponse {
  status : Int32
  content_type : String
  cache_control : String
  nosniff : String
  body : Bytes
}

///|
extern "js" fn fetch_runtime(
  handler : @mars.AppHandler,
  path : String,
) -> @js.Promise[RuntimeResponse] =
  #| async (handler, path) => {
  #|   const res = await handler(new Request("http://localhost" + path));
  #|   return {
  #|     status: res.status,
  #|     content_type: res.headers.get("content-type") ?? "",
  #|     cache_control: res.headers.get("cache-control") ?? "",
  #|     nosniff: res.headers.get("x-content-type-options") ?? "",
  #|     body: new Uint8Array(await res.arrayBuffer()),
  #|   };
  #| }

///|
extern "js" fn create_static_fixture(wasm : Bytes) -> String =
  #| (wasm) => {
  #|   const fs = process.getBuiltinModule("node:fs");
  #|   const os = process.getBuiltinModule("node:os");
  #|   const dir = fs.mkdtempSync(os.tmpdir() + "/sol-static-");
  #|   fs.writeFileSync(dir + "/island.wasm", wasm);
  #|   fs.writeFileSync(dir + "/hello.txt", "こんにちは");
  #|   return dir;
  #| }

///|
extern "js" fn remove_static_fixture(dir : String) -> Unit =
  #| (dir) => process.getBuiltinModule("node:fs").rmSync(dir, { recursive: true })

///|
async test "serve_static preserves bytes for mapped and local files" {
  // Valid Wasm with a custom section containing non-UTF-8 bytes.
  let wasm = b"\x00asm\x01\x00\x00\x00\x00\x03\x00\xff\xfe"
  let dir = create_static_fixture(wasm)
  defer remove_static_fixture(dir)
  let config = StaticFileConfig::dev().with_mapping(
    "mapped.wasm",
    dir + "/island.wasm",
  )
  let app = @mars.Server::new()
  serve_static(app, config={ ..config, local_dir: dir, })
  let handler = app.to_handler()
  for name in ["island.wasm", "mapped.wasm"] {
    let res = fetch_runtime(handler, "/static/" + name).wait()
    assert_eq(res.status, 200)
    assert_eq(res.content_type, "application/wasm")
    assert_eq(res.cache_control, config.cache_control)
    assert_eq(res.nosniff, "nosniff")
    assert_eq(res.body, wasm)
  }
  let text = fetch_runtime(handler, "/static/hello.txt").wait()
  assert_eq(text.content_type, "text/plain; charset=utf-8")
  assert_eq(text.body, @utf8.encode("こんにちは"))
  let missing = fetch_runtime(handler, "/static/missing.wasm").wait()
  assert_eq(missing.status, 404)
  assert_eq(missing.body, b"Not found: missing.wasm")
}

///|
async test "streaming_page keeps its HTML type and handler headers" {
  let app = @mars.Server::new()
  streaming_page(app, "/page", c => {
    c.set_header("Cache-Control", "no-store")
    @luna.text("streamed content")
  })
  let res = fetch_runtime(app.to_handler(), "/page").wait()
  assert_eq(res.status, 200)
  assert_eq(res.content_type, "text/html; charset=utf-8")
  assert_eq(res.cache_control, "no-store")
  assert_true(@utf8.decode(res.body).contains("streamed content"))
}
