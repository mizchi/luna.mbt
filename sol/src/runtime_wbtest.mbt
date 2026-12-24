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
