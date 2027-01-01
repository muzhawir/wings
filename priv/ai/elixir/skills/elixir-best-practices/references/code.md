# Writing Elixir

## Shape

- **Simplest correct design.** Write the least code the requirement needs. No macro where a function works, no process where a module works, no option nobody asked for, and no behaviour with one implementation, where a test double for an outside service counts as the second. Guards that keep data correct, secure, bounded, or visible are never speculative.
- **Make wrong states impossible.** The best check is the one nobody has to remember: a value that cannot be built, a row the database refuses, a function that exists only for the valid state. Prefer it to a check at each use.
- **Pure core, stateful edges.** Transform data in pure functions; keep processes, I/O, the clock, and randomness at the edges and pass their values in. Give each module one responsibility and a small public API. Other contexts go through that API, never through its schemas, tables, or messages.
- **Explicit over implicit.** Pass the actor and options as arguments instead of reading `Application.get_env/3` or the process dictionary deep in the logic. Refer to code by module or captured function, not by a name built at run time. A library takes options as arguments instead of reading global configuration.

## Failure: let it crash, on purpose

- **Separate expected failures from bugs.** Return `{:ok, value}` or `{:error, reason}` when the caller can act on the outcome (e.g. invalid input, a missing record, a declined payment, a service that is down). Raise when the program is wrong or its state is impossible: the process dies with its corrupt state, and its supervisor starts a clean one. A bang function is for callers to whom failure is a bug.
- **Outside input never crashes a shared process.** A crash there loses everyone's state and exits every caller that waits on it. Validate before the message is sent, and run risky work in a process of its own.
- **Assert what must be true.** Match on the shape you expect (`{:ok, user} = ...`, `[row] = ...`), and use `map.key`, `Map.fetch!/2`, or `Keyword.fetch!/2` for what must be present. `map[:key]`, `Map.get/2`, and `nil[:key]` return `nil` without complaint and move the failure away from its cause.
- **When it cannot be right, it refuses.** If the system cannot tell the correct result, it stops that operation, keeps the last confirmed state, and says so. An unknown value, a missing association or setting, or a lookup with more than one match never becomes a valid-looking default (e.g. `|| 0`, `Map.get(map, :key, "")`, a fallback label); `||` also replaces `false`. Name every member of a closed set, and add no `_ ->` clause that gives an unknown member a meaning. Old data shown while its source is down carries its age.
- **Never swallow an error.** No `rescue` or `catch` broader than the failure you can handle there, no log-and-continue, no ignored `{:error, reason}`, no `with` whose `else` flattens different failures into one, no `nil`, `false`, or `[]` standing in for a failure. A `call` that times out or whose server dies is an exit, which `rescue` does not catch: let it end the caller, or catch exactly that exit where the caller can act on it.
- **Never drop work silently.** A batch reports each item it skipped or failed, with the reason, and what went in equals what came out plus what was rejected.
- **Every failure is visible.** Log or report it once, where it is handled, with what explains it (operation, internal record keys, reason) and without personal data. Failed background work ends in a visible failed state. Users see a clear message without internals.

## Types: let the compiler prove what it can

Elixir has gradual set-theoretic types. The compiler infers types from patterns, guards, and function bodies, without annotations (every construct since Elixir 1.20, fewer in older versions), and warns about code that is certain to fail.

- **A type warning is a defect found for free.** Fix its cause, never hide it behind a wildcard clause or an indirect call. `mix compile --warnings-as-errors` and `mix test --warnings-as-errors` stay clean.
- **Write code the compiler can see through.** Whatever narrows a type makes its proof stronger:
    - match the struct in the function head (`%Order{} = order`): a misspelled field is then a warning, where `order[:totl]` on a bare map is a silent `nil`;
    - give each member of a closed set its own clause: a call with `:piad` is then a warning, which one `_` clause would hide;
    - state what you accept in heads and guards (e.g. `is_integer/1`, `count in 1..24`);
    - turn outside data, whose shape the compiler cannot know, into a struct or a known shape once, at the boundary, and pass only that inward;
    - call modules by name: a call through a variable or `apply/3` is not checked.
- **Know where its proof ends.** The compiler does not check a `@spec`, does not tell you that a `case` misses a member, and lets a `dynamic()` value pass when any of its possible types fits. Tests cover that, and Dialyzer where the project has it.
- **State the contract.** Each public function you add or change has a `@spec`, each struct a `t` type, and each callback `@impl true`. Make a spec as narrow as the truth: `:draft | :paid` over `atom()`, `non_neg_integer()` over `integer()`. Compiler warnings and the project's static analysis stay clean.

## Code that reads like prose

Elixir can read like plain English, and here it must. Aim for code whose reader understands the business, not only the syntax, and who would be glad to have written it. Elegance is clarity: code that has to be decoded is not elegant, however short.

