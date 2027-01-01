---
adapted-from:
    - "https://elixir.hexdocs.pm/code-anti-patterns.md"
copyright: "Copyright 2021 The Elixir Team"
license: "Apache-2.0"
license-file: "LICENSE"
---

# Code-related anti-patterns

Potential anti-patterns in Elixir code idioms and language features.

## Comments overuse

**Problem.** Overusing comments, or commenting self-explanatory code, can make code *less readable*.

**Example.** A comment repeats the function name (`# Returns the Unix timestamp of 5 minutes from the current time`) and
each step (`# Get the current time`, `# Convert it to a Unix timestamp`, `# Add five minutes in seconds`).

**Refactoring.** Prefer self-explanatory function, module, and variable names. The function name already says what it
does, and the code states the operations. Name magic values: replace `60 * 5` with
`@five_min_in_seconds 60 * 5` and use the attribute in the body.

**Remarks.** Elixir separates **documentation** (`@doc`, `@moduledoc`) from code comments. Use documentation for
documentation.

## Complex `else` clauses in `with`

**Problem.** A `with` flattens errors from all its clauses into one complex `else` block. It becomes unclear which
clause produced an error value, and unrelated failures are likely to overlap.

**Example.** `with {:ok, encoded} <- File.read(path), {:ok, decoded} <- Base.decode64(encoded)` with
`else {:error, _} -> {:error, :badfile}; :error -> {:error, :badencoding}`.

**Refactoring.** Normalize errors in private functions near where they happen, so `with` focuses on success. Wrap
`File.read/1` in a helper mapping any error to `{:error, :badfile}`, and `Base.decode64/1` in a helper mapping `:error`
to `{:error, :badencoding}`; keep the `with` without a complex `else`.

## Complex extractions in clauses

**Problem.** Extracting values in multi-clause function heads is not an anti-pattern by itself. Across several clauses
and several arguments of the same function, it becomes hard to tell which extracted parts are used for patterns and
guards and which are used only in the body. Related to **Unrelated multi-clause function**, with its own readability
impact.

**Example.** Both `drive/1` clauses match `%User{name: name, age: age}`, using `age` in the guard and `name` in the
body. With more clauses, arguments, and extractions, the head becomes hard to read.

**Refactoring.** Extract only pattern and guard variables in the signature; extract body-only fields in the body:

```elixir
def drive(%User{age: age} = user) when age >= 18 do
  %User{name: name} = user
  "#{name} can drive"
end
```

## Dynamic atom creation

**Problem.** Atoms are not garbage collected: they live for the whole VM lifetime. The default limit is 1,048,576
atoms. Creating atoms dynamically is not an anti-pattern by itself, but when the developer does not control how many
atoms are created, memory can grow without bound or the atom limit can be reached. Untrusted input converted with
`String.to_atom/1` is a security risk: an attacker can exhaust the atom table and shut the system down.

**Example.** `%{status: String.to_atom(status), message: message}` from a request payload.

**Refactoring.** Convert explicitly with function clauses:

```elixir
defp convert_status("ok"), do: :ok
defp convert_status("error"), do: :error
defp convert_status("redirect"), do: :redirect
```

An unknown status raises `FunctionClauseError`, and only the listed atoms can be created.

Alternative: `String.to_existing_atom/1` raises `ArgumentError` for a string that is not already an atom. To guarantee
the atoms exist, define them at runtime **in the same module** where `to_existing_atom/1` is called (for example in a
function clause or a list function). Atoms in a module attribute or the module body are not sufficient: the module body
runs only at compilation and is not necessarily loaded at runtime.

## Long parameter list

**Problem.** In Elixir functions explicitly receive all inputs and return outputs, so interfaces grow as complexity
grows. Too many parameters make the interface confusing and calls error-prone.

**Example.** `def loan(user_name, email, password, user_alias, book_title, book_ed)`.

**Refactoring.** Group related arguments into maps, structs, or keyword lists for optional arguments; for example
`loan(%{name: name, email: email, password: password, alias: alias} = user, %{title: title, ed: ed} = book)`.
For private functions, split arguments into two maps or tuples: one for data that may change, one for read-only data.
A function with half a dozen or more unrelated arguments may do too much: split it into several functions.

## Namespace trespassing

**Problem.** A library defines modules outside its own namespace. The VM loads one instance of a module name at a
time, so two libraries defining the same module are incompatible. Prefix every module with the library's name: `:my_lib`
defines `MyLib`, `MyLib.User`, `MyLib.SubModule`, `MyLib.Application`.

