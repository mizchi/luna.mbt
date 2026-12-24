// Sol Routes internal tests

///|
test "compile simple sol page route" {
  async fn home_handler(_props : PageProps) -> @server_dom.ServerNode {
    @server_dom.ServerNode::sync(@luna.text("Home"))
  }

  let routes = [
    SolRoutes::Page(
      path="/",
      handler=PageHandler(home_handler),
      title="Home",
      meta=[],
      revalidate=None,
      cache=None,
    ),
  ]
  let compiled = compile_sol_routes(routes)
  assert_eq(compiled.length(), 1)
  assert_eq(compiled[0].pattern, "/")
  assert_eq(compiled[0].title, "Home")
  assert_true(compiled[0].kind is SolRouteKind::Page)
}

///|
test "compile sol layout with children" {
  async fn home_handler(_props : PageProps) -> @server_dom.ServerNode {
    @server_dom.ServerNode::sync(@luna.text("Dashboard"))
  }

  fn layout_handler(
    _props : PageProps,
    children : @server_dom.ServerNode,
  ) -> @server_dom.ServerNode raise _ {
    children
  }

  let routes = [
    SolRoutes::Layout(segment="/admin", layout=layout_handler, children=[
      SolRoutes::Page(
        path="/dashboard",
        handler=PageHandler(home_handler),
        title="Dashboard",
        meta=[],
        revalidate=None,
        cache=None,
      ),
    ]),
  ]
  let compiled = compile_sol_routes(routes)
  assert_eq(compiled.length(), 1)
  assert_eq(compiled[0].pattern, "/admin/dashboard")
  assert_eq(compiled[0].layouts.length(), 1)
}

///|
test "compile asset-scoped routes carries inherited styles and scripts" {
  async fn home_handler(_props : PageProps) -> @server_dom.ServerNode {
    @server_dom.ServerNode::sync(@luna.text("Home"))
  }

  let routes = [
    assets(
      [
        page("/", home_handler, styles=["./home.css"], scripts=[
          "./home.client.ts",
        ]),
      ],
      styles=["./layout.css"],
      scripts=["./layout.client.ts"],
    ),
  ]
  let compiled = compile_sol_routes(routes)
  assert_eq(compiled.length(), 1)
  assert_eq(compiled[0].styles, ["./layout.css", "./home.css"])
  assert_eq(compiled[0].scripts, ["./layout.client.ts", "./home.client.ts"])
}

///|
test "compile sol api routes" {
  async fn get_handler(_props : PageProps) -> Json {
    Json::Json({ "status": "ok" })
  }

  async fn post_handler(_props : PageProps) -> Json {
    Json::Json({ "created": true })
  }

  let routes = [
    SolRoutes::Get(path="/api/users", handler=ApiHandler(get_handler)),
    SolRoutes::Post(path="/api/users", handler=ApiHandler(post_handler)),
  ]
  let compiled = compile_sol_routes(routes)
  assert_eq(compiled.length(), 2)
  assert_eq(compiled[0].pattern, "/api/users")
  assert_true(compiled[0].kind is SolRouteKind::GetApi)
  assert_eq(compiled[1].pattern, "/api/users")
  assert_true(compiled[1].kind is SolRouteKind::PostApi)
}

///|
test "is_api_route_kind - returns true for API kinds" {
  assert_true(is_api_route_kind(SolRouteKind::GetApi))
  assert_true(is_api_route_kind(SolRouteKind::PostApi))
  assert_true(is_api_route_kind(SolRouteKind::PutApi))
  assert_true(is_api_route_kind(SolRouteKind::DeleteApi))
  assert_true(is_api_route_kind(SolRouteKind::PatchApi))
}

///|
test "is_api_route_kind - returns false for page kind" {
  assert_false(is_api_route_kind(SolRouteKind::Page))
}

///|
test "extract param names from sol routes" {
  async fn user_handler(_props : PageProps) -> @server_dom.ServerNode {
    @server_dom.ServerNode::sync(@luna.text("User"))
  }

  let routes = [
    SolRoutes::Page(
      path="/users/:userId/posts/:postId",
      handler=PageHandler(user_handler),
      title="User Post",
      meta=[],
      revalidate=None,
      cache=None,
    ),
  ]
  let compiled = compile_sol_routes(routes)
  assert_eq(compiled.length(), 1)
  assert_eq(compiled[0].param_names, ["userId", "postId"])
}

///|
test "page with no layout has empty layouts array" {
  async fn home_handler(_props : PageProps) -> @server_dom.ServerNode {
    @server_dom.ServerNode::sync(@luna.text("Home"))
  }

  let routes = [
    SolRoutes::Page(
      path="/",
      handler=PageHandler(home_handler),
      title="Home",
      meta=[],
      revalidate=None,
      cache=None,
    ),
  ]
  let compiled = compile_sol_routes(routes)
  assert_eq(compiled.length(), 1)
  assert_eq(compiled[0].layouts.length(), 0)
}

///|
test "page with single layout (root only)" {
  async fn home_handler(_props : PageProps) -> @server_dom.ServerNode {
    @server_dom.ServerNode::sync(@luna.text("Home"))
  }

  fn root_layout(
    _props : PageProps,
    children : @server_dom.ServerNode,
  ) -> @server_dom.ServerNode raise _ {
    children
  }

  let routes = [
    SolRoutes::Layout(segment="", layout=root_layout, children=[
      SolRoutes::Page(
        path="/",
        handler=PageHandler(home_handler),
        title="Home",
        meta=[],
        revalidate=None,
        cache=None,
      ),
    ]),
  ]
  let compiled = compile_sol_routes(routes)
  assert_eq(compiled.length(), 1)
  assert_eq(compiled[0].pattern, "/")
  assert_eq(compiled[0].layouts.length(), 1)
}

