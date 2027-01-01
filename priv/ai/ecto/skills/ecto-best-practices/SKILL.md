---
name: ecto-best-practices
description: Rules for correct, safe, and bounded database work with Ecto, covering queries, constraints and changesets, transactions, racing writers, calls that fail silently, migrations, query cost, and sandbox tests. Use before writing, changing, or reviewing an Ecto query, schema, changeset, transaction, migration, or a test that touches the database, and when a total, list, or report looks wrong.
license: MIT
metadata:
    version: "0.0.1"
    author: "https://github.com/muzhawir"
    updated-at: "2027-01-01"
---

# Ecto best practices

These rules continue the engineering principles in `AGENTS.md` and bind in the same way. Names were checked against Ecto 3.14; confirm them in the
version in `deps/ecto` before you rely on them. What is said about the database itself is PostgreSQL unless stated otherwise.

## Guarded first

`mix ecto.drop`, `mix ecto.reset`, and a rollback that drops a column destroy data. Run them only when the user asked for it on that database, or
when the database is named as rebuilt at will. `MIX_ENV` does not prove which database a command reaches: read the configured URL.

## Queries

A query is logic: check each part against the rule, test it with rows built to hit each part, and reconcile totals with their source rows by another
route.

- **Joins.** A one-to-many join multiplies rows and inflates counts and sums. An inner join drops rows without a match, and so does a left join
  filtered on its optional side in `where`.
- **Null.** A comparison with null is never true, so `!=` and `not` drop those rows too. Ecto raises when you compare with a `nil` value, but cannot
  warn about a column that holds null: use `is_nil/1`. `not in` over a set with a null matches nothing. A check constraint lets null pass, and a unique
  index lets it repeat unless told otherwise. Aggregates over a column skip nulls, and the sum of no rows is `nil`, not `0`.
- **Scope.** State which records are included (e.g. soft-deleted, inactive, future-dated), and know any default scope (e.g. in `prepare_query/3`).
  `or_where` is an alternative to everything before it, so it can escape a tenant or permission filter: group alternatives inside one `where` with
  `dynamic/2` or `or`.
- **Order.** Without `order_by`, order is undefined. Whatever is paginated, limited, or called "first" or "latest" orders by a unique key or adds one
  as a tie-breaker. A loop over rows that can change while it runs moves by key, not by offset.
- **Snapshot.** Two queries can see different data, even inside one transaction at the default isolation level. Figures that must agree come from one
  query or from a repeatable-read transaction.
- **Text.** Case, collation, whitespace, and encoding decide what "equal" and "sorted" mean, and the database and Elixir can disagree.
- **Input reaches a query as a value:** `^` in Ecto, parameters in `Repo.query/3`, column names and sort directions from an allowlist, never an
  interpolated SQL string.

## Constraints and changesets

- **The database has the last word.** A changeset guards only the writers that use it. `insert_all`, `update_all`, a migration, a seed script, and IEx
  pass it by, so a rule that must always hold is a constraint.
- **A validation that queries first can lose a race** (e.g. `unsafe_validate_unique/3`). `unique_constraint/3` does not enforce anything: it turns the
  database's refusal into an error on the changeset, so the index must exist.
- **`cast/4` lists only what the actor may set.** An owner, role, or status is set in code.
- **A closed set is an `Ecto.Enum`,** with a check constraint behind it where other writers reach the column.
- **Compare decimals with `Decimal.compare/2`,** never with `==` or `<`. Money is an integer in the smallest unit or a `Decimal`.
- **Hide what must not be printed** with `redact: true` on the field, and never derive a JSON encoder for a whole schema.

## Writes

- **Writes that belong together** go in one `Repo.transact/2` or `Ecto.Multi`. A nested transaction commits only with the outermost one. After a
  database error, PostgreSQL refuses every further query in that transaction: let it roll back.
- **What others see waits for the commit:** messages, broadcasts, mail, files, and calls to other services.
- **A process started inside a transaction is outside it.** Its queries use another connection and do not see the open writes.
- **Never write a value computed from an earlier read.** Use `update_all` with `inc`, a condition in the `where` whose count you check, a row lock, or
  `optimistic_lock/3`. The default isolation level does not prevent a lost update.
- **A session-level advisory lock** taken through a pool stays on the connection after your code returns. Use one that ends with the transaction.

## What stays silent

These succeed without a word, so check them yourself:

- a function given to `Repo.transaction/2` that returns `{:error, reason}` still commits: use `Repo.transact/2` where the installed Ecto has it, or
  `Repo.rollback/1`;
- `Repo.insert/2` with `on_conflict: :nothing` returns `{:ok, struct}` when it inserted nothing;
- `update_all` and `delete_all` that match no row return a count of `0`, which you must compare with what you expected;
- `insert_all` runs no changeset and sets no timestamps, and `cast/4` ignores each parameter it does not list.

## Migrations

- **Each has a tested way back** that loses no earlier data. Run it forward, back, and forward again on a copy with rows in it.
- **It uses no application schema,** because the schema changes later. It names tables and columns itself.
- **Expand first, contract in a later release.** Old and new code share the table during a deploy, so never drop or rename in one step.
- **Do not block a large table.** Create an index with `concurrently: true`, with `@disable_ddl_transaction true` and `@disable_migration_lock true` in
  that migration, or use a window the user approved.
- **Look at the data before you add a constraint,** and say what it does with soft-deleted rows.
- **Never edit one that has run** anywhere but your own machine: add a new one.
- **In a release there is no Mix:** migrations run through a function in the application.

## Query cost

- **The number of queries does not grow with the rows:** preload, join, or batch.
- **An index serves every filter, join, and sort on a table that grows,** confirmed in the query plan (`Repo.explain/3`). A search no index can serve
  is bounded another way.
- **Filter, sort, and aggregate in the database,** and select only what is used.
- **A transaction holds a pool connection:** no HTTP call, no `call` to another process, no long computation inside one. Take locks in one order, and
  process long changes in chunks that each commit and can resume.

## Prove it

- **Never fake the database.** Constraints, queries, and races are where the defects hide.
- **Build the rows that break the query:** no match, two matches, a null, a soft-deleted row, another tenant's row, two rows with the same sort value.
- **Go past the changeset.** Write the forbidden row with `insert_all` and assert that the database refuses it.
- **Count the queries.** Each path that handles a set of records has a test that runs the same number of queries for two rows as for twenty.
- **Race on real connections.** Processes that share one connection of the sandbox take turns, so a lost update passes the test. Use
  `Ecto.Adapters.SQL.Sandbox.unboxed_run/2` without `async`, and delete what it committed.
- **Give a process that a test starts access** to the test's sandbox connection, with `Ecto.Adapters.SQL.Sandbox.allow/3`.
