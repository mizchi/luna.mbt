// JS API - Generic wrappers using Any type for JavaScript consumption
//

///|
/// Opaque type for JS interop - represents any JS value
#external
pub type Any

// Signal operations with Any

///|
/// Create a signal with any value
#export_name("createSignal")
pub fn create_signal(initial : Any) -> @resource.Signal[Any] {
  @resource.signal(initial)
}

///|
/// Get signal value
#export_name("get")
pub fn get(sig : @resource.Signal[Any]) -> Any {
  sig.get()
}

///|
/// Set signal value
#export_name("set")
pub fn set(sig : @resource.Signal[Any], value : Any) -> Unit {
  sig.set(value)
}

///|
/// Update signal with function
#export_name("update")
pub fn update(sig : @resource.Signal[Any], f : (Any) -> Any) -> Unit {
  sig.update(f)
}

///|
/// Peek signal value without tracking
#export_name("peek")
pub fn peek(sig : @resource.Signal[Any]) -> Any {
  sig.peek()
}

///|
/// Subscribe to signal changes
#export_name("subscribe")
pub fn subscribe(
  sig : @resource.Signal[Any],
  callback : (Any) -> Unit,
) -> () -> Unit {
  @resource.on(sig, callback)
}

///|
/// Map signal to derived value
#export_name("map")
pub fn map(sig : @resource.Signal[Any], f : (Any) -> Any) -> () -> Any {
  @resource.sig_map(sig, f)
}

///|
/// Create a memo (computed value)
#export_name("createMemo")
pub fn create_memo(compute : () -> Any) -> () -> Any {
  @resource.memo(compute)
}

///|
/// Combine two signals
#export_name("combine")
pub fn combine(
  a : @resource.Signal[Any],
  b : @resource.Signal[Any],
  f : (Any, Any) -> Any,
) -> () -> Any {
  @resource.combine2(a, b, f)
}

///|
/// Create an effect (deferred execution via microtask, like Solid.js createEffect)
#export_name("effect")
pub fn effect(fn_ : () -> Unit) -> () -> Unit {
  @resource.effect(fn_)
}

///|
/// Create a render effect (immediate execution, like Solid.js createRenderEffect)
#export_name("renderEffect")
pub fn render_effect(fn_ : () -> Unit) -> () -> Unit {
  @resource.render_effect(fn_)
}

///|
/// Start batch updates
#export_name("batchStart")
pub fn batch_start() -> Unit {
  @resource.batch_start()
}

///|
/// End batch updates
#export_name("batchEnd")
pub fn batch_end() -> Unit {
  @resource.batch_end()
}

///|
/// Run function without tracking dependencies
#export_name("runUntracked")
pub fn run_untracked(f : () -> Any) -> Any {
  @resource.untracked(f)
}

///|
/// Run a function in a batch - all signal updates are batched
#export_name("batch")
pub fn batch(f : () -> Any) -> Any {
  @resource.batch(f)
}

///|
/// Register a cleanup function inside an effect
#export_name("onCleanup")
pub fn on_cleanup(cleanup : () -> Unit) -> Unit {
  @resource.on_cleanup(cleanup)
}

// ============================================================================
// Owner-based scope management (Solid.js style)
// ============================================================================

///|
/// Opaque Owner type for JS
pub struct JsOwner(@resource.Owner)

///|
/// Create a new reactive root scope
/// The function receives a dispose callback
#export_name("createRoot")
pub fn create_root(f : (() -> Unit) -> Any) -> Any {
  @resource.create_root(f)
}

///|
/// Get the current owner (if any)
#export_name("getOwner")
pub fn get_owner() -> JsOwner? {
  match @resource.get_owner() {
    Some(owner) => Some(JsOwner(owner))
    None => None
  }
}

///|
/// Run a function with a specific owner as current
#export_name("runWithOwner")
pub fn run_with_owner(owner : JsOwner, f : () -> Any) -> Any {
  @resource.run_with_owner(owner.0, f)
}

///|
/// Check if currently inside an owner scope
#export_name("hasOwner")
pub fn has_owner() -> Bool {
  @resource.has_owner()
}

///|
/// Queue a microtask (runs after current synchronous execution)
extern "js" fn queue_microtask(f : () -> Unit) -> Unit =
  #| (f) => queueMicrotask(f)

