---
name: elixir-performance
description: Performance and capacity rules for Elixir on the BEAM, covering limits on everything that grows, the cost of lists, processes, messages, and NIFs, measuring before optimizing, caching, and back-pressure. Use before designing, writing, or reviewing code that handles data that grows, loops over it, adds a cache, a queue, or concurrency, or answers someone who waits, and when the user reports something slow or asks to optimize.
license: MIT
metadata:
    version: "0.0.1"
    author: "https://github.com/muzhawir"
    updated-at: "2027-01-01"
---

# Elixir performance

These rules continue the engineering principles in `AGENTS.md` and bind in the same way. Performance here means two things: the system keeps
answering at production volume, and it refuses early instead of falling over.

## Work in this order

1. **Name what grows** (e.g. rows, callers, messages, file size) and how large it can get in production. Assume a table is large until you know.
2. **Set the limit** and decide what happens one past it.
3. **Measure** before you change anything that already works. A reported slowness is a symptom: find the line, message, or query that causes it.
4. **Change one thing,** measure the same way again, and keep the change only if the number moved.
5. **Guard the result** with a test that does not depend on time. See [Prove it](#prove-it).

For queries, read the skill of the database layer as well, where the project has one.

## Everything is bounded

- **Limit all that can grow.** Rows, memory, time, output, mailboxes, processes, ETS tables, binaries, and concurrency have a limit at production
  volume, including every size a caller controls (e.g. page size, date range, the expanded size of a compressed file). Paginate, stream, or cap, and
  reject input above the cap with a clear message.
- **Choose the limits that OTP leaves open:** `max_concurrency` and `timeout` for `Task.async_stream/3`, and `max_children` for a `DynamicSupervisor`,
  which has no limit by default.
- **A slow consumer must slow the producer.** An unbounded queue, and a mailbox is one, only delays the failure.
- **Under overload, refuse new work early** and keep the critical path alive.

## Know what the code costs

- **Work does not multiply with the rows.** Fetch what a loop needs before the loop, in one call, not once per item. Writes that a guard needs one by
  one stay so, in bounded chunks. Filter, sort, and aggregate where the data lives, and select only what is used.
- **Lists are linked.** `length/1`, `Enum.at/2`, `in`, and `list ++ [item]` walk the whole list, so never use them in a loop over data that grows.
  Prepend and reverse, and look up in a `Map` or `MapSet`. Build large output as iodata.
- **`Enum` builds a full list at each step.** Use one pass, or `Stream` for data that is large or comes from I/O.
- **Messages are copied.** So are a spawned closure's variables and every ETS read. Send an ID, not a large struct.
- **One process is one lane.** Work routed through a single server runs one item at a time, however many cores there are. Partition it, or read from ETS.
- **A long-running NIF blocks a scheduler,** and a crash in one kills the whole node.

## Measured, not guessed

- **Use a measure that does not depend on the data at hand** (e.g. the number of calls or queries as rows grow, reductions, mailbox length, the query
  plan), never "it is fast" on ten rows.
- **Look with what the runtime has:** `mix profile.tprof` counts calls, time, or memory (since OTP 27), `Process.info/2` with `:reductions`,
  `:message_queue_len`, or `:memory` shows one process, and `:timer.tc/1` times one call. A benchmark compares versions on inputs of production size.
- **On a live system, take cheap reads only,** and only where you were allowed to look.

## Cache only a measured cost

The key holds everything the result depends on, permissions included. Bound its size and age, let one process rebuild an expired entry while the
others wait for a limited time, and invalidate it after every writer commits. Nothing kept in memory reaches an actor who could not have produced it.

## Keep the waiting short

- **Whoever waits gets an answer in bounded time.** Work that grows with the data, or that the answer does not need, runs outside the request, with its
  progress and failure visible to the user: in a supervised task if it may be lost, in a durable job if it may not.
- **Short transactions, narrow locks.** A transaction holds a pool connection: no HTTP call, no `call` to another process, no long computation inside
  one. Take locks in one order. Process long changes in chunks that each commit and can resume.

## Prove it

- **Count, do not time.** Run the path with two items and with twenty, and assert the same number of queries, calls, or messages. A test that asserts
  milliseconds fails at random.
- **Test the limit from both sides:** exactly at the cap it works, one past it is refused with its message.
- **Overload it on purpose.** Send more than the limit at once and assert that the critical path still answers and the rest is refused, not queued
  without end.
- **Report numbers as observed,** before and after, with the input they came from.
