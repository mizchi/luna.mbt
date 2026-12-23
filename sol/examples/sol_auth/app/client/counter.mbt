// Counter Client Component
// Client components receive Props and return DomNode.

///|
/// Props passed from server
#derive(ToJson, FromJson)
pub(all) struct CounterProps {
  initial_count : Int
}

///|
pub extend CounterProps with @json.FromJson::{from_json}

///|
pub extend CounterProps with ToJson::{to_json}

///|
/// Counter component
#export_name("counter")
pub fn counter(props : CounterProps) -> DomNode {
  let count = @signal.signal(props.initial_count)
  div(class="counter", [
    span(class="count-display", [text_of(count)]),
    div(class="buttons", [
      button(class="dec", on=events().click(_ => count.update(n => n - 1)), [
        text("-"),
      ]),
      button(class="inc", on=events().click(_ => count.update(n => n + 1)), [
        text("+"),
      ]),
    ]),
  ])
}