///|
/// Run a function once (Solid.js style onMount)
/// The callback is deferred via microtask to run after DOM is created and refs are bound.
/// onCleanup registered inside will run when the owner is disposed (component unmounts).
#export_name("onMount")
pub fn on_mount(fn_ : () -> Unit) -> Unit {
  // Capture current owner for later use
  let captured_owner = @resource.get_owner()

  // Queue microtask to run after current synchronous execution.
  // This ensures refs are bound before onMount runs.
  queue_microtask(fn() {
    match captured_owner {
      Some(owner) =>
        // Run with owner context so cleanup registration works
        @resource.run_with_owner(owner, fn() {
          // Run untracked (no dependency tracking)
          @resource.untracked(fn() {
            // Set up cleanup tracking
            let mount_cleanups : Array[() -> Unit] = []
            @resource.run_with_cleanup_tracking(mount_cleanups, fn_)
            // Transfer cleanups to owner so they run on unmount
            for cleanup in mount_cleanups {
              @resource.register_owner_cleanup(cleanup)
            }
          })
        })
      None =>
        // No owner - just run untracked
        @resource.untracked(fn_)
    }
  })
}

// ============================================================================
// DOM utilities (type-erased wrappers for JS)
// ============================================================================

///|
/// List rendering with reference-based DOM reuse (Solid-style)
/// Type-erased wrapper for @element.for_each
pub fn for_each(
  items : () -> Array[Any],
  render_item : (Any, Int32) -> @element.DomNode,
) -> @element.DomNode {
  @element.for_each(items, render_item)
}

///|
/// List rendering whose index is a getter that follows the row
pub fn for_each_indexed(
  items : () -> Array[Any],
  render_item : (Any, () -> Int32) -> @element.DomNode,
) -> @element.DomNode {
  @element.for_each_indexed(items, render_item)
}

// ============================================================================
// Re-export from @element for JS API
// ============================================================================

///|
#export_name("text")
pub fn text(content : String) -> @element.DomNode {
  @element.text(content)
}

///|
#export_name("textDyn")
pub fn text_dyn(get_content : () -> String) -> @element.DomNode {
  @element.text_dyn(get_content)
}

///|
#export_name("render")
pub fn render_to(root : @js_dom.Element, node : @element.DomNode) -> Unit {
  @element.render_to(root, node)
}

///|
#export_name("mount")
pub fn mount_to(root : @js_dom.Element, node : @element.DomNode) -> Unit {
  @element.mount_to(root, node)
}

///|
#export_name("show")
pub fn show(
  cond : () -> Bool,
  render : () -> @element.DomNode,
) -> @element.DomNode {
  @element.show(cond, render)
}

///|
#export_name("loading")
pub fn loading(
  when : () -> Bool,
  fallback : () -> @element.DomNode,
  render : () -> @element.DomNode,
) -> @element.DomNode {
  @element.loading(when~, fallback~, render)
}

///|
pub fn jsx(
  tag : String,
  attrs : Array[(String, @element.AttrValue)],
  children : Array[@element.DomNode],
) -> @element.DomNode {
  @element.jsx(tag, attrs, children)
}

///|
pub fn jsxs(
  tag : String,
  attrs : Array[(String, @element.AttrValue)],
  children : Array[@element.DomNode],
) -> @element.DomNode {
  @element.jsxs(tag, attrs, children)
}

///|
pub fn fragment(children : Array[@element.DomNode]) -> @element.DomNode {
  @element.fragment(children)
}

///|
pub fn create_element(
  tag : String,
  attrs : Array[(String, @element.AttrValue)],
  children : Array[@element.DomNode],
) -> @element.DomNode {
  @element.create_element(tag, attrs, children)
}

///|
/// A dynamic attribute removed while `getter` returns `undefined` or `null`
#export_name("attrDynamicOpt")
pub fn attr_dynamic_opt(getter : () -> @js.Any) -> @element.AttrValue {
  @element.attr_dynamic_opt(fn() {
    let v = getter()
    if @js.is_nullish(v) {
      None
    } else {
      Some(v.cast())
    }
  })
}

///|
/// A dynamic boolean attribute: present as `""` while `getter` returns true
#export_name("attrDynamicBool")
pub fn attr_dynamic_bool(getter : () -> Bool) -> @element.AttrValue {
  @element.attr_dynamic_bool(getter)
}

///|
/// Create an element with namespace (for SVG, MathML, etc.)
pub fn create_element_ns(
  ns : String,
  tag : String,
  attrs : Array[(String, @element.AttrValue)],
  children : Array[@element.DomNode],
) -> @element.DomNode {
  @element.create_element_ns(ns, tag, attrs, children)
}

///|
/// SVG namespace constant
#export_name("svgNs")
pub fn svg_ns() -> String {
  @element.svg_ns
}