- **Write the call first.** Before a function exists, write the line that will call it, as you wish it read aloud: `Orders.cancel(order, by: customer)`, `Invoice.overdue?(invoice, today)`. Then build what makes that line true. A call that reads badly is a design problem, not a wording problem.
- **Name by the domain.** A module is a noun the business uses (`Billing.Invoice`); a function is the verb that completes its sentence and never repeats the module (`Invoice.total/1`, not `Invoice.invoice_total/1`). Use one word per concept everywhere, and the user's word for it. `Utils`, `Helper`, `Manager`, `process_data`, `do_stuff`, and `result` tell nothing: name what it decides or produces. Write words out. If no good name comes, the thing does more than one job: split it.
- **Keep the promises Elixir's names make.** `valid?` returns a boolean; `is_` marks only what works in a guard; `!` raises; `fetch` returns `{:ok, value}` or `:error`, `fetch!` raises, `get` returns a default; `size` is constant time and `length` walks; `compare/2` returns `:lt`, `:eq`, or `:gt`. A name that sounds like a question changes nothing.
- **Arguments speak too.** The subject comes first, so that calls can be piped. No bare boolean or unexplained literal: `export(report, include_drafts: true)`, not `export(report, true)`.
- **Tell the story from the top.** The public function reads as the summary, and each private function below it adds one level of detail. Use pattern matching and small functions over nested `case` and `if`, `|>` for a transformation of one value, and `with` for a chain that can fail. Do not build a pipeline around side effects that hides which step failed.
- **Docs are a contract, written for the caller.** Every public module and function has them. A `@moduledoc` opens with one sentence that says what the module is for, then when to use it and the idea behind it. A `@doc` opens with one line led by a verb ("Splits an amount into ..."), then states what it returns, how it fails, its units, and its limits, and ends with `## Examples` that run as doctests. Options are listed under `## Options`; modules carry their full name in backticks. What is internal gets `@moduledoc false`.
- **Macros come last and stay thin.** Write one only when a function cannot do it: when it needs the caller's syntax or work at compile time. It checks its arguments, hands the work to a function, and reads like a declaration at the place it is used. Its docs say what it adds to the caller's module.
- **Code says what, comments say why.** Comment only what code cannot say: a business constraint, a workaround, why a process or restart strategy exists. Leave no dead code, `IO.inspect/2`, `dbg/2`, unused alias, or stale comment.
- **Error messages are writing too.** Say what happened, with which value, and what to do next.
- **Consistency beats taste.** Follow the surrounding style. When two conventions conflict, follow the one that meets these rules, then the better tested one, and say why. Check that a pattern is correct before you copy it, and propose a harmful one's replacement openly.
- **Read it once more, aloud.** After green, read the change as a stranger would, and rewrite each line that made you stop.

```elixir
defmodule Billing.Installments do
  @moduledoc """
  Splits an amount into installments that always add up to that amount.
  """

  @max_count 24

  @doc """
  Splits `total_cents` into `count` installments, largest first.

  Cents that do not divide evenly go to the earliest installments, one each.
  Raises `FunctionClauseError` when `count` is not between 1 and 24.

  ## Examples

      iex> Billing.Installments.split(100, 3)
      [34, 33, 33]

      iex> Billing.Installments.split(2, 3)
      [1, 1, 0]

      iex> Billing.Installments.split(100, 0)
      ** (FunctionClauseError) no function clause matching in Billing.Installments.split/2

  """
  @spec split(non_neg_integer(), 1..24) :: [non_neg_integer(), ...]
  def split(total_cents, count)
      when is_integer(total_cents) and total_cents >= 0 and count in 1..@max_count do
    share = div(total_cents, count)
    leftover = rem(total_cents, count)

    List.duplicate(share + 1, leftover) ++ List.duplicate(share, count - leftover)
  end
end
```

## What stays silent

These succeed or carry on without a word, so check them yourself:

- `for {:ok, x} <- results` skips every other result, `Enum.zip/2` stops at the shorter list, and `Map.new/1` keeps the last of two equal keys;
- `with` without `else` hands the value that did not match to the caller as it is;
- in a pattern, a variable without `^` matches anything, and `%{}` matches every map;
- `Enum.all?/2` is `true` for an empty list, so a permission check built on it lets everyone in;
- a task started with `Task.Supervisor.start_child/2` is not restarted after a crash unless you ask for it;
- Logger drops messages under load.

## Generated files

- **Fix the source, not the output.** Never hand-edit what a tool will write again (e.g. compiled assets, `deps/`, `_build/`, `mix.lock`): change the source and regenerate it with the documented command. Code that a generator wrote once (e.g. `mix new`) is ordinary code: review it like your own. Never edit a migration that has run anywhere but your own machine: add a new one. When a tool misbehaves, report it; never skip what it checks.