**Example.** `:plug_auth` defining `Plug.Auth`. `Plug` may add that module later and conflict.

**Refactoring.** Define `PlugAuth` instead.

**Remarks.** Known exceptions:

- Protocol implementations (`defimpl/2`) are defined under the protocol namespace by design.
- The namespace owner may allow exceptions, e.g. `Mix.Tasks` for custom Mix tasks.
- A maintainer of both libraries may allow it, but owns avoiding and managing future conflicts.

## Non-assertive map access

**Problem.** `map.key` states the key must exist and raises `KeyError` if missing; `map[:key]` states the key is
optional and returns `nil`. Using `map[:key]` for a key that always exists hides the requirement from readers and the
compiler, and lets `nil` propagate until a later, confusing failure.

| Access | Key exists | Key missing | Use for |
| --- | --- | --- | --- |
| `map.key` | returns value | raises `KeyError` | structs and maps with known atom keys |
| `map[:key]` | returns value | returns `nil` | any `Access` structure, optional keys |

**Example.** `plot(point)` returns `{point[:x], point[:y], point[:z]}`. A point without `:x` yields `nil`, and a later
arithmetic operation crashes far from the cause.

**Refactoring.** Use `{point.x, point.y, point[:z]}`: required keys fail fast with `KeyError`, optional `:z` returns
`nil`. This makes expectations clear, fails fast, and lets the compiler warn about non-existent struct fields.

Alternatives:

- Pattern-match explicit clauses, e.g. `plot(%{x: x, y: y, z: z})` and `plot(%{x: x, y: y})`; missing keys raise
  `FunctionClauseError`. Useful to match multiple keys and values at once.
- Use structs with `@enforce_keys`, e.g. `Point2D`. Structs share data across modules at the cost of a compile-time
  dependency: changing fields in `B` recompiles every module using `B`'s struct.

**Summary.** Static access (`map.key`) fails fast, ideal for known atom keys. Dynamic access (`map[:key]`) works with
any `Access` structure and optional fields, returning `nil`. Pattern matching extracts and validates keys at once.
Static access and pattern matching are mostly equivalent; pattern matching also matches multiple keys and the struct
name. `Map` offers fetch, update, removal, and traversal functions.

## Non-assertive pattern matching

**Problem.** Supervised processes localize crashes, so Elixir favors an assertive style: match expected shapes and
crash on unexpected ones. Defensive or imprecise code can return plausible but incorrect values instead.

**Example.** `get_value/2` splits a query string and uses `Enum.at(key_value, 0) == desired_key && Enum.at(key_value, 1)`,
always returning a value even for malformed pairs: for `university=institution=UFMG` it returns `"institution"`.

**Refactoring.** Match the expected shape: `[key, value] = String.split(pair, "=")`. A malformed pair raises
`MatchError`, showing the unexpected input. Handle known cases; either handle unexpected cases explicitly or let the
exception be the desired outcome.

With `case`, list both `{:ok, value}` and `{:error, _}` clauses. Avoid matching only `_` as the catch-all: it hides
intent and future return values.

## Non-assertive truthiness

**Problem.** In Elixir only `nil` and `false` are falsy; everything else is truthy. `&&/2`, `||/2`, and `!/1` accept
any truthy/falsy value. Using them when all operands are booleans is more generic than necessary and less clear.

**Example.** `if is_binary(name) && is_integer(age) do`.

**Refactoring.** Use `and/2`, `or/2`, and `not/1`, which assert at least their first argument is a boolean:
`if is_binary(name) and is_integer(age) do`. This matters at Erlang boundaries: Erlang has no truthiness and returns
`:error` or `:undefined` where Elixir returns `nil`; `and`/`or`/`not` prevent those truthy values from being accepted
as booleans.

## Structs with 32 fields or more

**Problem.** Structs are compile-time maps. Maps up to 32 keys use a flat-map representation (two tuples: keys and
values), where updates share the key tuple. Structs with 32 or more fields switch to the hash-map representation,
which does not share the key space, increasing memory use. Structs instantiated in the same module also share
compile-time key tuples only when they have fewer than 32 fields.

**Refactoring.** Keep structs under 32 fields:

- Move optional fields (initialized to `nil`) into a nested field such as `:metadata` or `:optionals`; pattern matching
  can then distinguish presence from `nil`.
- Nest rarely read or written fields in a nested struct.
- Group fields always read or updated together into a tuple or other composite value.

Balance these with API ergonomics, especially for frequently read and written fields.