///|
/// MathML namespace constant
#export_name("mathmlNs")
pub fn mathml_ns() -> String {
  @element.mathml_ns
}

///|
#export_name("events")
pub fn events() -> @element.HandlerMap {
  @element.events()
}

// ============================================================================
// Timer utilities
// ============================================================================

///|
/// Debounce signal updates using setTimeout
/// Returns a new signal that only updates after `delay_ms` milliseconds
/// of no changes to the source signal
#export_name("debounced")
pub fn debounced(
  sig : @resource.Signal[Any],
  delay_ms : Int32,
) -> @resource.Signal[Any] {
  @element.debounced(sig, delay_ms)
}

// ============================================================================
// Routes Definition
// ============================================================================

///|
/// Create a page route (simple version for JS)
#export_name("routePage")
pub fn route_page(path : String, component : String) -> @routes.Routes {
  @routes.Routes::Page(path~, component~, title="", meta=[])
}

///|
/// Create a page route with title
#export_name("routePageTitled")
pub fn route_page_titled(
  path : String,
  component : String,
  title : String,
) -> @routes.Routes {
  @routes.Routes::Page(path~, component~, title~, meta=[])
}

///|
/// Create a page route with full options
pub fn route_page_full(
  path : String,
  component : String,
  title : String,
  meta : Array[(String, String)],
) -> @routes.Routes {
  @routes.Routes::Page(path~, component~, title~, meta~)
}

///|

// ============================================================================
// Client Router
// ============================================================================

///|
/// BrowserRouter for SPA navigation
pub struct BrowserRouter(@browser_router.BrowserRouter)

///|
/// Create a BrowserRouter from routes definition
pub fn create_router(
  routes : Array[@routes.Routes],
  base~ : String = "",
) -> BrowserRouter {
  @browser_router.BrowserRouter::new(routes, base~)
}

///|
/// Navigate to a path (adds to history)
#export_name("routerNavigate")
pub fn router_navigate(router : BrowserRouter, path : String) -> Unit {
  router.0.navigate(path)
}

///|
/// Replace current path (does not add to history)
#export_name("routerReplace")
pub fn router_replace(router : BrowserRouter, path : String) -> Unit {
  router.0.replace(path)
}

///|
/// Dispose router listeners
#export_name("routerDispose")
pub fn router_dispose(router : BrowserRouter) -> Unit {
  router.0.dispose()
}

///|
/// Get current path
#export_name("routerGetPath")
pub fn router_get_path(router : BrowserRouter) -> String {
  router.0.get_path()
}

///|
/// Get current match result
#export_name("routerGetMatch")
pub fn router_get_match(router : BrowserRouter) -> @routes.RoutesMatch? {
  router.0.get_match()
}

///|
/// Get base path
#export_name("routerGetBase")
pub fn router_get_base(router : BrowserRouter) -> String {
  router.0.get_base()
}

// ============================================================================
// Context API (Solid.js style)
// ============================================================================

///|
/// Context wrapper for JS
pub struct JsContext(@resource.Context[Any])

///|
/// Create a new context with a default value
#export_name("createContext")
pub fn create_context(default_value : Any) -> JsContext {
  JsContext(@resource.create_context(default_value))
}

///|
/// Provide a context value for the duration of a function
#export_name("provide")
pub fn provide(ctx : JsContext, value : Any, f : () -> Any) -> Any {
  @resource.provide(ctx.0, value, f)
}

///|
/// Use a context value - returns the current provided value or default
#export_name("useContext")
pub fn use_context(ctx : JsContext) -> Any {
  @resource.use_context(ctx.0)
}

// ============================================================================
// Resource API (Async state management)
// ============================================================================

///|
/// Resource wrapper for JS
pub struct JsResource(@resource.Resource[Any])

///|
/// AsyncState wrapper for JS
pub struct JsAsyncState(@ui.AsyncState[Any])

///|
/// Create a Resource from a Promise-style fetcher
/// The fetcher receives (resolve, reject) callbacks
#export_name("createResource")
pub fn create_resource(
  fetcher : ((Any) -> Unit, (String) -> Unit) -> Unit,
) -> JsResource {
  JsResource(@resource.resource(fetcher))
}

///|
/// Create a deferred Resource (starts pending, resolve/reject manually)
#export_name("createDeferred")
pub fn create_deferred() -> (JsResource, (Any) -> Unit, (String) -> Unit) {
  let (res, resolve, reject) = @resource.deferred()
  (JsResource(res), resolve, reject)
}

