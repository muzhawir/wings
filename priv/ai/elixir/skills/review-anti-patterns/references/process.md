---
adapted-from:
    - "https://elixir.hexdocs.pm/process-anti-patterns.md"
copyright: "Copyright 2021 The Elixir Team"
license: "Apache-2.0"
license-file: "LICENSE"
---

# Process-related anti-patterns

Potential anti-patterns in processes and process-based abstractions.

## Code organization by process

**Problem.** Using a process to organize pure code. A process is not an anti-pattern itself, but should model runtime
properties: concurrency, access to shared resources, error isolation. Using a single process for code organization
creates a bottleneck as calls grow.

**Example.** A `Calculator` `GenServer` whose `handle_call/3` clauses only compute `a + b` and `a - b`.

**Refactoring.** Use modules and functions: `Calculator.add/2` and `Calculator.subtract/2`. Libraries should not impose
behavior such as parallelization on callers; leave that decision to the client.

## Scattered process interfaces

**Problem.** Responsibility for directly interacting with an `Agent`, `GenServer`, or other process abstraction is
spread across the system. This duplicates code, complicates maintenance, and lets any format of shared data be
stored, which invites bugs.

**Example.** Modules `A`, `B`, `C`, and `D` call `Agent.update/2` and `Agent.get/2` directly with different data
shapes (lists, maps, atoms). For a `GenServer`, direct `GenServer.call/3` and `cast/2` spread across modules.

**Refactoring.** Centralize interaction in one owning module that defines the accepted data format and API, e.g.
`Foo.Bucket` with `start_link/1`, `get/2`, and `put/3` over a map. Other modules call `Foo.Bucket` instead of the
process API.

## Sending unnecessary data

**Problem.** Sending a message copies it to the receiving process. Large messages cost CPU and memory. This applies to
`send/2`, `GenServer.call/3`, initial data in `GenServer.start_link/3`, and `spawn/1`, `Task.async/1`,
`Task.async_stream/3`, and similar: anonymous functions capture referenced variables, and everything captured is
copied.

**Example.** `spawn(fn -> log_request_ip(conn) end)` copies the whole connection. Even `spawn(fn ->
log_request_ip(conn.remote_ip) end)` copies all of `conn`, because the closure captures `conn` before extracting the
field. `GenServer.cast(pid, {:report_ip_address, conn})` copies it too.

**Refactoring.** Send the minimum needed: extract fields before creating the closure or message, e.g. `ip_address =
conn.remote_ip; spawn(fn -> log_request_ip(ip_address) end)` and `GenServer.cast(pid, {:report_ip_address,
conn.remote_ip})`. If only the receiving process needs the data, let it fetch the data. `:persistent_term` can share
data between processes when it changes infrequently.

## Unsupervised processes

**Problem.** Starting processes outside a supervision tree makes their visibility and lifecycle hard to control.
Long-running processes outside supervision need ad-hoc ordering and have no guaranteed termination.

**Example.** A `Counter` `Agent` started by calling `Counter.start_link/1` directly, outside any supervisor.

**Refactoring.** Start all processes inside a supervision tree, e.g. list `Counter` and `{Counter, ...}` (via
`Supervisor.child_spec/2` when custom ids or options are needed) under an application supervisor. Supervision gives
deterministic start order and reverse shutdown order with cleanup, configurable restart strategies, and introspection
through Phoenix.LiveDashboard or Erlang observer.
