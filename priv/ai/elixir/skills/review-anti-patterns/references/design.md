---
adapted-from:
    - "https://elixir.hexdocs.pm/design-anti-patterns.md"
copyright: "Copyright 2021 The Elixir Team"
license: "Apache-2.0"
license-file: "LICENSE"
---

# Design-related anti-patterns

Potential anti-patterns in modules, functions, and the roles they play in a codebase.

## Alternative return types

**Problem.** Options (usually a keyword list) drastically change a function's return type. Because options are
optional or dynamic, callers cannot know what the function returns.

**Example.** `parse(string, options \\ [])` with `discard_rest: true` returning `integer() | :error`, otherwise
`{integer(), String.t()} | :error`.

**Refactoring.** Provide one function per return type: `parse/1` returns the tuple, `parse_discard_rest/1` returns the
integer, and remove the option.

## Boolean obsession

**Problem.** Booleans encode information with overlapping states; multiple booleans used together are hard to
understand. This is a special case of **Primitive obsession**.

**Example.** Options `admin: true` and `editor: true` where `:admin` overrides `:editor`.

**Refactoring.** Use a single option or field with atoms: `role: :admin | :editor | :default`, matched in a `case`.
Atoms may also be clearer than a single boolean: prefer `status: :approved` over `approved: true`, which makes adding
states such as `:pending` easy. Booleans are represented as atoms internally, so there is no performance penalty.

## Exceptions for control-flow

**Problem.** Using `try`/`rescue` for expected errors. Exception handling itself is not an anti-pattern; prefer `case`
and pattern matching to change flow. Library authors must give callers APIs that handle errors without exceptions,
because callers cannot otherwise decide whether an error is exceptional.

**Example.** `try do IO.puts(File.read!(file)) rescue e -> IO.puts(:stderr, Exception.message(e)) end`.

**Refactoring.** Use the tuple-returning API with `case`:

```elixir
case File.read(file) do
  {:ok, binary} -> IO.puts(binary)
  {:error, reason} -> IO.puts(:stderr, "could not read file #{file}: #{reason}")
end
```

Library authors provide a non-raising function returning `{:ok, result} | {:error, exception}` and implement the bang
variant on top by raising on error (`File.read!/1`). The community convention is `{:ok, result}` or
`{:error, Exception.t}`; an error struct implementing `Exception` lets callers `raise/1` it.

**Remarks.** Raising directly is acceptable for:

- invalid arguments: structural errors, e.g. `File.read(123)`;
- tests and scripts, where failing fast with clear messages is desired (`File.read!/1`);
- frameworks such as Phoenix that convert exceptions into semantic HTTP responses via a protocol.

## Primitive obsession

**Problem.** Basic types (integers, floats, strings) carry structured domain information instead of composite types.

**Example.** An `Address` represented as a string, with functions repeatedly extracting the postal code or filling in
the country from it. Using floats to model money and currency.

**Refactoring.** Model the domain with a struct or map and a parsing function, e.g. `%Address{street, city, state,
postal_code, country}` and `parse/1` converting the string; functions can then work on `%Address{}` fields. For money,
prefer a richer representation such as `ex_money`.

## Unrelated multi-clause function

**Problem.** Multi-clause functions group unrelated functionality. Each clause behaves completely differently and the
specification is too broad. `@doc` filled with conditionals per argument combination is a sign the clauses are
unrelated.

**Example.** `update(%Product{...})` and `update(%Animal{...})` with completely different update rules.

**Refactoring.** Split into `update_product/1` and `update_animal/1`, each named and documented. This changes callers,
so be careful. Clauses that group related behavior remain fine, e.g. clauses of `update_product/1` for different
product conditions. Elixir's `+/2` handles integers and floats together but not strings, which use `<>/2`.
A function such as `struct/2` that behaves the same for any struct is not the anti-pattern: the behavior is consistent
for every input.

## Using application configuration for libraries

**Problem.** The application environment is global: one value per key per application. A library configured through it
forces every dependent application to use the same behavior and cannot be configured differently per caller.

**Example.** `DashSplitter.split/1` reads `Application.fetch_env!(:app_config, :parts)`, so every application using the
library gets the same number of parts.

**Refactoring.** Pass options to the function, e.g. `split(string, opts \\ [])` reading `Keyword.get(opts, :parts, 2)`.
This permits different behavior per call.

**Remarks.** Some library configuration is legitimate:

- **Swapping implementations:** configuration may select a dependency (e.g. a CSV parser) if every implementation
  behaves the same; define a behaviour to enforce the semantics.
- **Supervision trees:** instead of starting a supervised tree itself and reading global config, provide a child spec
  so users start it under their own supervisor with their own options (as Nx and DNSCluster do). Libraries may read
  configuration through an `:otp_app` option (as Ecto does), at the cost of indirection.
- **Compile-time configuration:** offer code generation instead of requiring global compile-time config, as Ecto lets
  users define their own repos (`use Ecto.Repo, adapter: ...`). Code generation has its own anti-patterns, so weigh it
  carefully; when generating code from data files, reasonable defaults configurable via the application environment may
  be best.
- **Mix tasks:** read per-project configuration from `Mix.Project.config/0` (e.g. in `mix.exs`) and accept command-line
  options with `OptionParser`, instead of application environment.
