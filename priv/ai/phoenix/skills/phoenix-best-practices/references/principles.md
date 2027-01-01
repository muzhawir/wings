# Engineering principles in Phoenix

These rules belong to wings and are not taken from the Phoenix guides. They apply the engineering principles in `AGENTS.md` to
Phoenix and bind in the same way.

## Every callback is a way in

- A client can send any event at any time, with or without a button for it. Authorize in each `handle_event/3` and
  `handle_params/3`, and not only in `mount/3`; in a channel, in `join/3` and in each `handle_in/3`. Better still, authorize in
  the context function they all call.
- Subscribing to a PubSub topic is a read: check access before `subscribe`, and build the topic from the scope, not from a
  parameter.
- When access is removed, disconnect the live sockets that still hold it.
- `mount/3` and `handle_params/3` are reached by GET, so they change no state.

## Keep the page quick

- `mount/3` runs twice on the first page load, once for the HTML and once for the socket. Do not do expensive or unrepeatable
  work in it without that in mind.
- A request, `mount/3`, and `handle_event/3` answer in bounded time. Longer work runs outside them, with its progress and failure
  visible to the user.

## PubSub is a hint, not a record

- A broadcast returns `:ok` even when nobody receives it, and it is delivered at most once, to whoever is subscribed at that
  moment.
- Subscribe first and load the state after, or you miss what happens in between. After a reconnect, load it again from the
  database.
- Broadcast after the transaction commits, never inside it.

## Use the protection Phoenix has

- Never bypass or rebuild the authentication, sessions, and CSRF protection that Phoenix generates.
- `raw/1` only on content that passed a vetted sanitizer.
- Compare tokens with `Plug.Crypto.secure_compare/2`. Verify a webhook's signature over the raw body, which a parser has
  consumed unless you keep it.
- LiveDashboard, the mailbox preview, and other development routes never reach production unprotected.

## Before you change something

- The compiler does not see everything that uses a name. Search for template events (e.g. `phx-click`), PubSub subscribers, and
  telemetry handlers too.
- Code from a generator such as `mix phx.gen.live` is ordinary code: review it like your own. Compiled assets in `priv/static` are
  not: change the source and build them again.
- A telemetry handler that raises is detached until the next start. One log line says so, and then its metrics stop.

## Before you call it done

- `mix precommit` counts only for what its alias runs. In a new Phoenix project that includes no Credo or Dialyzer, and it
  rewrites files (`format`, `deps.unlock --unused`). Where the tree holds work that is not yours, run `mix format --check-formatted`
  and `mix deps.unlock --check-unused` instead.
