# Testing

## Red, green, refactor

No behavior without a test that failed first. Only a change that nothing reads or branches on (e.g. copy, styling) ships without one. The test is the first reader and the first caller of the code, so writing it first is how you design the code, not only how you check it.

- **Red.** Write one test for one claim from the plan, predict how it will fail, run it, and see it fail at its assertion for that reason. An undefined function shows only that the code is missing: add a head that returns something plainly wrong, then watch the assertion fail. A test that passes at once proves nothing new: find out whether the behavior already exists or the test cannot fail.
- **Green.** Write the simplest code that honestly passes, with no branch made for the test's values. The tests around it still pass.
- **Refactor.** With everything green, improve names, shape, and docs without changing behavior, and run the tests after each step. This step is never skipped: it is where working code becomes good code. It covers the code the task owns, nothing beyond.
- **Repeat in thin slices:** the ordinary case, the edges, the refusals, the failures, the races.
- **A bug starts at red.** Write the test that fails because of the bug, fix it, and keep the test.
- **Untested code is pinned first.** Before you change behavior that no test covers, write tests that record what it does today, then change it. Such a test shows what is, not what is right.
- **Explore in a scratch file, then start at red.** When you do not know yet how something works, try it, throw the trial away, and write the test.

## Every test is a proof

Elixir has no formal verification built in, so the tests carry that burden, and you must write them with the mind of someone who proves. A test is not a demonstration that the code runs. It states a claim, tries to refute it, and says for which inputs the claim now holds.

- **State the claim before the test.** Put it in this form: for every input that meets the precondition, this postcondition holds, and this invariant is never broken. If you cannot say it, you do not know yet what the code should do. The test's name is the claim ("a refund never exceeds what was paid"), not the function.
- **Leave no room for a wrong answer.** Ask which wrong implementation would still pass, and add the claim that refuses it. Check the outcome the rule defines (e.g. the stored row, the refusal, the message received) through the public API. Asserting `{:ok, _}`, "no error", or that a mock was called is a stand-in.
- **Use the strongest proof the claim allows,** in this order:
    - **impossible by construction**: no value or row can hold the wrong state, and a test that tries to write it past the usual validation is refused;
    - **refused by the compiler**: the types show that the call must fail;
    - **exhaustive**: the domain is finite (e.g. role and action, state and event, every pair of flags), so generate every combination with `for` or `:parameterize` and compare it with a table written from the requirement. That is a complete proof for that domain;
    - **inductive**: for a recursion, a reducer, or a state machine, show that the start meets the invariant and that each step from any valid state keeps it. Then every sequence of steps keeps it;
    - **a general law over many inputs**: a round trip returns the original, a second run changes nothing, parts add up to the whole, order does not matter, a slow and obvious version agrees. Generate the inputs with the project's property-testing library, or with `for` over ranges that include the edges;
    - **an example**: one point. Right for a named business case and for each edge, never enough for a general claim.
- **Prove the proof.** You saw the test fail at red. Before you call the work done, break each guard, limit, and clause in the smallest way (e.g. `>=` to `>`, a limit one higher, a clause removed), see a test fail for that reason, and restore it. What survives is unproven, or not needed. `mix test --cover` finds lines that no test ran; it never shows that a line is right.
- **Prove both halves.** Safety: nothing bad ever happens (e.g. no double charge, no invalid state). Liveness: something good always does (e.g. every accepted request ends in an answer or a visible failure within a stated time). A process needs both.
- **Say how far the proof reaches.** A test shows what held for the inputs it ran. Give the argument that carries it further, or report what stays unproven (e.g. other inputs, other orders of events, a second node).

Take `Billing.Installments` from `code.md`. These claims leave one right answer, and the second test closes the domain from outside:

```elixir
defmodule Billing.InstallmentsTest do
  use ExUnit.Case, async: true

  alias Billing.Installments

  doctest Installments

  test "installments keep every cent, differ by at most one, and start with the largest" do
    for total_cents <- 0..200, count <- 1..24 do
      installments = Installments.split(total_cents, count)

      assert length(installments) == count
      assert Enum.sum(installments) == total_cents
      assert Enum.max(installments) - Enum.min(installments) <= 1
      assert installments == Enum.sort(installments, :desc)
    end
  end

  test "a negative total and a count outside 1 to 24 are refused" do
    for {total_cents, count} <- [{-1, 1}, {100, 0}, {100, 25}] do
      assert_raise FunctionClauseError, fn -> Installments.split(total_cents, count) end
    end
  end
end
```

Every `count` is covered. `total_cents` is covered to 200, and the law `total_cents == share * count + leftover`, with `leftover` below `count`, carries it to every larger total. Breaking the code showed why `{-1, 1}` is there: with `{-1, 3}` the test passed even without the guard, because `List.duplicate/2` raised the same error further down. A refusal counts only when it comes from the rule.

## Doctests