///|
test "page with nested layouts (root + admin)" {
  async fn admin_home_handler(_props : PageProps) -> @server_dom.ServerNode {
    @server_dom.ServerNode::sync(@luna.text("Admin Home"))
  }

  fn root_layout(
    _props : PageProps,
    children : @server_dom.ServerNode,
  ) -> @server_dom.ServerNode raise _ {
    children
  }

  fn admin_layout(
    _props : PageProps,
    children : @server_dom.ServerNode,
  ) -> @server_dom.ServerNode raise _ {
    children
  }

  let routes = [
    SolRoutes::Layout(segment="", layout=root_layout, children=[
      SolRoutes::Layout(segment="/admin", layout=admin_layout, children=[
        SolRoutes::Page(
          path="/",
          handler=PageHandler(admin_home_handler),
          title="Admin",
          meta=[],
          revalidate=None,
          cache=None,
        ),
      ]),
    ]),
  ]
  let compiled = compile_sol_routes(routes)
  assert_eq(compiled.length(), 1)
  assert_eq(compiled[0].pattern, "/admin")
  assert_eq(compiled[0].layouts.length(), 2)
}

///|
test "page with deeply nested layouts (3 levels)" {
  async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
    @server_dom.ServerNode::sync(@luna.text("Deep"))
  }

  fn layout1(
    _props : PageProps,
    children : @server_dom.ServerNode,
  ) -> @server_dom.ServerNode raise _ {
    children
  }

  fn layout2(
    _props : PageProps,
    children : @server_dom.ServerNode,
  ) -> @server_dom.ServerNode raise _ {
    children
  }

  fn layout3(
    _props : PageProps,
    children : @server_dom.ServerNode,
  ) -> @server_dom.ServerNode raise _ {
    children
  }

  let routes = [
    SolRoutes::Layout(segment="", layout=layout1, children=[
      SolRoutes::Layout(segment="/a", layout=layout2, children=[
        SolRoutes::Layout(segment="/b", layout=layout3, children=[
          SolRoutes::Page(
            path="/c",
            handler=PageHandler(page_handler),
            title="Deep Page",
            meta=[],
            revalidate=None,
            cache=None,
          ),
        ]),
      ]),
    ]),
  ]
  let compiled = compile_sol_routes(routes)
  assert_eq(compiled.length(), 1)
  assert_eq(compiled[0].pattern, "/a/b/c")
  assert_eq(compiled[0].layouts.length(), 3)
}

///|
test "render_meta_tags escapes meta values" {
  let html = render_meta_tags([
    ("description", "A < B & \"quoted\""),
    ("og:title", "Tom's blog"),
  ])
  assert_true(html.contains("<meta name=\"description\""))
  assert_true(html.contains("content=\"A &lt; B &amp; &quot;quoted&quot;\""))
  assert_true(html.contains("content=\"Tom&#39;s blog\""))
}

///|
test "should_use_streaming skips ISR routes with cache" {
  let cfg = RouterConfig::default().with_streaming_ssr()
  let cfg_isr = cfg.with_isr_cache(@isr.MemoryCache::new())
  assert_true(should_use_streaming(cfg, false, None))
  assert_false(should_use_streaming(cfg, true, None))
  assert_false(should_use_streaming(cfg_isr, false, Some(60)))
}

///|
test "cache_strategy_to_header_value uses stable wire values" {
  assert_eq(
    cache_strategy_to_header_value(CacheStrategy::AlwaysFetch),
    "always-fetch",
  )
  assert_eq(
    cache_strategy_to_header_value(CacheStrategy::StaleWhileRevalidate),
    "stale-while-revalidate",
  )
}

///|
extern "js" fn ffi_stream_to_text(stream : @js.Any) -> @js.Promise[String] =
  #| (stream) => new Response(stream).text()

///|
struct TestHttpResponse {
  status : Int32
  body : String
  content_type : String?
  fragment_response : String?
  cache_strategy : String?
  no_sniff : String?
  x_custom : String?
  isr_status : String?
  cdn_cache : String?
  cache_control : String?
}

///|
/// Keep async cases batched and reset shared ISR state after each scenario.
async fn run_async_test_with_cleanup(body : async () -> Unit) -> Unit {
  defer {
    isr_in_flight.val = Set([])
  }
  body()
}

///|
fn rewrite_cached_entry_timestamp(
  cache : @isr.MemoryCache,
  path : String,
  generated_at : Int64,
) -> Unit {
  let key = @isr.cache_key(path, [])
  match @isr.ISRCache::get(cache, key) {
    Some(entry) =>
      @isr.ISRCache::put(
        cache,
        key,
        @isr.CacheEntry::new(entry.html, generated_at, entry.revalidate),
      )
    None => abort("missing cache entry for " + key)
  }
}

///|
fn mark_cached_entry_fresh(cache : @isr.MemoryCache, path : String) -> Unit {
  rewrite_cached_entry_timestamp(cache, path, @isr.now_ms() + 100000000L)
}

///|
fn mark_cached_entry_stale(cache : @isr.MemoryCache, path : String) -> Unit {
  rewrite_cached_entry_timestamp(cache, path, @isr.now_ms() - 61000L)
}

///|
fn count_substring(haystack : String, needle : String) -> Int32 {
  if needle.is_empty() {
    0
  } else {
    let mut parts = 0
    for _part in haystack.split(needle) {
      parts += 1
    }
    parts - 1
  }
}

// ============================================================================
// Query Normalization Tests
// ============================================================================

///|
test "strip_query_string removes query from path" {
  assert_eq(strip_query_string("/foo?a=1&b=2"), "/foo")
  assert_eq(strip_query_string("/no-query"), "/no-query")
  assert_eq(strip_query_string("/path?"), "/path")
  assert_eq(strip_query_string("/?x=1"), "/")
}

///|
test "cache_key normalizes query param order" {
  // Different query param orders produce the same cache key
  let key1 = @isr.cache_key("/search", [("b", "2"), ("a", "1")])
  let key2 = @isr.cache_key("/search", [("a", "1"), ("b", "2")])
  assert_eq(key1, key2)
  assert_eq(key1, "isr:/search?a=1&b=2")
}

///|
test "cache_key with stripped path has no query duplication" {
  // After strip_query_string, path should not contain query
  let path = strip_query_string("/search?b=2&a=1")
  let key = @isr.cache_key(path, [("a", "1"), ("b", "2")])
  assert_eq(key, "isr:/search?a=1&b=2")
  // Without stripping, path would be "/search?b=2&a=1" causing duplication
  let bad_key = @isr.cache_key("/search?b=2&a=1", [("a", "1"), ("b", "2")])
  assert_eq(bad_key, "isr:/search?b=2&a=1?a=1&b=2") // double query - broken
}

