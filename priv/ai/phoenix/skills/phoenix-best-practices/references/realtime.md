---
adapted-from:
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/real_time/channels.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/real_time/presence.md"
copyright: "Copyright (c) 2014 Chris McCord"
license: "MIT"
license-file: "LICENSE"
---

# Channels and Presence

## Channels model

- Channels provide soft real-time, bidirectional communication over long-lived connections. Clients connect over a transport (WebSocket or long polling) to a node and join topics on that connection; clients `push` to joined topics and receive pushed events, and servers push/broadcast to subscribers.
- Each channel server is a lightweight Erlang process per client and topic, holding the `%Phoenix.Socket{}` and state in `socket.assigns`.
- Broadcasts reach all topic subscribers across cluster nodes via Phoenix's internal PubSub (default `Phoenix.PubSub.PG2` over Erlang VM messaging; `Phoenix.PubSub.Redis` where distributed Elixir is unavailable); each extra node costs one inter-node message per broadcast.
- Any networked client works given a library; Phoenix ships a JS client (`phoenix.js`), with third-party clients for Swift, Java/Kotlin, C#, Elixir, GDScript.

## Endpoint and socket setup

- In `Endpoint`, a `socket` declaration maps a URL to a socket handler and configures transports (`websocket`, `longpoll`): `socket "/socket", HelloWeb.UserSocket, websocket: true, longpoll: false, auth_token: true`.
- `mix phx.gen.socket User` creates `assets/js/user_socket.js` and `lib/hello_web/channels/user_socket.ex`, prompting to add the `socket` line in `endpoint.ex` and `import "./user_socket.js"` in `app.js`.
- Phoenix invokes `UserSocket.connect/2` (token guide: `connect/3` with `connect_info`) to authenticate/identify the connection, set default socket assigns, and define channel routes. Client: `new Socket("/socket", {authToken: window.userToken})`.

## Channel routes and topics

- Channel routes match topic strings and dispatch to a channel module; `*` is a wildcard: `channel "room:*", HelloWeb.RoomChannel` dispatches both `room:lobby` and `room:123`. Topics are string identifiers, commonly `"topic:subtopic"` such as `"users:123"` composed from record IDs.
- `Phoenix.Socket.Message` struct keys: `topic` (string or `"topic:subtopic"`), `event` (e.g. `"phx_join"`), `payload`, `ref` (unique string ref).

## Channel callbacks

- A channel does `use Phoenix.Channel` and implements clauses of `join/3`, `terminate/2`, `handle_in/3`, and `handle_out/3`.
- `join/3` authorizes joining a topic, returning `{:ok, socket}` or `{:error, %{reason: "unauthorized"}}`; e.g. allow `"room:lobby"`, reject `"room:" <> _private_room_id`.
- `handle_in/3` handles incoming client events, matching event name and payload: on `"new_msg"` with `%{"body" => body}`, `broadcast!(socket, "new_msg", %{body: body})`, then `{:noreply, socket}`.
- `broadcast!/3` notifies all joined clients on the socket's topic and invokes their `handle_out/3`. Default `handle_out/3` pushes the message to the client; to customize/filter, declare `intercept ["user_joined"]` and define `handle_out/3` (e.g. skip recipients where `Accounts.ignoring_user?/2` is true, else `push(socket, "user_joined", msg)` and `{:noreply, socket}`).
- `handle_out/3` runs for every recipient; avoid expensive operations (e.g. database hits) there.

## JavaScript client usage

- `socket.channel(topic, params)` creates a channel; `channel.join().receive("ok", ...).receive("error", ...)` joins; `channel.push(event, payload)` sends; `channel.on(event, payload => ...)` receives.

## Token authentication