- **Every public pure function carries examples that run.** Show the ordinary case, an edge, and a refusal, so that the reader learns the contract and the suite proves that the docs are true. A doctest is often the best first red: it makes you write the call and its docs before the code.
- **Make sure they run.** Each module with examples has its `doctest` line in a test file, and a guide with examples is run by `doctest_file/2`. Check that the count of doctests in the output went up.
- **Make them assert.** An `iex>` line without an expected result checks nothing. Show a failure as `** (ArgumentError) message`. An empty line starts a new test, which no longer knows the earlier variables.
- **Know where they stop.** A doctest is an example, so the general law stands in a test beside it. What has side effects or varies between runs (e.g. processes, time, randomness, the database) belongs in ExUnit, not in a doctest.

## Tests that can be trusted

- **Every behavior ships with its test.** Each rule, guard, limit, and failure path you add or change has a test that fails without it, at the layer that holds it and through each writer that bypasses that layer. A manual check in IEx never replaces it.
- **Beware of tests that pass on nothing** (e.g. an empty list, an assertion in a loop that never runs, a pattern without `^`, a `refute_receive` for a message that is never sent in that shape).
- **Derive expectations independently.** Work each expected value out from the requirement, never from the code's output or with its own formula. Fake only what lies outside the unit (e.g. the clock, another service), and check the fake against the real thing's documented behavior, failures included. Never fake the part where defects hide: the constraints, the query, the authorization, the database itself.
- **Test the edges and the denials.** Test every filter, permission, and transition from both sides: the allowed case succeeds, the denied one is refused and changes nothing. Prove a round trip (e.g. export then import, encode then decode) by running one side's real output through the other.
- **Test failure and concurrency for real.** Kill the process and assert that it returns to a good state. Make a dependency time out, run a job twice, and send messages late and out of order. Run racing writers in separate processes, each with its own database connection: writers that share one connection take turns, so a lost update passes the test.
- **Deterministic tests.** They pass in any order, in parallel, and without outside services. Set every value the outcome depends on, and leave nothing behind. Start processes with `start_supervised!/1`. Wait with `assert_receive`, a monitor, or a `call` to the process, never with `Process.sleep/1`. Use `async: true` only when nothing global changes (e.g. application configuration, a named process or table).

## Hunting defects

You are the last reviewer: assume that nobody after you catches what you miss.

- **Attack your own work.** Ask how it breaks for a malicious user, a careless user, bad data, two processes at once, a retry, a crash halfway, a restart, a second node, production volume, and the passing of time. Check each failure you cannot rule out with a test, a query, or a run. Then read the whole diff as if a stranger wrote it.
- **Sweep the edges.** For every input, state, and boundary the change touches, consider:
    - absence: `nil`, a missing key, `""`, `[]`, `%{}`, an association not loaded, no rows;
    - quantity and limits: zero, one, many, the maximum, more than one page, exactly at a limit, one past it, duplicates;
    - numbers: negative, zero, decimals, rounding, larger than the column, a number stored as text, a comma as the decimal sign, trailing text that `Integer.parse/1` accepts;
    - time: month end, leap day, an hour that daylight saving skips or repeats, timezones, future dates, overlapping or reversed ranges, an age or period computed on its boundary day, day and month swapped, a clock that jumps;
    - text: case, surrounding whitespace, Unicode graphemes against bytes (`String.length/1` and `byte_size/1`), invalid UTF-8, very long text, leading zeros, text a spreadsheet changes or runs;
    - lifecycle: deleted, inactive, or archived records, a record that returned to an earlier state, rows older than the current rules;
    - access: a role without permission, access removed while connected, another user's or tenant's record, an event or endpoint called directly;
    - processes: not started yet, already started, dead, restarted empty, mailbox full, a message late, twice, or out of order, a timeout whose work still finishes;
    - failure: an exception halfway through a write, a job run again, a dependency that hangs, two users saving the same record, a node leaving the cluster, a full disk or connection pool;
    - environment: missing configuration, an empty database, a release instead of Mix, old code with the new schema, a job queued before the deploy.

## Gates

- **Never weaken a check to make it pass.** Change or remove a failing test only after showing that the test, not the code, contradicts the requirement, and say so; if you cannot tell, ask. Without the user's approval, add no linter or Dialyzer ignore, `@tag :skip`, longer timeout, lowered threshold, or retry until green, and no production branch that exists only for tests.
- **A failure is yours until proven otherwise.** Show that it fails without your change before you call it older, and report it anyway. A test that passes on a rerun is flaky, not fixed: on the BEAM that is often a real race. `mix test --repeat-until-failure N` (Elixir 1.17) helps to catch it.
- **Verify at the right scope.** While working, run what the change touches. At the end, on the final code, run the full suite and every gate the project has: `mix compile --warnings-as-errors`, `mix format --check-formatted`, `mix test`, and the linter and Dialyzer where it has them. An alias counts only for what it runs. Where one rewrites files (e.g. `mix format`) and the tree holds work that is not yours, run the checking forms instead. Any later edit reopens the gates. What a check skipped, excluded, or faked is unverified, and a partial run (e.g. `mix test --stale`, one file) proves only what it ran.