// ============================================================================
// STALE Revalidation Dedup Tests
// ============================================================================

///|
test "isr_in_flight dedup set prevents duplicate revalidation scheduling" {
  // Verify the in-flight tracking mechanism
  let key = "isr:/test-dedup"
  assert_false(isr_in_flight.val.contains(key))
  isr_in_flight.val.insert(key)
  assert_true(isr_in_flight.val.contains(key))
  // Second add is a no-op, set still contains it
  isr_in_flight.val.insert(key)
  assert_true(isr_in_flight.val.contains(key))
  // Clean up
  isr_in_flight.val.remove(key)
  assert_false(isr_in_flight.val.contains(key))
}

///|
extern "js" fn ffi_call_app_handler_with_headers(
  handler : @mars.AppHandler,
  meth : String,
  url : String,
  headers_list : FixedArray[String],
) -> @js_async.Promise[TestHttpResponse] =
  #| async (handler, meth, url, headersList) => {
  #|   const headers = {};
  #|   for (let i = 0; i < headersList.length; i += 2) {
  #|     headers[headersList[i]] = headersList[i + 1];
  #|   }
  #|   const req = new Request(url, { method: meth, headers });
  #|   const res = await handler(req);
  #|   return {
  #|     status: res.status,
  #|     body: await res.text(),
  #|     content_type: res.headers.get("content-type") ?? undefined,
  #|     fragment_response: res.headers.get("x-sol-fragment-response") ?? undefined,
  #|     cache_strategy: res.headers.get("x-sol-cache-strategy") ?? undefined,
  #|     no_sniff: res.headers.get("x-content-type-options") ?? undefined,
  #|     x_custom: res.headers.get("x-custom") ?? undefined,
  #|     isr_status: res.headers.get("x-sol-isr-status") ?? undefined,
  #|     cdn_cache: res.headers.get("x-sol-cdn-cache") ?? undefined,
  #|     cache_control: res.headers.get("cache-control") ?? undefined,
  #|   };
  #| }

///|
extern "js" fn ffi_call_app_handler_with_headers_and_body(
  handler : @mars.AppHandler,
  meth : String,
  url : String,
  headers_list : FixedArray[String],
  body : String,
) -> @js_async.Promise[TestHttpResponse] =
  #| async (handler, meth, url, headersList, body) => {
  #|   const headers = new Headers();
  #|   for (let i = 0; i < headersList.length; i += 2) {
  #|     headers.set(headersList[i], headersList[i + 1]);
  #|   }
  #|   const req = {
  #|     method: meth,
  #|     url,
  #|     headers,
  #|     text: async () => body,
  #|   };
  #|   const res = await handler(req);
  #|   return {
  #|     status: res.status,
  #|     body: await res.text(),
  #|     content_type: res.headers.get("content-type") ?? undefined,
  #|     fragment_response: res.headers.get("x-sol-fragment-response") ?? undefined,
  #|     cache_strategy: res.headers.get("x-sol-cache-strategy") ?? undefined,
  #|     no_sniff: res.headers.get("x-content-type-options") ?? undefined,
  #|     x_custom: res.headers.get("x-custom") ?? undefined,
  #|     isr_status: res.headers.get("x-sol-isr-status") ?? undefined,
  #|     cdn_cache: res.headers.get("x-sol-cdn-cache") ?? undefined,
  #|     cache_control: res.headers.get("cache-control") ?? undefined,
  #|   };
  #| }

///|
async test "ffi_create_streaming_response wraps body with header/footer" {
  run_async_test_with_cleanup(() => {
    let header = "<!doctype html><html><body><header>H</header>"
    let footer = "<footer>F</footer></body></html>"
    let shell : @luna.Node[Unit, String] = @luna.h("main", [], [
      @luna.text("Hello Stream"),
    ])
    let stream = ffi_create_streaming_response(async fn(write) {
      write(header)
      @portable_stream.render_to_stream(
        shell,
        @portable_stream.StreamWriter::from_callback(write),
      )
      write(footer)
    })
    let html = ffi_stream_to_text(stream).wait()
    assert_true(html.has_prefix(header))
    assert_true(html.contains("<main>Hello Stream</main>"))
    assert_true(html.has_suffix(footer))
  })
}

///|
extern "js" fn ffi_call_app_handler(
  handler : @mars.AppHandler,
  meth : String,
  url : String,
  fragment : Bool,
) -> @js_async.Promise[TestHttpResponse] =
  #| async (handler, meth, url, fragment) => {
  #|   const headers = {};
  #|   if (fragment) headers["X-Sol-Fragment"] = "true";
  #|   const req = new Request(url, { method: meth, headers });
  #|   const res = await handler(req);
  #|   return {
  #|     status: res.status,
  #|     body: await res.text(),
  #|     content_type: res.headers.get("content-type") ?? undefined,
  #|     fragment_response: res.headers.get("x-sol-fragment-response") ?? undefined,
  #|     cache_strategy: res.headers.get("x-sol-cache-strategy") ?? undefined,
  #|     no_sniff: res.headers.get("x-content-type-options") ?? undefined,
  #|     x_custom: res.headers.get("x-custom") ?? undefined,
  #|     isr_status: res.headers.get("x-sol-isr-status") ?? undefined,
  #|     cdn_cache: res.headers.get("x-sol-cdn-cache") ?? undefined,
  #|     cache_control: res.headers.get("cache-control") ?? undefined,
  #|   };
  #| }

