# Processes, messages, and OTP

## Built in first

**Use what the language and the platform already have.** Look in Elixir's standard library and OTP before you write or add anything. Step outside them only when you can name the requirement they do not meet, shown by their docs or a run. "Popular", "familiar", and "a nicer API" are not requirements. Whatever comes from outside is proposed to the user, never added on your own.

| Need | Built in |
|---|---|
| A process whose next step depends on its state | `:gen_statem`, with state timeouts |
| One process per user, room, or device | `Registry` and `DynamicSupervisor` |
| A process that became a bottleneck | `PartitionSupervisor`, or reads from `:ets` |
| Bounded parallel work | `Task.async_stream/3`, `Task.Supervisor.async_stream_nolink/4` |
| Shared reads, counters, rate limits | `:ets`, `:persistent_term`, `:counters`, `:atomics` |
| Events on one node, or across the cluster | `Registry` with duplicate keys; `:pg`, `:erpc` |
| Later or periodic work that may be lost | `Process.send_after/3` |
| JSON | `JSON` (Elixir 1.18), `:json` (OTP 27) |
| Calendar arithmetic | `Date`, `DateTime`, and `Duration` with `shift/2` (Elixir 1.17) |
| Random bytes, hashes, signatures, TLS | `:crypto`, `:public_key`, `:ssl` |
| Queues, ordered sets, graphs | `:queue`, `:gb_sets`, `:digraph` |
| Binary formats, archives, compression | binary pattern matching, `:zip`, `:erl_tar`, `:zlib`, `:zstd` (OTP 28) |
| Command-line arguments | `OptionParser` |
| Logs, and questions to a live system | `Logger`, `:sys`, `:trace` (OTP 27) |
| Proof | ExUnit with doctests, `:parameterize` (Elixir 1.18), `ExUnit.CaptureLog`, `mix test --cover` |

- **The oldest version the project supports decides** what is available, not the one you happen to run.
- **A primitive is not the finished thing.** Never hand-write what is hard to get right (e.g. cryptography, password hashing, tokens, HTML sanitizing, timezones, standard file formats): `:crypto` holds the parts of a password scheme, not the scheme. There a vetted implementation is the requirement.

## Processes and supervision

- **A process needs a runtime reason.** Use one for state that must be shared, for concurrency, or to isolate a failure, never to organize code: that is what modules and functions are for. Keep the logic in pure functions that a process calls, so it can be tested without one.
- **Every process has an owner that notices its death.** Long-lived processes belong in a supervision tree, one-off work under a `Task.Supervisor`, processes started on demand under a `DynamicSupervisor` or `PartitionSupervisor`. `Task.async/1` is only for a caller that awaits the result. After a bare `spawn/1`, nobody restarts the process, learns that it died, or stops it with the application.
- **Design the tree from dependencies.** Start a child after what it needs. Choose `:one_for_one`, `:rest_for_one`, or `:one_for_all` by what must restart together, and `:permanent`, `:transient`, or `:temporary` by whether a finished process should come back. By default the fourth crash within 5 seconds stops the supervisor and passes the failure up, and when the top supervisor of a release gives up, the node stops. Set the limits on purpose, so that one bad record or one unreachable service cannot take the system down.
- **A restart cures only what a fresh start cures.** `init/1` checks its configuration, returns quickly, and waits on nothing that can be down. Slow setup goes to `handle_continue/2`, but callers wait until that ends too, so bound it or answer "not ready". An unreachable service is an expected state to retry with backoff inside the process, not a reason to crash in a loop. A bad row or message crashes again after every restart: limit its attempts, then set it aside where people see it.
- **Know what dies with a process.** Its state, its mailbox, and the ETS tables it owns are gone, and all of them exist on one node. Whatever must survive a crash, a deployment, or a second node lives in durable storage, written before you confirm it to anyone.
- **Stop cleanly, but never depend on it.** On shutdown, stop taking new work and finish or hand back what is in progress within the child's `:shutdown` time. `terminate/2` runs then only if the process traps exits, and never on a kill or a power loss: data must be right even if it did not run.
- **Choose links and monitors deliberately.** A link makes two processes fail together, except when one ends normally; a monitor only tells you. Use `Task.Supervisor.async_nolink/2` when the caller must outlive the task. Trap exits only in a process that handles every `{:EXIT, pid, reason}` it can receive.
- **Finish what you start.** Await or shut down every task you start with `async`. `Task.yield/2` returns `nil` while the task still runs: shut it down or keep waiting. By default a timeout in `Task.async_stream/3` ends the caller as well.
- **Names are atoms.** Never create one at run time for a user, room, or device: use a `Registry` with `{:via, Registry, {name, key}}`. Registering a name or finding a `pid` can lose a race with another process starting or dying: handle `{:error, {:already_started, pid}}` and a `pid` that is already dead.
- **A running system can be asked.** `Process.info/2`, `:sys`, and `:trace` (OTP 27) show what a live process does. Give a process a name or a label (`Process.set_label/1`, Elixir 1.17), so that whoever looks can find it.

