// Whitebox tests for Reconcile - internal logic coverage
// These tests run in Node.js (no DOM), so they test pure logic only.
// DOM-dependent tests are in js/luna/tests/dom.test.ts
//

///|
/// Test ref_equal with same reference
test "ref_equal returns true for same reference" {
  let obj = Ref(42)
  assert_true(ref_equal(obj, obj))
}

///|
/// Test ref_equal with different references (same value)
test "ref_equal returns false for different references with same value" {
  let obj1 = Ref(42)
  let obj2 = Ref(42)
  // Different objects, even with same value, are not ref-equal
  assert_false(ref_equal(obj1, obj2))
}

///|
/// Test ref_equal with primitives
test "ref_equal with integers" {
  let a = 42
  let b = 42
  // Primitives with same value are ref-equal in JavaScript
  assert_true(ref_equal(a, b))
}

///|
/// Test ref_equal with strings
test "ref_equal with same string" {
  let s1 = "hello"
  let s2 = "hello"
  // String interning makes same strings ref-equal
  assert_true(ref_equal(s1, s2))
}

///|
/// Test ref_equal with different strings
test "ref_equal with different strings" {
  let s1 = "hello"
  let s2 = "world"
  assert_false(ref_equal(s1, s2))
}

///|
/// Test ref_equal with arrays (different references)
test "ref_equal with different array references" {
  let arr1 = [1, 2, 3]
  let arr2 = [1, 2, 3]
  // Different arrays are not ref-equal even with same content
  assert_false(ref_equal(arr1, arr2))
}

///|
/// Test ref_equal with same array reference
test "ref_equal with same array reference" {
  let arr = [1, 2, 3]
  assert_true(ref_equal(arr, arr))
}

///|
/// Test ref_equal with nested Ref objects
test "ref_equal with nested Ref objects" {
  let inner : Ref[Int] = Ref(1)
  let outer1 : Ref[Ref[Int]] = Ref(inner)
  let outer2 : Ref[Ref[Int]] = Ref(inner)
  // Different outers but same inner reference
  assert_false(ref_equal(outer1, outer2))
  assert_true(ref_equal(outer1.val, outer2.val))
}

///|
/// Test ref_equal with null-like values
test "ref_equal with None values" {
  let opt1 : Int? = None
  let opt2 : Int? = None
  // Both None should be ref-equal
  assert_true(ref_equal(opt1, opt2))
}

///|
/// Test ref_equal with Some values containing same reference
test "ref_equal with Some values" {
  let inner : Ref[Int] = Ref(42)
  let opt1 : Ref[Int]? = Some(inner)
  let opt2 : Ref[Int]? = Some(inner)
  // Same inner reference wrapped in Some
  // Note: This depends on MoonBit/JS semantics
  assert_true(ref_equal(opt1, opt2))
}

///|
/// Test ref_equal identity for function references
test "ref_equal with function references" {
  let f = fn(x : Int) { x + 1 }
  assert_true(ref_equal(f, f))
}

///|
/// Test ref_equal different functions
test "ref_equal with different functions" {
  let f1 = fn(x : Int) { x + 1 }
  let f2 = fn(x : Int) { x + 1 }
  // Different function objects, even with same body
  assert_false(ref_equal(f1, f2))
}

///|
/// Test ref_equal with empty arrays
test "ref_equal with empty arrays" {
  let arr1 : Array[Int] = []
  let arr2 : Array[Int] = []
  // Different empty arrays are not ref-equal
  assert_false(ref_equal(arr1, arr2))
}

///|
/// Test ref_equal with mutated array (same reference)
test "ref_equal after array mutation" {
  let arr = [1, 2, 3]
  let same = arr
  arr.push(4)
  // Still the same reference after mutation
  assert_true(ref_equal(arr, same))
}

///|
/// Just enough of a parent node for `reconcile_items` to run without a DOM
extern "js" fn fake_parent() -> @js_dom.Node =
  #|() => {
  #|  const kids = [];
  #|  const detach = (n) => {
  #|    const i = kids.indexOf(n);
  #|    if (i >= 0) kids.splice(i, 1);
  #|    n.parentNode = null;
  #|  };
  #|  return {
  #|    childNodes: kids,
  #|    insertBefore(n, ref) {
  #|      detach(n);
  #|      kids.splice(ref ? kids.indexOf(ref) : kids.length, 0, n);
  #|      n.parentNode = this;
  #|      return n;
  #|    },
  #|    removeChild(n) { detach(n); return n; },
  #|  };
  #|}

///|
extern "js" fn fake_node(name : String) -> @js_dom.Node =
  #|(name) => ({
  #|  nodeType: 1,
  #|  name,
  #|  parentNode: null,
  #|  get nextSibling() {
  #|    const kids = this.parentNode?.childNodes ?? [];
  #|    return kids[kids.indexOf(this) + 1] ?? null;
  #|  },
  #|})

///|
extern "js" fn fake_child_names(parent : @js_dom.Node) -> String =
  #|(parent) => parent.childNodes.map((n) => n.name).join(",")

///|
test "reconcile does not reuse one row twice when render_item edits the list" {
  let parent = fake_parent()
  let end = fake_node("end")
  parent.insertBefore(end, None) |> ignore
  let a = Ref("a")
  let rows = reconcile_items(
    parent,
    [],
    [a],
    (item, _) => fake_node(item.val),
    end,
  )
  let items = [Ref("b"), a, Ref("c")]
  let rows = reconcile_items(
    parent,
    rows,
    items,
    (item, _) => {
      // Rows render last to first: `a` is put in front after the duplicate
      // check has passed
      if item.val == "c" {
        items[0] = a
      }
      fake_node(item.val)
    },
    end,
  )
  assert_eq(fake_child_names(parent), "a,a,c,end")
  assert_false(ref_equal(rows[0], rows[1]))
}

///|
test "reconcile reuses each old row of a duplicated item once" {
  let parent = fake_parent()
  let end = fake_node("end")
  parent.insertBefore(end, None) |> ignore
  let a = Ref("a")
  let log : Array[String] = []
  let items : Array[Ref[String]] = []
  let render = fn(item : Ref[String], _ : Int) {
    if item.val == "c" {
      items[0] = a
    }
    let name = "\{item.val}\{log.length()}"
    log.push("+\{name}")
    (fake_node(name), fn() { log.push("-\{name}") })
  }
  let rows = reconcile_items_with_dispose(parent, [], [a, a], render, end)
  assert_eq(fake_child_names(parent), "a0,a1,end")
  items.push(Ref("b"))
  items.push(a)
  items.push(Ref("c"))
  reconcile_items_with_dispose(parent, rows, items, render, end) |> ignore
  assert_eq(fake_child_names(parent), "a1,a0,c2,end")
  assert_eq(log.join(","), "+a0,+a1,+c2")
}