///|
async test "register_routes serves typed Json from legacy api resolver" {
  run_async_test_with_cleanup(() => {
    let app = @mars.Server::new()
    let routes = [@routes.Get(path="/api/legacy/:id", handler="legacy-get")]
    let page_resolver : (String, Ctx, RouteParams) -> @luna.Node[Unit, String]? = fn(
      _component,
      _ctx,
      _params,
    ) {
      None
    }
    let api_resolver = fn(handler : String, _ctx : Ctx, params : RouteParams) {
      if handler == "legacy-get" {
        let json : Json = {
          "id": params.get_param("id").unwrap_or("missing"),
          "ok": true,
        }
        Some(json)
      } else {
        None
      }
    }
    register_routes(app, routes, page_resolver, api_resolver)

    let res = ffi_call_app_handler(
      app.to_handler(),
      "GET",
      "http://localhost/api/legacy/42",
      false,
    ).wait()
    assert_eq(res.status, 200)
    assert_true(res.content_type.unwrap_or("").contains("application/json"))
    assert_eq(res.no_sniff, Some("nosniff"))
    assert_true(res.body.contains("\"id\":\"42\""))
    assert_true(res.body.contains("\"ok\":true"))
  })
}

///|
extern "js" fn ffi_raw_response_with_nosniff_header() -> @web_http.Response =
  #| () => new Response("raw-custom-header", {
  #|   status: 200,
  #|   headers: { "X-Content-Type-Options": "raw-nosniff" },
  #| })

///|
fn test_root_template(marker : String) -> String {
  "<!DOCTYPE html><html><head><title>__LUNA_TITLE__</title>__LUNA_PRELOAD____LUNA_HEAD__</head><body><div id=\"" +
  marker +
  "\">__LUNA_MAIN__</div></body></html>"
}

///|
async test "register_sol_routes serves page, fragment, and ISR variants" {
  run_async_test_with_cleanup(() => {
    async fn full_page_scenario() -> Unit {
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        @server_dom.ServerNode::sync(
          @luna.h("main", [], [@luna.text("streaming")]),
        )
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/",
            handler=PageHandler(page_handler),
            title="Home",
            meta=[],
            revalidate=None,
            cache=None,
          ),
        ],
        config=RouterConfig::default()
          .with_streaming_ssr()
          .with_loader_url("/assets/loader.mjs")
          .with_root_template(test_root_template("custom-root")),
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_true(res.body.contains("custom-root"))
      assert_false(res.body.contains("<div id=\"app\">"))
      assert_true(
        res.body.contains(
          "<script type=\"module\" src=\"/assets/loader.mjs\"></script>",
        ),
      )
      assert_eq(res.cache_strategy, Some("always-fetch"))
    }

    async fn fragment_scenario() -> Unit {
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        @server_dom.ServerNode::sync(
          @luna.h("main", [], [@luna.text("fragment")]),
        )
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/",
            handler=PageHandler(page_handler),
            title="Home",
            meta=[],
            revalidate=None,
            cache=None,
          ),
        ],
        config=RouterConfig::default().with_streaming_ssr(),
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/",
        true,
      ).wait()
      assert_eq(res.status, 200)
      assert_true(res.body.contains("<template data-sol-outlet=\"main\">"))
      assert_true(res.body.contains("<template data-sol-title>"))
      assert_false(res.body.contains("<!DOCTYPE html>"))
      assert_eq(res.fragment_response, Some("true"))
    }

    async fn isr_variant_scenario() -> Unit {
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        @server_dom.ServerNode::sync(@luna.h("main", [], [@luna.text("isr")]))
      }

      let app = @mars.Server::new()
      let marker = "isr-root"
      let config = RouterConfig::default()
        .with_streaming_ssr()
        .with_loader_url("/assets/loader.mjs")
        .with_root_template(test_root_template(marker))
        .with_isr_cache(@isr.MemoryCache::new())
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/",
            handler=PageHandler(page_handler),
            title="Home",
            meta=[],
            revalidate=Some(60),
            cache=None,
          ),
        ],
        config~,
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_true(res.body.contains("id=\"\{marker}\""))
      assert_false(res.body.contains("<div id=\"app\">"))
      assert_eq(res.cache_strategy, Some("always-fetch"))
    }

    full_page_scenario()
    fragment_scenario()
    isr_variant_scenario()
  })
}

///|
async test "register_sol_routes serves raw response without HTML or JSON wrapping" {
  run_async_test_with_cleanup(() => {
    async fn media_handler(props : PageProps) -> @web_http.Response {
      let id = props.get_param("id").unwrap_or("missing")
      @web_http.Response::text_("range:" + id, 206)
    }

    let app = @mars.Server::new()
    register_sol_routes(app, [raw_get("/media/:id", media_handler)])
    let res = ffi_call_app_handler(
      app.to_fetch_handler(),
      "GET",
      "http://localhost/media/clip-1",
      false,
    ).wait()
    assert_eq(res.status, 206)
    assert_eq(res.body, "range:clip-1")
    assert_true(res.content_type.unwrap_or("").contains("text/plain"))
    assert_eq(res.fragment_response, None)
  })
}

///|
async test "register_sol_routes merges middleware headers into raw response" {
  run_async_test_with_cleanup(() => {
    async fn media_handler(_props : PageProps) -> @web_http.Response {
      @web_http.Response::text_("raw-body", 200)
    }

    async fn custom_header_handler(_props : PageProps) -> @web_http.Response {
      ffi_raw_response_with_nosniff_header()
    }

    let app = @mars.Server::new()
    register_sol_routes(app, [
      with_mw([@middleware.security_headers()], [
        raw_get("/secure-media", media_handler),
        raw_get("/custom-secure-media", custom_header_handler),
      ]),
    ])
    let res = ffi_call_app_handler(
      app.to_fetch_handler(),
      "GET",
      "http://localhost/secure-media",
      false,
    ).wait()
    assert_eq(res.status, 200)
    assert_eq(res.body, "raw-body")
    assert_eq(res.no_sniff, Some("nosniff"))
    assert_eq(res.cache_control, Some("no-cache, no-store, must-revalidate"))
    let custom_res = ffi_call_app_handler(
      app.to_fetch_handler(),
      "GET",
      "http://localhost/custom-secure-media",
      false,
    ).wait()
    assert_eq(custom_res.status, 200)
    assert_eq(custom_res.body, "raw-custom-header")
    assert_eq(custom_res.no_sniff, Some("raw-nosniff"))
    assert_eq(
      custom_res.cache_control,
      Some("no-cache, no-store, must-revalidate"),
    )
  })
}

