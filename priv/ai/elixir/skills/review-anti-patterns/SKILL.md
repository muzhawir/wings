---
name: review-anti-patterns
description: Review Elixir code for anti-patterns and fix the ones the current task introduced. Use after a task that changed or created Elixir files, or when the user asks to audit, review, or refactor code for anti-patterns, code smells, or a named Elixir anti-pattern.
license: Apache-2.0
metadata:
    version: "0.0.1"
    author: "https://github.com/muzhawir"
    reference: "https://elixir.hexdocs.pm/what-anti-patterns.md, https://elixir.hexdocs.pm/code-anti-patterns.md, https://elixir.hexdocs.pm/design-anti-patterns.md, https://elixir.hexdocs.pm/process-anti-patterns.md, https://elixir.hexdocs.pm/macro-anti-patterns.md"
    updated-at: "2026-12-31"
---

# Review anti-patterns

This skill condenses Elixir's anti-pattern guides into a review procedure. A match is a signal of risk, not an
order to rewrite: when a matching pattern is the best approach for the problem, keep it and say why. No codebase is
free of anti-patterns, and one should not aim to remove all of them.

The references keep the intent of the five upstream guides: `references/code.md`, `references/design.md`,
`references/process.md`, and `references/macro.md`, adapted from the Elixir documentation (Copyright 2021 The Elixir
Team, Apache-2.0; see `references/LICENSE`).

## Scope

- **Task changes (default):** files changed in the git working tree (staged and unstaged) and untracked files, limited
  to `.ex` and `.exs`. Use `git status --porcelain` and `git diff`; judge only hunks the task added or changed. Skip
  non-Elixir files, ignored files, and generated code. Nothing to review: stop and say so.
- **User-named target:** review every file or directory the user names.
- **Context:** read the whole file before a finding; read callers, `mix.exs`, supervision tree, or configuration when
  a design, process, or meta-programming pattern depends on them.
- **Bounds:** when there are too many files or hunks to review fully, say which ones you skipped.

## Workflow

1. **Collect the scope** as above.
2. **Find candidates** with the index below. Each category heading names the reference to read: load that file before
   deciding or fixing a finding. For a full audit, read all four references first.
3. **Fix findings introduced by the task** by default, applying the refactoring in the reference and respecting its
   exceptions and additional remarks. Do not rewrite pre-existing anti-patterns the task did not touch; list them
   separately. When the user asks only to audit, check, or find (`audit`, `check`, `cari`), report without editing.
4. **Verify** with the checks the project requires for the changed code. A behavior change needs its test.
5. **Report** each finding fixed (pattern, `file:line`, change), each finding left (reason), matches kept on purpose,
   and files skipped. No findings: say the reviewed scope is clean.

## Index

Read the reference named in the heading before deciding or fixing a finding.

### Code-related — `references/code.md`

Language idioms and features: comments, `with`/`else`, clause extractions, atoms, parameter lists, namespaces,
map access, pattern matching, truthiness, large structs.

- **Comments overuse:** comments restate self-explanatory code; use clear names and `@doc`/`@moduledoc`.
- **Complex `else` clauses in `with`:** one `else` handles errors from several clauses; normalize errors in private
  helpers so `with` handles success.
- **Complex extractions in clauses:** clauses extract body values alongside guard values; match guard values in the
  head and extract the rest in the body.
- **Dynamic atom creation:** `String.to_atom/1` on input creates unbounded atoms; map strings explicitly or use
  `String.to_existing_atom/1` with atoms defined at runtime in the same module.
- **Long parameter list:** many arguments; group related values into maps, structs, or keyword options, or split the
  function.
- **Namespace trespassing:** a library defines modules outside its own prefix; keep all modules under its namespace.
- **Non-assertive map access:** `map[:key]` for required keys, `map.key` for optional ones; or pattern match or use a
  struct.
- **Non-assertive pattern matching:** defensive code returns wrong values instead of failing; assert expected shapes
  with patterns, and list `{:ok, _}` and `{:error, _}` instead of `_`.
- **Non-assertive truthiness:** `&&`, `||`, and `!` on booleans; use `and`, `or`, and `not`, especially at Erlang
  boundaries.
- **Structs with 32 fields or more:** a large struct uses the hash-map representation and loses key sharing; nest
  fields or split the struct.

### Design-related — `references/design.md`

Module and function design: return types, options and booleans, exceptions, primitive types, multi-clause functions,
library configuration.

- **Alternative return types:** an option changes the return type; add a function per return type.
- **Boolean obsession:** booleans encode overlapping states; use one atom or composite value.
- **Exceptions for control-flow:** `try`/`rescue` handles expected errors; use tuple-returning APIs and `case`, keep
  exceptions for exceptional cases.
- **Primitive obsession:** strings or numbers carry structured domain data; model it with a struct or composite type.
- **Unrelated multi-clause function:** clauses handle unrelated inputs; split them into functions that name each
  behavior.
- **Using application configuration for libraries:** global config fixes library behavior for every caller; accept
  options, a child spec, or generated modules instead.

### Process-related — `references/process.md`

Processes and process abstractions: `GenServer`, `Agent`, supervision, message passing, process data.

- **Code organization by process:** a `GenServer` or `Agent` exists only to organize pure code; use a module and
  functions; a process needs a runtime reason.
- **Scattered process interfaces:** direct process calls spread across modules; funnel them through one owning module
  that defines the data format.
- **Sending unnecessary data:** messages and closures copy data; send only the fields needed or let the receiver fetch
  them.
- **Unsupervised processes:** long-lived processes live outside a supervision tree; start them under a supervisor
  with a child spec.

### Meta-programming — `references/macro.md`

Macros and compile-time work: `quote`/`unquote`, `use`/`import`, code generation, compile-time dependencies.

- **Compile-time dependencies:** macro arguments used in module bodies become compile-time dependencies; expand them
  into runtime context when safe.
- **Large code generation:** a macro expands much code on each call; move the work into a function called by a small
  quote.
- **Unnecessary macros:** a macro where a function would do; use a function.
- **`use` instead of `import`:** `use` injects arbitrary code and dependencies; prefer `import` or `alias`, and
  document `__using__/1` effects when it is needed.
- **Untracked compile-time dependencies:** module names built dynamically hide compile-time dependencies from the
  compiler; use literal aliases or compile-time `unquote/1`.
