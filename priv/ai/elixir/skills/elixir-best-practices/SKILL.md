---
name: elixir-best-practices
description: The detailed rules behind the engineering principles for Elixir and OTP, covering planning, processes and messages, failure, types, readable code, correct data, test-driven development and proof, and releases. Use before planning, writing, changing, testing, debugging, or deploying Elixir code, and when the user asks how Elixir code should be structured, named, documented, or tested.
license: MIT
metadata:
    version: "0.0.1"
    author: "https://github.com/muzhawir"
    updated-at: "2027-01-01"
---

# Elixir best practices

The engineering principles in `AGENTS.md` say what we care about and why. This skill holds the detail: what the BEAM does, what each built-in
promises, where Elixir stays silent, and how a claim is proven. The principles decide when the two seem to differ.

## Workflow

1. **Find the part you are working on** in the index below, and read its reference before you design or write that part. A change usually touches
   two or three of them.
2. **Check the installed version** when a detail depends on it. Version notes name the release that introduced a feature; the oldest version the
   project supports decides.
3. **Work in thin slices,** each from red to green to refactor, as `references/testing.md` describes.
4. **Before you finish,** hunt for defects and run the gates, both in `references/testing.md`.

## Index

### Planning, analysis, and evidence — `references/planning.md`

The worst case, done stated as claims, questions only the user can answer, scope, finding every user of what you change, diagnosis, tracing data,
mapping states, what counts as evidence, how to report.

### Processes, messages, and OTP — `references/otp.md`

What OTP and the standard library already have, when a process is justified, supervision trees, restarts, links and monitors, `call` and `cast`,
timeouts, delivery, ETS, more than one node, outside services, background jobs, locks.

### Writing Elixir — `references/code.md`

Simple design, expected failures and bugs, assertive code, what the type checker sees and misses, naming, docs, macros, calls that fail without a
word, generated files. Holds the worked example.

### Correct data — `references/data.md`

Invariants, one source of truth, state machines, comparing values, transactions, races, money, time, history.

### Testing — `references/testing.md`

Red, green, refactor; tests as proofs; doctests; trustworthy tests; the list of edges; the gates. Proves the worked example.

### Deployment, maintenance, and live systems — `references/operations.md`

Guarded actions in detail, releases, configuration, old and new code side by side, the way back, incidents, upgrades.