## Messages and state

- **A process handles one message at a time.** Its callbacks set the speed for everyone who waits. Keep them short, move slow work to a task and reply later with `GenServer.reply/2`, and never route a hot path through one process. Partition it, or serve reads from ETS.
- **Never deadlock.** Two processes that call each other wait until the timeout, and a process that calls itself exits. Calls go in one direction through the system.
- **Prefer `call`; choose `cast` knowingly.** A `call` slows a fast sender to the speed of the receiver and reports a dead server. `cast` and `send/2` do neither: use them only when losing the message is acceptable and the mailbox cannot grow without bound.
- **A timeout is not a failure of the work.** When a `call` times out, the server may still be doing it. The outcome is unknown: make the operation safe to repeat, or check its result before you retry or report failure. Never cure a slow server by raising the timeout, and never wait with `:infinity` on something that can hang.
- **Assume little about delivery.** Order holds only between one sender and one receiver. Messages are lost when a process or node dies, and a broadcast arrives at most once, only at whoever is subscribed at that moment. Subscribe first and load the state after, or you miss what happens in between. After a restart or reconnect, load it again from its source; never treat messages as the record of what happened.
- **Messages are an interface.** Hide them behind the module's functions and tag them clearly. A module that defines its own `handle_info/2` clauses crashes on a message none of them matches: end with a clause that logs it, never one that drops it silently. After you cancel a timer, a message it already sent can still arrive.
- **Send only what the receiver needs.** A message, a spawned closure's captured variables, and every ETS read are copied; only large binaries are shared. Send an ID, not a struct with preloaded associations. A small slice of a large binary keeps the whole binary in memory: use `:binary.copy/1` when you store one.
- **ETS is shared mutable state.** One operation is atomic; a read followed by a write is not. Use `:ets.update_counter/3`, `:ets.insert_new/2`, or one owner that performs every write. Keep tables `:protected` unless other processes must write. Use `:persistent_term` only for what almost never changes: replacing a term can force a garbage collection in every process.
- **More than one node is the normal case.** A local name, an ETS table, and a GenServer that "guarantees" uniqueness hold on one node only, and a rolling deploy runs two nodes even where one is planned. During a network split, two nodes can each believe they own the same thing. Put a guarantee that must hold everywhere in the database.
- **Context does not follow you into another process.** The process dictionary, Logger metadata, and an open database transaction stay behind: a query in a task started inside a transaction runs outside it, on another connection, and does not see its writes. Pass what the work needs as arguments.

## Outside services, jobs, and locks

- **Outside calls degrade visibly.** Every call to a service, queue, or cache has a timeout and a limit on concurrent calls. Retry only what is safe to repeat, a bounded number of times, with backoff and jitter, and in one layer only, because nested retries multiply. A slow dependency must not use up the processes or connections that everything else needs. A fallback may skip or delay a feature and says so; it never invents data, hides a failed write, or skips a check. What two systems must agree on (e.g. payments) needs a comparison that finds the differences.
- **Background work survives interruption and repetition.** Every job can be killed at any line and run again without losing or duplicating its effect; where an outside effect cannot be made safe to repeat, state the risk. It has a timeout and a limit on attempts. It carries record IDs, not structs, and loads the records and checks permission again when it runs. Work that must not be lost never lives only in a `Task` or in process state.
- **A lock can be lost.** Where overlapping runs would corrupt data, let the database prevent the overlap with a constraint, a claimed row, or a lock held by a transaction. A lock with an expiry can lapse while its holder still works, so each write also checks that the holder still owns it.
