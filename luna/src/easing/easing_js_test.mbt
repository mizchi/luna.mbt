///|
#cfg(target="js")
test "to_css_js matches to_css with and without samples" {
  assert_eq(
    @easing.to_css_js(@easing.linear, None),
    @easing.to_css(@easing.linear),
  )
  assert_eq(@easing.to_css_js(@easing.linear, Some(2)), "linear(0, 0.5, 1)")
}
