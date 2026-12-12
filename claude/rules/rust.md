---
paths:
  - "**/*.rs"
---

# Rust

- Never use `unwrap()`, tests included. Use `expect("...")` with a message that states the expectation.
- Preferred crates: `thiserror` or `snafu` for errors, `tracing` for logging, `tokio` for async, `bon` for builders, `serde` for serialisation.
- Reference items in the same crate as `crate::module::item`; avoid `super::`.
- Run tests with `cargo nextest run`. Use `rstest` for fixtures and parameterised cases.
- Use `cargo +nightly fmt` when the crate uses nightly rustfmt options.
- The local cargo registry is at `~/.local/share/cargo/registry`.

## Docstrings

Every function documents its arguments and return value explicitly:

````rust
/// Brief description of the function.
///
/// Optional detailed description of the function.
///
/// # Arguments
///
/// * `arg1` - Description of arg1.
/// * `arg2` - Description of arg2.
///
/// # Returns
///
/// Description of the return value.
///
/// # Errors
///
/// Description of possible errors.
///
/// # Example
///
/// ```rust
/// let result = example_function(arg1, arg2);
/// assert_eq!(result, expected_value);
/// ```
fn example_function(arg1: Type1, arg2: Type2) -> Result<ReturnType> {
    // function body
}
````

Omit `# Errors` when the function cannot fail. Omit `# Example` on private and trivial items.