- Token auth is transport-agnostic and well-suited to long-running connections; prefer it over sessions.
1. Enable `auth_token: true` in the `socket` declaration.
2. In the browser pipeline, a plug signs a token for the authenticated user: with e.g. `OurAuth` setting `conn.assigns[:current_user]`, call `Phoenix.Token.sign(conn, "user socket", current_user.id)` into `conn.assigns[:user_token]`.
3. Expose it in the root layout before `app.js`: `<script>window.userToken = "<%= assigns[:user_token] %>";</script>`.
4. Pass `authToken: window.userToken` to `new Socket/2`; in `connect`, `Phoenix.Token.verify(socket, "user socket", connect_info[:auth_token], max_age: 1209600)` (two weeks); on `{:ok, user_id}` return `{:ok, assign(socket, :current_user, user_id)}`, else `:error`.
5. In JS call `socket.connect()`, then join channels as above.

## Fault tolerance and delivery guarantees

- Subscriptions live in an in-memory ETS table. If a channel crashes, clients are notified and `Channel.onError` fires; clients reconnect with exponential backoff, rejoin prior topics, and resume receiving messages.
- Client outgoing messages queue in a `PushBuffer` until connected or a `timeout` event (default 5000 ms); held in memory only, so closing the tab loses them.
- Server-to-client delivery is at-most-once: messages are not persisted or resent, and unsent messages are lost on server restart.
- For stronger guarantees, persist messages and let clients catch up: track `last_seen_id` (or `last_updated_at`), pass it as a join param, and return missed messages from `join/3` (`fetch_messages_since(params["last_seen_id"])` -> `{:ok, %{messages: messages}, socket}`), bumping it on each received event.

## Presence

- Phoenix Presence registers process info on a topic and replicates it transparently across the cluster. It has no single point of failure or source of truth, uses only the standard library, and self-heals.
- Generate a presence module with `mix phx.gen.presence` (`lib/hello_web/channels/presence.ex`): `use Phoenix.Presence, otp_app: :hello, pubsub_server: Hello.PubSub`; add it to the supervision tree in `application.ex`.
- Track from a channel, usually after join (`send(self(), :after_join)` in `join/3`): in `handle_info(:after_join, socket)`, call `Presence.track(socket, socket.assigns.name, %{online_at: inspect(System.system_time(:second))})`, `push(socket, "presence_state", Presence.list(socket))`, and return `{:noreply, socket}`.
- `Presence.track/4` registers the socket under a presence key with metadata (any map); `Presence.list(socket)` returns presences keyed by id, each with a `metas` list (one per connection).
- Client side, `new Presence(channel)` listens for `"presence_state"` and `"presence_diff"`; `presence.onSync(callback)` reacts to state changes. `presence.list((id, {metas: [first, ...rest]}) => ...)` iterates presences with the id and its metas; `rest.length + 1` gives the connection count. Closing tabs decrements it and removes the user when no metas remain.
- Security: don't trust names from URL/params. Use token auth and read `socket.assigns.user_id` (set in `UserSocket`) instead of parameter-derived assigns.

## Presence with LiveView

- Each LiveView is a stateful process; holding presence state there duplicates the online list in memory. Keep tracking in the `Presence` process and forward events to LiveViews, which update via a stream.
- Optional callbacks: `init/1` initializes per-process state (`def init(_opts), do: {:ok, %{}}`); `fetch/2` reshapes fetched data (e.g. `fetch(_topic, presences)` adding `id` and a `user` map per meta); `handle_metas/4` receives `(topic, %{joins: joins, leaves: leaves}, presences, state)`, broadcasts join/leave events per user id (using `presences` for metas), and returns `{:ok, state}`.
- Broadcast on `"proxy:<topic>"` (`Phoenix.PubSub.local_broadcast(Hello.PubSub, "proxy:#{topic}", {__MODULE__, {:join | :leave, user_data}})`) so LiveViews don't receive raw presence events; wrap with helpers (`list_online_users/0`, `track_user/2`, `subscribe/0` calling `Phoenix.PubSub.subscribe(Hello.PubSub, "proxy:online_users")`).
- In LiveView, on connected mount (`connected?(socket)`) track the user, subscribe, and seed the stream. Handle `{PresenceModule, {:join, presence}}` with `stream_insert/3`; for `{:leave, presence}`, `stream_delete/3` if `presence.metas == []`, else `stream_insert/3`. Render with `phx-update="stream"` and `:for` over the stream.