///|
async test "register_sol_routes injects config route and component assets once" {
  run_async_test_with_cleanup(() => {
    async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
      with_style("./panel.css", @luna.h("main", [], [@luna.text("Assets")]))
    }

    let app = @mars.Server::new()
    register_sol_routes(
      app,
      [
        page("/", page_handler, styles=["./route.css"], scripts=[
          "./route.client.ts",
        ]),
      ],
      config=RouterConfig::default()
        .with_style("./app.css")
        .with_style("./route.css")
        .with_client_script("./app.client.ts")
        .with_root_template(test_root_template("assets-root")),
    )

    let res = ffi_call_app_handler(
      app.to_handler(),
      "GET",
      "http://localhost/",
      false,
    ).wait()
    assert_eq(res.status, 200)
    assert_true(
      res.body.contains("<link rel=\"stylesheet\" href=\"/static/app.css\">"),
    )
    assert_true(
      res.body.contains("<link rel=\"stylesheet\" href=\"/static/route.css\">"),
    )
    assert_true(
      res.body.contains("<link rel=\"stylesheet\" href=\"/static/panel.css\">"),
    )
    assert_true(
      res.body.contains(
        "<script type=\"module\" src=\"/static/app.client.ts\"></script>",
      ),
    )
    assert_true(
      res.body.contains(
        "<script type=\"module\" src=\"/static/route.client.ts\"></script>",
      ),
    )
    assert_eq(count_substring(res.body, "/static/route.css"), 1)
    assert_true(res.body.contains("<main>Assets</main>"))
  })
}

///|
async test "register_sol_routes keeps API headers, honours ApiResponse status and non-ISR pages omit ISR status" {
  run_async_test_with_cleanup(() => {
    async fn api_header_scenario() -> Unit {
      async fn api_handler(props : PageProps) -> Json {
        props.set_header("X-Custom", "from-api")
        Json::Json({ "ok": true })
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [
          SolRoutes::Get(
            path="/api/custom-header",
            handler=ApiHandler(api_handler),
          ),
        ],
        config=RouterConfig::default(),
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/api/custom-header",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_eq(res.content_type, Some("application/json"))
      assert_eq(res.no_sniff, Some("nosniff"))
      assert_eq(res.x_custom, Some("from-api"))
    }

    async fn api_error_status_scenario() -> Unit {
      async fn api_handler(props : PageProps) -> Json {
        bad_request("name is required").apply(props)
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [
          SolRoutes::Get(
            path="/api/bad-request",
            handler=ApiHandler(api_handler),
          ),
        ],
        config=RouterConfig::default(),
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/api/bad-request",
        false,
      ).wait()
      assert_eq(res.status, 400)
      assert_true(res.body.contains("name is required"))
    }

    async fn api_not_found_status_scenario() -> Unit {
      async fn api_handler(props : PageProps) -> Json {
        not_found_response(message="missing").apply(props)
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [SolRoutes::Get(path="/api/missing", handler=ApiHandler(api_handler))],
        config=RouterConfig::default(),
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/api/missing",
        false,
      ).wait()
      assert_eq(res.status, 404)
    }

    async fn api_payload_status_scenario() -> Unit {
      async fn api_handler(_props : PageProps) -> Json {
        // The payload carries its own "status" key. It must not be read as
        // the HTTP status.
        Json::Json({ "status": Json::Json((418 : Int32)) })
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [
          SolRoutes::Get(
            path="/api/payload-status",
            handler=ApiHandler(api_handler),
          ),
        ],
        config=RouterConfig::default(),
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/api/payload-status",
        false,
      ).wait()
      assert_eq(res.status, 200)
    }

    async fn api_explicit_status_scenario() -> Unit {
      async fn api_handler(props : PageProps) -> Json {
        props.set_status(202)
        Json::Json({ "accepted": true })
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [
          SolRoutes::Get(
            path="/api/explicit-status",
            handler=ApiHandler(api_handler),
          ),
        ],
        config=RouterConfig::default(),
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/api/explicit-status",
        false,
      ).wait()
      assert_eq(res.status, 202)
    }

    async fn non_isr_status_scenario() -> Unit {
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        @server_dom.ServerNode::sync(@luna.h("p", [], [@luna.text("no-isr")]))
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/no-isr",
            handler=PageHandler(page_handler),
            title="NoISR",
            meta=[],
            revalidate=None,
            cache=None,
          ),
        ],
        config=RouterConfig::default(),
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/no-isr",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_true(res.isr_status is None)
    }

    api_header_scenario()
    api_error_status_scenario()
    api_not_found_status_scenario()
    api_payload_status_scenario()
    api_explicit_status_scenario()
    non_isr_status_scenario()
  })
}

// ============================================================================
// ISR Cache State Transition Tests (HTTP level)
// ============================================================================