///|
/// Get current async state (reactive)
#export_name("resourceGet")
pub fn resource_get(res : JsResource) -> JsAsyncState {
  JsAsyncState(res.0.get())
}

///|
/// Peek current state without tracking
#export_name("resourcePeek")
pub fn resource_peek(res : JsResource) -> JsAsyncState {
  JsAsyncState(res.0.peek())
}

///|
/// Trigger refetch
#export_name("resourceRefetch")
pub fn resource_refetch(res : JsResource) -> Unit {
  res.0.refetch()
}

///|
/// Check if currently pending
#export_name("resourceIsPending")
pub fn resource_is_pending(res : JsResource) -> Bool {
  res.0.is_pending()
}

///|
/// Returns a reactive getter for pending state
#export_name("resourcePendingGetter")
pub fn resource_pending_getter(res : JsResource) -> () -> Bool {
  res.0.pending()
}

///|
/// Check if successfully loaded
#export_name("resourceIsSuccess")
pub fn resource_is_success(res : JsResource) -> Bool {
  res.0.is_success()
}

///|
/// Check if failed
#export_name("resourceIsFailure")
pub fn resource_is_failure(res : JsResource) -> Bool {
  res.0.is_failure()
}

///|
/// Get value if success, undefined otherwise
#export_name("resourceValue")
pub fn resource_value(res : JsResource) -> Any {
  match res.0.value() {
    Some(v) => v
    None => undefined()
  }
}

///|
/// Get error if failure, undefined otherwise
#export_name("resourceError")
pub fn resource_error(res : JsResource) -> Any {
  match res.0.error() {
    Some(e) => js_any_from_string(e)
    None => undefined()
  }
}

///|
/// JS undefined value
extern "js" fn undefined() -> Any =
  #| () => undefined

// AsyncState helpers

///|
/// Check if state is pending
#export_name("stateIsPending")
pub fn state_is_pending(state : JsAsyncState) -> Bool {
  state.0.is_pending()
}

///|
/// Check if state is success
#export_name("stateIsSuccess")
pub fn state_is_success(state : JsAsyncState) -> Bool {
  state.0.is_success()
}

///|
/// Check if state is failure
#export_name("stateIsFailure")
pub fn state_is_failure(state : JsAsyncState) -> Bool {
  state.0.is_failure()
}

///|
/// Get value from state if success
#export_name("stateValue")
pub fn state_value(state : JsAsyncState) -> Any {
  match state.0.value() {
    Some(v) => v
    None => undefined()
  }
}

///|
/// Get error from state if failure
#export_name("stateError")
pub fn state_error(state : JsAsyncState) -> Any {
  match state.0.error() {
    Some(e) => js_any_from_string(e)
    None => undefined()
  }
}

///|
/// Convert String to JS Any
extern "js" fn js_any_from_string(s : String) -> Any =
  #| (s) => s

// ============================================================================
// Portal API (SolidJS-style Portal)
// ============================================================================

///|
/// Convert element DomNode to portal DomNode
fn to_portal_node(n : @element.DomNode) -> @portal.DomNode {
  @portal.DomNode::Raw(n.to_dom())
}

///|
/// Convert portal DomNode to element DomNode (as Raw)
fn from_portal_node(n : @portal.DomNode) -> @element.DomNode {
  @element.dom_node(n.to_dom())
}

///|
/// Create a portal that renders children into document.body
/// Returns a placeholder node at the original location
pub fn portal_to_body(children : Array[@element.DomNode]) -> @element.DomNode {
  let portal_children = children.map(to_portal_node)
  from_portal_node(@portal.portal_to_body(portal_children))
}

///|
/// Create a portal that renders children into a specific selector
pub fn portal_to_selector(
  selector : String,
  children : Array[@element.DomNode],
) -> @element.DomNode {
  let portal_children = children.map(to_portal_node)
  from_portal_node(@portal.portal_to_selector(selector, portal_children))
}

///|
/// Create a portal with Shadow DOM encapsulation
pub fn portal_with_shadow(
  children : Array[@element.DomNode],
) -> @element.DomNode {
  let portal_children = children.map(to_portal_node)
  from_portal_node(@portal.portal_with_shadow(portal_children))
}

///|
/// Create a portal to a specific element with Shadow DOM
pub fn portal_to_element_with_shadow(
  mount : @js_dom.Element,
  children : Array[@element.DomNode],
) -> @element.DomNode {
  let portal_children = children.map(to_portal_node)
  from_portal_node(@portal.portal_to_with_shadow(mount, portal_children))
}
