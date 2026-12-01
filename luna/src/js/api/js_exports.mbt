// Convert JavaScript arrays at the export boundary. The MoonBit API keeps Array.

///|
pub fn for_each_js(
  items : () -> FixedArray[Any],
  render_item : (Any, Int32) -> @element.DomNode,
) -> @element.DomNode {
  for_each(() => Array::from_fixed_array(items()), render_item)
}

///|
pub fn for_each_indexed_js(
  items : () -> FixedArray[Any],
  render_item : (Any, () -> Int32) -> @element.DomNode,
) -> @element.DomNode {
  for_each_indexed(() => Array::from_fixed_array(items()), render_item)
}

///|
pub fn ssr_fragment_js(
  children : FixedArray[@core.Node[@js.Any, String]],
) -> @core.Node[@js.Any, String] {
  ssr_fragment(Array::from_fixed_array(children))
}

///|
pub fn ssr_element_js(
  tag : String,
  attrs : FixedArray[(String, @element.AttrValue)],
  children : FixedArray[@core.Node[@js.Any, String]],
) -> @core.Node[@js.Any, String] {
  ssr_element(
    tag,
    Array::from_fixed_array(attrs),
    Array::from_fixed_array(children),
  )
}

///|
pub fn fragment_js(children : FixedArray[@element.DomNode]) -> @element.DomNode {
  fragment(Array::from_fixed_array(children))
}

///|
pub fn create_element_ns_js(
  ns : String,
  tag : String,
  attrs : FixedArray[(String, @element.AttrValue)],
  children : FixedArray[@element.DomNode],
) -> @element.DomNode {
  create_element_ns(
    ns,
    tag,
    Array::from_fixed_array(attrs),
    Array::from_fixed_array(children),
  )
}

///|
pub fn route_page_full_js(
  path : String,
  component : String,
  title : String,
  meta : FixedArray[(String, String)],
) -> @routes.Routes {
  route_page_full(path, component, title, Array::from_fixed_array(meta))
}

///|
pub fn create_router_js(
  routes : FixedArray[@routes.Routes],
  base~ : String = "",
) -> BrowserRouter {
  create_router(Array::from_fixed_array(routes), base~)
}

///|
pub fn portal_to_body_js(
  children : FixedArray[@element.DomNode],
) -> @element.DomNode {
  portal_to_body(Array::from_fixed_array(children))
}

///|
pub fn portal_to_selector_js(
  selector : String,
  children : FixedArray[@element.DomNode],
) -> @element.DomNode {
  portal_to_selector(selector, Array::from_fixed_array(children))
}

///|
pub fn portal_with_shadow_js(
  children : FixedArray[@element.DomNode],
) -> @element.DomNode {
  portal_with_shadow(Array::from_fixed_array(children))
}

///|
pub fn portal_to_element_with_shadow_js(
  mount : @js_dom.Element,
  children : FixedArray[@element.DomNode],
) -> @element.DomNode {
  portal_to_element_with_shadow(mount, Array::from_fixed_array(children))
}

///|
pub fn jsx_js(
  tag : String,
  attrs : FixedArray[(String, @element.AttrValue)],
  children : FixedArray[@element.DomNode],
) -> @element.DomNode {
  jsx(tag, Array::from_fixed_array(attrs), Array::from_fixed_array(children))
}

///|
pub fn jsxs_js(
  tag : String,
  attrs : FixedArray[(String, @element.AttrValue)],
  children : FixedArray[@element.DomNode],
) -> @element.DomNode {
  jsxs(tag, Array::from_fixed_array(attrs), Array::from_fixed_array(children))
}

///|
pub fn create_element_js(
  tag : String,
  attrs : FixedArray[(String, @element.AttrValue)],
  children : FixedArray[@element.DomNode],
) -> @element.DomNode {
  create_element(
    tag,
    Array::from_fixed_array(attrs),
    Array::from_fixed_array(children),
  )
}