///|
async test "ISR lifecycle covers cache transitions and fragment bypass" {
  run_async_test_with_cleanup(() => {
    async fn lifecycle_scenario() -> Unit {
      let call_count = Ref(0)
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        call_count.val = call_count.val + 1
        @server_dom.ServerNode::sync(
          @luna.h("p", [], [@luna.text("render-" + call_count.val.to_string())]),
        )
      }

      let cache = @isr.MemoryCache::new()
      let app = @mars.Server::new()
      let config = RouterConfig::default()
        .with_isr_cache(cache)
        .with_root_template(test_root_template("isr-lifecycle"))
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/isr-life",
            handler=PageHandler(page_handler),
            title="ISR",
            meta=[],
            revalidate=Some(60),
            cache=None,
          ),
        ],
        config~,
      )

      let handler = app.to_handler()

      let res1 = ffi_call_app_handler(
        handler, "GET", "http://localhost/isr-life", false,
      ).wait()
      assert_eq(res1.status, 200)
      assert_eq(res1.isr_status, Some("MISS"))
      assert_true(res1.body.contains("render-1"))
      assert_eq(call_count.val, 1)

      let cache_key = @isr.cache_key("/isr-life", [])
      assert_true(@isr.ISRCache::get(cache, cache_key) is Some(_))

      mark_cached_entry_fresh(cache, "/isr-life")

      let res2 = ffi_call_app_handler(
        handler, "GET", "http://localhost/isr-life", false,
      ).wait()
      assert_eq(res2.status, 200)
      assert_eq(res2.isr_status, Some("HIT"))
      assert_true(res2.body.contains("render-1"))
      assert_eq(call_count.val, 1)

      mark_cached_entry_stale(cache, "/isr-life")

      let res3 = ffi_call_app_handler(
        handler, "GET", "http://localhost/isr-life", false,
      ).wait()
      assert_eq(res3.status, 200)
      assert_eq(res3.isr_status, Some("STALE"))
      assert_true(res3.body.contains("render-1"))
    }

    async fn fragment_bypass_scenario() -> Unit {
      let call_count = Ref(0)
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        call_count.val = call_count.val + 1
        @server_dom.ServerNode::sync(
          @luna.h("p", [], [@luna.text("frag-" + call_count.val.to_string())]),
        )
      }

      let app = @mars.Server::new()
      let config = RouterConfig::default().with_isr_cache(
        @isr.MemoryCache::new(),
      )
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/isr-frag",
            handler=PageHandler(page_handler),
            title="ISRFrag",
            meta=[],
            revalidate=Some(600),
            cache=None,
          ),
        ],
        config~,
      )

      let handler = app.to_handler()
      let res1 = ffi_call_app_handler(
        handler, "GET", "http://localhost/isr-frag", false,
      ).wait()
      assert_eq(res1.isr_status, Some("MISS"))
      assert_eq(call_count.val, 1)

      let res2 = ffi_call_app_handler(
        handler, "GET", "http://localhost/isr-frag", true,
      ).wait()
      assert_eq(res2.status, 200)
      assert_true(res2.isr_status is None)
      assert_eq(call_count.val, 2)
    }

    lifecycle_scenario()
    fragment_bypass_scenario()
  })
}

// ============================================================================
// CDNCacheStrategy Header Tests (HTTP level)
// ============================================================================

///|
async test "CDN cache strategies set expected headers" {
  run_async_test_with_cleanup(() => {
    async fn cdn_swr_scenario() -> Unit {
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        @server_dom.ServerNode::sync(@luna.h("p", [], [@luna.text("cdn-swr")]))
      }

      let app = @mars.Server::new()
      let config = RouterConfig::default()
        .with_isr_cache(@isr.MemoryCache::new())
        .with_cache_strategy(@isr.CDNCacheStrategy::CdnSwr(3600))
        .with_root_template(test_root_template("cdn"))
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/cdn-page",
            handler=PageHandler(page_handler),
            title="CDN",
            meta=[],
            revalidate=Some(60),
            cache=None,
          ),
        ],
        config~,
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/cdn-page",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_eq(
        res.cache_control,
        Some("s-maxage=60, stale-while-revalidate=3600"),
      )
      assert_eq(res.cdn_cache, Some("cdn-swr"))
      assert_eq(res.isr_status, Some("MISS"))
    }

    async fn hybrid_scenario() -> Unit {
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        @server_dom.ServerNode::sync(@luna.h("p", [], [@luna.text("hybrid")]))
      }

      let app = @mars.Server::new()
      let config = RouterConfig::default()
        .with_isr_cache(@isr.MemoryCache::new())
        .with_cache_strategy(@isr.CDNCacheStrategy::Hybrid(10, 60))
        .with_root_template(test_root_template("hybrid"))
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/hybrid-page",
            handler=PageHandler(page_handler),
            title="Hybrid",
            meta=[],
            revalidate=Some(120),
            cache=None,
          ),
        ],
        config~,
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/hybrid-page",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_eq(
        res.cache_control,
        Some("s-maxage=10, stale-while-revalidate=60"),
      )
      assert_eq(res.cdn_cache, Some("hybrid"))
    }

    async fn app_isr_scenario() -> Unit {
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        @server_dom.ServerNode::sync(@luna.h("p", [], [@luna.text("app-isr")]))
      }

      let app = @mars.Server::new()
      let config = RouterConfig::default()
        .with_isr_cache(@isr.MemoryCache::new())
        .with_cache_strategy(@isr.CDNCacheStrategy::AppIsr)
        .with_root_template(test_root_template("app-isr"))
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/app-isr-page",
            handler=PageHandler(page_handler),
            title="AppISR",
            meta=[],
            revalidate=Some(60),
            cache=None,
          ),
        ],
        config~,
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/app-isr-page",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_eq(res.cache_control, Some("private, no-store"))
      assert_eq(res.cdn_cache, Some("app-isr"))
    }

    async fn default_strategy_scenario() -> Unit {
      async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
        @server_dom.ServerNode::sync(@luna.h("p", [], [@luna.text("default")]))
      }

      let app = @mars.Server::new()
      let config = RouterConfig::default()
        .with_isr_cache(@isr.MemoryCache::new())
        .with_root_template(test_root_template("default"))
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/default-isr",
            handler=PageHandler(page_handler),
            title="Default",
            meta=[],
            revalidate=Some(60),
            cache=None,
          ),
        ],
        config~,
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/default-isr",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_true(res.cdn_cache is None)
      assert_eq(res.isr_status, Some("MISS"))
    }

    cdn_swr_scenario()
    hybrid_scenario()
    app_isr_scenario()
    default_strategy_scenario()
  })
}

// ============================================================================
// ISR Render Flag Tests
// ============================================================================

