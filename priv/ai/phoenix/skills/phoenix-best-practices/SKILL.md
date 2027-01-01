---
name: phoenix-best-practices
description: Guide Phoenix web development with the official Phoenix guides, covering request lifecycle, plugs, routing, controllers, components, JSON APIs, contexts, security and scopes, channels and Presence, testing, assets, and telemetry. Use when writing or changing Phoenix code or tests, or when the user asks how Phoenix code should be structured.
license: MIT
metadata:
    version: "0.1.0"
    author: "https://github.com/muzhawir"
    reference: "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides, https://phoenix.hexdocs.pm/llms.txt"
    updated-at: "2027-01-01"
---

# Phoenix best practices

This skill condenses the official Phoenix v1.8.19 guides into short references for writing Phoenix code. The
installed Phoenix package's own usage rules (if present) are already included in `AGENTS.md`; this skill adds the
deeper guidance from the guides. When the project uses a different Phoenix version, the installed package's usage
rules and `mix help` take precedence.

The references adapt the Phoenix v1.8.19 guides (Copyright (c) 2014 Chris McCord, MIT; see `references/LICENSE`), except
`references/principles.md`, which holds wings' own rules.

## Workflow

1. **Identify the area** being written or changed, then read the reference named in the matching index heading below
   before editing.
2. **Check the installed package** when a detail depends on version: read `deps/phoenix/usage-rules/` or run
   `mix help Phoenix.<Module>` (do not run `mix compile` first; see the Elixir guidelines). Apply the installed
   version's rules when they differ from these references.
3. **Write code and tests** following the reference and existing project conventions. Use the project's generators
   when they fit, then review their output as ordinary code.
4. **Verify** with the tests and checks the project requires for the changed code. A behavior change needs its test;
   security and access-control changes need both allowed and denied cases covered.
5. **Report** what changed and which checks ran. Do not cite these references as a substitute for observed behavior.

## Index

Read the reference named in the heading before writing or changing code in that area.

### Engineering principles in Phoenix — `references/principles.md`

Read this one for every change: authorization in each callback, `mount/3` running twice, what PubSub does not promise, names the
compiler does not see, and what `mix precommit` covers.

### Web layer — `references/web.md`

Request lifecycle, plugs and pipelines, router and verified routes, controllers, redirects and flash, function
components and HEEx, JSON and API handling, directory structure.

### Contexts and data modelling — `references/contexts.md`

Context boundaries and naming, schemas, changesets and migrations, atomic operations, in-context relationships,
cross-context ownership and scopes, cart and order workflows, FAQ rules and caveats.

### Security, authentication, and scopes — `references/security.md`

RCE, SQL injection, SSRF, CORS, broken access control, XSS, CSRF, `mix phx.gen.auth`, scopes, and API authentication.

### Real-time — `references/realtime.md`

Sockets, channel routes and callbacks, token authentication, delivery guarantees, Presence, and Presence with
LiveView.

### Testing — `references/testing.md`

Test tags and concurrency, `ConnCase`, context and schema tests, controller tests, fixtures, and channel tests.

### Assets and telemetry — `references/operations.md`

Asset pipeline and options, digest and cache busting, telemetry events, metrics, reporters, and custom events.
