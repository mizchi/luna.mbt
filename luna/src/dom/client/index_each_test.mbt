///|
test "index_each stops removed row effects before the parent is disposed" {
  @global_jsdom.register()
  defer cleanup()
  let container = create_container()
  let rows = @resource.signal([1])
  let label = @resource.signal("a")
  let runs = Ref(0)
  let (_, dispose) = @resource.create_root_with_dispose(fn() {
    let list = @element.index_each(fn() { rows.get() }, fn(_, _) {
      @element.text_dyn(fn() {
        runs.val += 1
        label.get()
      })
    })
    @element.render_to(container, list)
  })
  defer dispose()
  label.set("b")
  assert_true(get_inner_html(container).contains("b"))
  rows.set([])
  assert_false(get_inner_html(container).contains("b"))
  let before = runs.val
  label.set("c")
  assert_eq(runs.val, before)
}

///|
test "disposing the parent stops index_each rows added after mount" {
  @global_jsdom.register()
  defer cleanup()
  let container = create_container()
  let rows : @resource.Signal[Array[Int32]] = @resource.signal([])
  let label = @resource.signal("a")
  let (_, dispose) = @resource.create_root_with_dispose(fn() {
    let list = @element.index_each(fn() { rows.get() }, fn(_, _) {
      @element.text_dyn(fn() { label.get() })
    })
    @element.render_to(container, list)
  })
  rows.set([1])
  label.set("b")
  assert_true(get_inner_html(container).contains("b"))
  dispose()
  let before = get_inner_html(container)
  label.set("c")
  assert_eq(get_inner_html(container), before)
}