///|
async test "ISR render flags and request guards behave as expected" {
  run_async_test_with_cleanup(() => {
    async fn isr_flag_scenario() -> Unit {
      let isr_flag = Ref(false)
      async fn page_handler(props : PageProps) -> @server_dom.ServerNode {
        isr_flag.val = props.is_isr_render
        @server_dom.ServerNode::sync(@luna.h("p", [], [@luna.text("isr-flag")]))
      }

      let app = @mars.Server::new()
      let config = RouterConfig::default()
        .with_isr_cache(@isr.MemoryCache::new())
        .with_root_template(test_root_template("flag"))
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/isr-flag",
            handler=PageHandler(page_handler),
            title="ISRFlag",
            meta=[],
            revalidate=Some(60),
            cache=None,
          ),
        ],
        config~,
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/isr-flag",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_eq(res.isr_status, Some("MISS"))
      assert_true(isr_flag.val)
    }

    async fn isr_header_guard_scenario() -> Unit {
      let auth_header = Ref("unexpected")
      let raw_header = Ref("unexpected")
      let cookie_header = Ref("unexpected")
      async fn page_handler(props : PageProps) -> @server_dom.ServerNode {
        auth_header.val = props.header("Authorization").unwrap_or("none")
        raw_header.val = props.raw_header("X-Secret").unwrap_or("none")
        cookie_header.val = props.cookie("session").unwrap_or("none")
        @server_dom.ServerNode::sync(@luna.h("p", [], [@luna.text("blocked")]))
      }

      let app = @mars.Server::new()
      let config = RouterConfig::default()
        .with_isr_cache(@isr.MemoryCache::new())
        .with_root_template(test_root_template("header-guard"))
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/isr-header-guard",
            handler=PageHandler(page_handler),
            title="ISRHeaderGuard",
            meta=[],
            revalidate=Some(60),
            cache=None,
          ),
        ],
        config~,
      )

      let res = ffi_call_app_handler_with_headers(
        app.to_handler(),
        "GET",
        "http://localhost/isr-header-guard",
        [
          "Authorization", "Bearer secret-token", "Cookie", "session=top-secret",
          "X-Secret", "classified",
        ],
      ).wait()
      assert_eq(res.status, 200)
      assert_eq(res.isr_status, Some("MISS"))
      assert_eq(auth_header.val, "none")
      assert_eq(raw_header.val, "none")
      assert_eq(cookie_header.val, "none")
    }

    async fn isr_body_guard_scenario() -> Unit {
      let seen_body = Ref("unexpected")
      async fn page_handler(props : PageProps) -> @server_dom.ServerNode {
        seen_body.val = match props.body_json() {
          Some(json) => json.stringify()
          None => "none"
        }
        @server_dom.ServerNode::sync(
          @luna.h("p", [], [@luna.text("body-guard")]),
        )
      }

      let app = @mars.Server::new()
      let config = RouterConfig::default()
        .with_isr_cache(@isr.MemoryCache::new())
        .with_root_template(test_root_template("body-guard"))
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/isr-body-guard",
            handler=PageHandler(page_handler),
            title="ISRBodyGuard",
            meta=[],
            revalidate=Some(60),
            cache=None,
          ),
        ],
        config~,
      )

      let res = ffi_call_app_handler_with_headers_and_body(
        app.to_handler(),
        "GET",
        "http://localhost/isr-body-guard",
        ["Content-Type", "application/json"],
        "{\"secret\":\"top-secret\"}",
      ).wait()
      assert_eq(res.status, 200)
      assert_eq(res.isr_status, Some("MISS"))
      assert_eq(seen_body.val, "none")
    }

    async fn isr_response_guard_scenario() -> Unit {
      async fn page_handler(props : PageProps) -> @server_dom.ServerNode {
        props.set_status(418)
        props.set_header("X-Custom", "blocked")
        props.text("direct-response-should-not-win")
        @server_dom.ServerNode::sync(
          @luna.h("p", [], [@luna.text("still-rendered")]),
        )
      }

      let app = @mars.Server::new()
      let config = RouterConfig::default()
        .with_isr_cache(@isr.MemoryCache::new())
        .with_root_template(test_root_template("response-guard"))
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/isr-response-guard",
            handler=PageHandler(page_handler),
            title="ISRResponseGuard",
            meta=[],
            revalidate=Some(60),
            cache=None,
          ),
        ],
        config~,
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/isr-response-guard",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_eq(res.isr_status, Some("MISS"))
      assert_true(res.x_custom is None)
      assert_true(res.body.contains("still-rendered"))
      assert_false(res.body.contains("direct-response-should-not-win"))
    }

    isr_flag_scenario()
    isr_header_guard_scenario()
    isr_body_guard_scenario()
    isr_response_guard_scenario()
  })
}

///|
async test "non-ISR render exposes request context safely" {
  run_async_test_with_cleanup(() => {
    async fn non_isr_flag_scenario() -> Unit {
      let isr_flag = Ref(true)
      async fn page_handler(props : PageProps) -> @server_dom.ServerNode {
        isr_flag.val = props.is_isr_render
        @server_dom.ServerNode::sync(@luna.h("p", [], [@luna.text("no-isr")]))
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/no-isr-flag",
            handler=PageHandler(page_handler),
            title="NoISR",
            meta=[],
            revalidate=None,
            cache=None,
          ),
        ],
        config=RouterConfig::default(),
      )

      let res = ffi_call_app_handler(
        app.to_handler(),
        "GET",
        "http://localhost/no-isr-flag",
        false,
      ).wait()
      assert_eq(res.status, 200)
      assert_false(isr_flag.val)
    }

    async fn non_isr_headers_scenario() -> Unit {
      let auth_header = Ref("missing")
      let raw_header = Ref("missing")
      let cookie_header = Ref("missing")
      async fn page_handler(props : PageProps) -> @server_dom.ServerNode {
        auth_header.val = props.header("Authorization").unwrap_or("none")
        raw_header.val = props.raw_header("X-Secret").unwrap_or("none")
        cookie_header.val = props.cookie("session").unwrap_or("none")
        @server_dom.ServerNode::sync(@luna.h("p", [], [@luna.text("non-isr")]))
      }

      let app = @mars.Server::new()
      register_sol_routes(
        app,
        [
          SolRoutes::Page(
            path="/non-isr-header-access",
            handler=PageHandler(page_handler),
            title="NonISRHeaderAccess",
            meta=[],
            revalidate=None,
            cache=None,
          ),
        ],
        config=RouterConfig::default(),
      )

      let res = ffi_call_app_handler_with_headers(
        app.to_handler(),
        "GET",
        "http://localhost/non-isr-header-access",
        [
          "Authorization", "Bearer ok-token", "Cookie", "session=visible", "X-Secret",
          "visible-raw",
        ],
      ).wait()
      assert_eq(res.status, 200)
      assert_eq(auth_header.val, "Bearer ok-token")
      assert_eq(raw_header.val, "visible-raw")
      assert_eq(cookie_header.val, "visible")
    }

    non_isr_flag_scenario()
    non_isr_headers_scenario()
  })
}

