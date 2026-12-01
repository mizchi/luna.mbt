// Shared Mars response helpers
//
// Keep JSON response behavior (status + headers) in one place.

///|
/// Send `Json` as JSON response (wasm/native compatible).
///
/// When `status` is omitted, the status already set on the context wins
/// (defaulting to 200). That is what lets an API handler raise a non-200
/// status — e.g. `props.set_status(400)` or `ApiResponse::apply(props)` —
/// without having to return a response object.
pub fn send_json(
  ctx : @mars.Context,
  data : Json,
  status? : Int32,
) -> Unit {
  send_json_text(ctx, data.stringify(), status)
}

///|
/// Send `{ error: message }` as JSON response.
pub fn send_json_error(
  ctx : @mars.Context,
  message : String,
  status~ : Int32 = 500,
) -> Unit {
  let json : Json = { "error": Json(message) }
  send_json_text(ctx, json.stringify(), Some(status))
}

///|
/// Send 500 JSON error response.
pub fn send_internal_error(
  ctx : @mars.Context,
  message~ : String = "Internal Server Error",
) -> Unit {
  send_json_error(ctx, message, status=500)
}

///|
fn send_json_text(ctx : @mars.Context, body : String, status : Int32?) -> Unit {
  ctx.set_header("Content-Type", "application/json")
  ctx.set_header("X-Content-Type-Options", "nosniff")
  match status {
    Some(code) => ctx.text(body, status=code)
    None => ctx.text(body)
  }
}
