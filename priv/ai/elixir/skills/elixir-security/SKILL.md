---
name: elixir-security
description: Security rules for Elixir on the BEAM, covering hostile input, authorization, safe sinks, secrets and personal data, abuse limits, audit trails, and third-party code. Use before designing, writing, or reviewing code that takes outside input, decides who may see or do something, handles secrets or personal data, builds a command, path, URL, or markup, or proposes a dependency, and when the user asks about security.
license: MIT
metadata:
    version: "0.0.1"
    author: "https://github.com/muzhawir"
    updated-at: "2027-01-01"
---

# Elixir security

These rules continue the engineering principles in `AGENTS.md` and bind in the same way: no exemption for size or hurry, evidence over
assumption, and an unmet rule is reported, never hidden.

## Before you write

1. **List the ways in.** Name every entry the change touches (e.g. a request, a message, a job argument, a file, a row an untrusted party
   wrote) and who controls each value.
2. **List who may do what.** Write a table of actor, action, and record. An empty cell is denied until the user answers it.
3. **Read the skill of each package involved,** such as the web framework or the database layer. It names the entries and sinks that package
   adds.
4. **Write the code and its proof together.** See [Prove it](#prove-it).

## Input

- **Zero-trust input.** Whatever crosses into trusted code is hostile until validated there: params, headers, cookies, every event or message a
  client sends, uploads, API responses, webhooks, job arguments, and stored data an untrusted party wrote. Validate type, format, size, range,
  and consistency against an allowlist, and reject what fails instead of guessing what it meant.
- **Never create atoms from it** (`String.to_atom/1`, `keys: :atoms`): atoms are never collected, and a full atom table stops the node.
- **An ID from outside** must name a record that exists and that this actor may use.
- **Judge a file by its content,** not its name or declared type.
- **Hiding is not protection.** A hidden or disabled control, an unlisted URL, and an unguessable ID protect nothing.

## Access

- **Authorize every action, deny by default.** Check on the server, when the action runs, that this actor may do this to this record and may
  set each value it changes. Do it in the function that acts, so that every path is covered: a request, a client event, a subscription to a
  topic, an API, an import, each record of a bulk action, a job. A child record must belong to the parent it was reached through. No rule, an
  empty rule set, an unknown role, or an unexpected state denies.
- **Removing access takes effect at once:** disconnect live connections, and end sessions, tokens, cached permissions, and queued work.
- **Least privilege.** Every account, token, and service gets the least that works.
- **Every read shows only what the actor may see.** This includes lists, searches, counts, option lists, exports, broadcasts, previews, and
  error messages. Scope the query itself; never load and then filter. Return only the fields the reader needs, and allow sorting and filtering
  only on those. Never encode a whole struct (e.g. by deriving a JSON encoder for every field) into a response, a job, or a log.

## Safe sinks

Whatever parses a value (e.g. a query, markup, a shell, a URL, a header, a log line, a spreadsheet) receives it through a safe interface,
whoever supplied it:

- **queries:** values as parameters, column names and sort directions from an allowlist, never an interpolated SQL string;
- **writes:** input sets only the fields this actor may set; an owner, role, or status is set in code;
- **markup:** escaped for its context, and marked as safe only after a vetted sanitizer;
- **code and terms:** never `Code.eval_string/3`, an EEx template, or a regex built from input, nor `:erlang.binary_to_term/2` on untrusted data,
  which even with `:safe` can return a function;
- **commands:** `System.cmd/3` with an argument list, never `System.shell/2` or `:os.cmd/1`;
- **paths:** confined to a base directory (e.g. `Path.safe_relative/2`), including those inside an archive;
- **URLs:** limited by scheme and host, with internal addresses refused when connecting and after each redirect; redirects only to allowlisted
  targets;
- **files:** uploads stored under server-made names outside public paths and served as downloads unless their type is safe; spreadsheet exports
  neutralize formulas.

## Secrets and personal data

- **Keep them contained:** out of code, commits, logs, URLs, error messages, test data, shared caches, and your own output. Open a file that holds
  secrets only when the task needs it, and never print it. Show real records masked, and only what the task needs.
- **Read secrets at run time** in `config/runtime.exs`: a module attribute or `config/config.exs` freezes the build machine's value into the
  release.
- **A crash report prints** the process state, the last message, and the arguments of the failed call, so protect them
  (`@derive {Inspect, except: [...]}`, `format_status`). An `erl_crash.dump` holds the memory of the whole node.
- **A leaked secret is compromised,** even after you delete the line: report it at once so that it can be rotated.
- **Copies of personal data** (e.g. exports, uploads, failed rows) are protected like the source and deleted when no longer needed. Collecting more
  of it, or showing it to more people, is the user's decision.

## Abuse

- **Limit what an attacker can repeat.** Bound sign-in, password reset, codes, search, uploads, connections, and whatever starts a job or process,
  by rate, size, and count, with a delay or temporary lockout after failures, keyed so that nobody can lock out someone else.
- **A failed guess reveals nothing,** neither by its message nor by its timing, not even whether the account exists. Compare tokens in constant
  time: `:crypto.hash_equals/2` (OTP 25), which raises when the sizes differ, or the framework's own function.

## Protection that exists already

- **Use the vetted protection.** Never bypass, weaken, or rebuild the framework's authentication, sessions, and CSRF protection. A GET request
  changes no state. A webhook verifies its signature over the raw body and refuses an old or repeated delivery. TLS verifies the other side: never
  `verify: :verify_none`.
- **Secure by default, closed on failure.** Whatever is new is private until a rule opens it. Debug pages, dashboards, evaluation tools, sample
  accounts, and default passwords never reach production unprotected. Security settings only tighten. A check that cannot complete denies.
- **The distribution port is a master key.** Whoever reaches it with the cookie can run any code on the node: keep it on a private network.

## Trace

**Sensitive actions leave a trace.** Who did what to which record, and when, must be answerable for whatever changes access, money, health, or
legal standing, exports personal data, or was refused. Write the trace through the project's audit mechanism on every path, in the same
transaction as a change it records, and without secrets. A log line is not an audit trail. If the project has no such mechanism, this rule is
unmet: stop and ask instead of building one unasked.

## Third-party code

- **Propose a dependency instead of adding it:** compiling a package already runs its code on your machine. First show which requirement Elixir and
  OTP do not meet. Where an installed package repeats what they have, propose its removal and do not start it unasked.
- **Wrap a package** only when several places call it or it is likely to be replaced.
- **It enters through Hex and `mix.lock`,** or git pinned to a commit, never as a copied file. A script loaded from another origin carries an
  integrity hash. Never disable a checksum check, and never change a version the task does not need.
- **Look at what is installed:** `mix hex.audit` reports vulnerable and retired packages, `mix hex.outdated` shows what waits. Report a vulnerable or
  retired package at once.
- **Publishing (`mix hex.publish`) reaches other people:** only on the user's request.

## Prove it

- **Roles and actions are a finite domain, so prove all of it.** Generate every pair of role and action, compare each result with a table written
  from the requirement, and include an unknown role and no actor at all.
- **A denial changes nothing.** Assert the refusal and that the stored data, the messages sent, and the jobs queued are as before.
- **Cross the borders on purpose:** another user's record, a child under the wrong parent, a removed permission on an open connection, an event
  sent without its button.
- **Feed each sink its own poison** (e.g. a quote, a tag, `../`, a formula, an internal address, a value one past the limit), and assert the stored or
  rendered result.
- **Break each check once** and see a test fail for that reason.
- **Report** exposed data or unauthorized access when you find it, not at the end.