///|
async test "ISR: STALE revalidation updates cache with fresh entry" {
  run_async_test_with_cleanup(() => {
    let call_count = Ref(0)
    async fn page_handler(_props : PageProps) -> @server_dom.ServerNode {
      call_count.val = call_count.val + 1
      @server_dom.ServerNode::sync(
        @luna.h("p", [], [@luna.text("dedup-" + call_count.val.to_string())]),
      )
    }

    let cache = @isr.MemoryCache::new()
    let app = @mars.Server::new()
    let config = RouterConfig::default()
      .with_isr_cache(cache)
      .with_root_template(test_root_template("dedup"))
    register_sol_routes(
      app,
      [
        SolRoutes::Page(
          path="/isr-dedup",
          handler=PageHandler(page_handler),
          title="Dedup",
          meta=[],
          revalidate=Some(60),
          cache=None,
        ),
      ],
      config~,
    )

    let handler = app.to_handler()

    // 1. MISS → render and cache
    let res1 = ffi_call_app_handler(
      handler, "GET", "http://localhost/isr-dedup", false,
    ).wait()
    assert_eq(res1.isr_status, Some("MISS"))
    assert_eq(call_count.val, 1)

    mark_cached_entry_stale(cache, "/isr-dedup")

    // 2. STALE triggers revalidation
    let res2 = ffi_call_app_handler(
      handler, "GET", "http://localhost/isr-dedup", false,
    ).wait()
    assert_eq(res2.isr_status, Some("STALE"))
    assert_true(res2.body.contains("dedup-1")) // Stale content returned
    // MemoryCache runs revalidation synchronously, so cache is now updated
    assert_eq(call_count.val, 2) // Revalidation triggered
    let updated_entry = @isr.ISRCache::get(
      cache,
      @isr.cache_key("/isr-dedup", []),
    )
    match updated_entry {
      Some(entry) => {
        assert_true(entry.html.contains("dedup-2"))
        mark_cached_entry_fresh(cache, "/isr-dedup")
      }
      None => fail("expected refreshed cache entry")
    }

    // 3. Next request after revalidation → HIT (cache was refreshed)
    let res3 = ffi_call_app_handler(
      handler, "GET", "http://localhost/isr-dedup", false,
    ).wait()
    assert_eq(res3.isr_status, Some("HIT"))
    assert_true(res3.body.contains("dedup-2")) // Fresh content from revalidation
    assert_eq(call_count.val, 2) // No additional render
    isr_in_flight.val = Set([])
  })
}

///|
async test "ISR: query requests bypass shared cache" {
  run_async_test_with_cleanup(() => {
    let call_count = Ref(0)
    async fn page_handler(props : PageProps) -> @server_dom.ServerNode {
      call_count.val = call_count.val + 1
      let tag = props.get_query("tag").unwrap_or("none")
      @server_dom.ServerNode::sync(
        @luna.h("p", [], [@luna.text(tag + "-" + call_count.val.to_string())]),
      )
    }

    let cache = @isr.MemoryCache::new()
    let app = @mars.Server::new()
    let config = RouterConfig::default()
      .with_isr_cache(cache)
      .with_cache_strategy(@isr.CDNCacheStrategy::CdnSwr(3600))
      .with_root_template(test_root_template("query-bypass"))
    register_sol_routes(
      app,
      [
        SolRoutes::Page(
          path="/isr-query",
          handler=PageHandler(page_handler),
          title="ISRQuery",
          meta=[],
          revalidate=Some(60),
          cache=None,
        ),
      ],
      config~,
    )

    let handler = app.to_handler()

    let res1 = ffi_call_app_handler(
      handler, "GET", "http://localhost/isr-query?tag=first", false,
    ).wait()
    assert_eq(res1.status, 200)
    assert_eq(res1.isr_status, Some("BYPASS"))
    assert_true(res1.body.contains("first-1"))
    assert_eq(res1.cache_control, Some("private, no-store"))

    let res2 = ffi_call_app_handler(
      handler, "GET", "http://localhost/isr-query?tag=second", false,
    ).wait()
    assert_eq(res2.status, 200)
    assert_eq(res2.isr_status, Some("BYPASS"))
    assert_true(res2.body.contains("second-2"))
    assert_eq(call_count.val, 2)
    assert_true(
      @isr.ISRCache::get(cache, @isr.cache_key("/isr-query", [])) is None,
    )
  })
}

///|
test "ApiResponse::status maps every variant to its HTTP status" {
  assert_eq(ok([]).status(), 200)
  assert_eq(bad_request("bad").status(), 400)
  assert_eq(unauthorized().status(), 401)
  assert_eq(forbidden().status(), 403)
  assert_eq(not_found_response().status(), 404)
  assert_eq(error_response("boom").status(), 500)
  assert_eq(error_response("teapot", status=418).status(), 418)
  assert_eq(redirect_to("/elsewhere").status(), 302)
  assert_eq(redirect_permanent_to("/elsewhere").status(), 301)
}

///|
test "extract_param_names strips a regex constraint" {
  assert_eq(extract_param_names("/user/:id").join(","), "id")
  assert_eq(extract_param_names("/user/:version{[0-9]+}").join(","), "version")
  assert_eq(
    extract_param_names("/user/:id/posts/:postId").join(","),
    "id,postId",
  )
  assert_eq(extract_param_names("/user/[id]").join(","), "id")
  // Catch-all params are tracked separately by extract_catch_all.
  assert_eq(extract_param_names("/docs/[...slug]").join(","), "")
}

///|
test "compiled route keeps the bare param name for a regex constraint" {
  async fn handler(_props : PageProps) -> Json {
    { "ok": Json::Json(true) }
  }

  let compiled = compile_sol_routes([
    SolRoutes::Get(path="/user/:version{[0-9]+}", handler=ApiHandler(handler)),
  ])
  assert_eq(compiled.length(), 1)
  assert_eq(compiled[0].param_names.join(","), "version")
}
