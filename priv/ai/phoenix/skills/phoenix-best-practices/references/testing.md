---
adapted-from:
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/testing/testing.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/testing/testing_contexts.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/testing/testing_controllers.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/testing/testing_channels.md"
copyright: "Copyright (c) 2014 Chris McCord"
license: "MIT"
license-file: "LICENSE"
---

# Testing

Phoenix uses ExUnit. Generated apps include `test/test_helper.exs`, `test/support/{conn,data,channel}_case.ex`, controller/view tests, and resource tests. `ConnCase`, `DataCase`, and `ChannelCase` are `ExUnit.CaseTemplate`s wrapping `ExUnit.Case`. Assumes a working app and the contexts/channels guides where relevant. Generators (e.g. `mix phx.gen.html Blog Post posts title body:text`) create tests/fixtures; add the route and migrate.

## Running tests, tags, and concurrency

- `mix test` runs all; pass a directory, file, or `file:line` for one test. Any line in a test works. Line filters are ExUnit tags (`line: "11"`); ExUnit prints included/excluded tags. See `mix help test`.
- Tags: `@moduletag :tag` (atom = true), `@moduletag tag: "value"`, `@tag key: "value"`. Filter with `--only tag` / `--only tag:value` and `--exclude tag` / `--exclude tag:value`; combine e.g. `--exclude error_view_case --include individual_test:yup`. `--only tag:true` matches an atom tag; `--only tag:false` matches nothing and warns no test ran.
- Default exclusions are set in `test/test_helper.exs`:

```elixir
ExUnit.start(exclude: [error_view_case: true])
Ecto.Adapters.SQL.Sandbox.mode(Hello.Repo, :manual)
```

Override excluded defaults with `--include`; useful for long-running tests run only in CI or specific scenarios.
- Random order uses a seed; reproduce with `mix test --seed 401472`. Order-dependent failures usually expose leaked state.
- Partitioning: `config/test.exs` sets `database: "hello_test#{System.get_env("MIX_TEST_PARTITION")}"`. Unset by default; in CI run `MIX_TEST_PARTITION=1`..`4` with `mix test --partitions 4`; each partition gets a distinct DB.
- `async: true` runs cases in parallel; tests within a case stay serial. SQL Sandbox rolls back each test's transaction, allowing concurrent DB writes; it uses `shared: not tags[:async]`. PostgreSQL supports this; `async` speeds context/controller tests—see `Ecto.Adapters.SQL.Sandbox` for caveats.

## ConnCase and connection tests

`test/support/conn_case.ex` uses `ExUnit.CaseTemplate`. Its `using` block injects `@endpoint HelloWeb.Endpoint`, enables verified routes via `use HelloWeb, :verified_routes`, and imports `Plug.Conn`, `Phoenix.ConnTest`, and `HelloWeb.ConnCase`; `~p` paths are checked against the router. Setup starts the sandbox and returns a fresh `Plug.Conn` as `%{conn: conn}`:

```elixir
setup tags do
  Hello.DataCase.setup_sandbox(tags)
  {:ok, conn: Phoenix.ConnTest.build_conn()}
end
```

`test/3` takes a name, context, and body; `assert` checks truthiness; request helpers return the updated conn:

```elixir
test "GET /", %{conn: conn} do
  conn = get(conn, ~p"/")
  assert html_response(conn, 200) =~ "Peace of mind from prototype to production"
end
```

`html_response(conn, 200)` asserts rendered HTML with status 200 and returns the body; also `json_response/2`, `response/2`. View tests import `Phoenix.Template` for `render_to_string/4` (ErrorHTML `"404"` -> `"Not Found"`, `"500"` -> `"Internal Server Error"`), optionally `async: true`.

## Context and schema tests

`use Hello.DataCase` aliases `Hello.Repo`, imports `Ecto`, `Ecto.Changeset`, `Ecto.Query`, and `Hello.DataCase`, and adds DB isolation. Setup calls `setup_sandbox(tags)` and returns `:ok`; the helper:

```elixir
pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Hello.Repo, shared: not tags[:async])
on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
```

`errors_on(changeset)` builds an assertion-friendly validation-error map.

Keep side-effect-free schemas/changesets/data structures in the schema; put persistence/API work in the context. Generated context tests `use Hello.DataCase`, alias the context, import fixtures, set `@invalid_attrs %{body: nil, title: nil}`, and use `describe "posts"` (each schema adds a describe). They call context functions and assert, e.g. `post = post_fixture(); assert Blog.list_posts() == [post]` and `assert {:ok, %Post{} = post} = Blog.create_post(%{body: "some body", title: "some title"})`, then check fields.

Generators create no schema test; add one with validations. For `validate_length(:title, min: 2)`:

```elixir
changeset = Post.changeset(%Post{}, %{title: "I"})
assert %{title: ["should be at least 2 character(s)"]} = errors_on(changeset)
```

Use `use Hello.DataCase, async: true`; test validation rules at schema/context level, not every controller endpoint.

## Controller tests

HTML tests use `use HelloWeb.ConnCase`, `import Hello.BlogFixtures`, `@create_attrs`/`@update_attrs`/`@invalid_attrs`, and `describe` per action. Index: `get(conn, ~p"/posts")`; `assert html_response(conn, 200) =~ "Listing Posts"`.

- **Create success:** `post(conn, ~p"/posts", post: @create_attrs)`; `assert %{id: id} = redirected_params(conn)`; `redirected_to(conn) == ~p"/posts/#{id}"`; GET show and assert HTML contains `"Post #{id}"`. Invalid: post `@invalid_attrs`, `html_response(conn, 200) =~ "New Post"`. `update` is analogous; `new`/`edit`/`show` are simpler.
- **Delete:** `setup [:create_post]` runs a helper returning `%{post: post_fixture()}`. Delete; assert `redirected_to(conn) == ~p"/posts"`; then `assert_error_sent 404, fn -> get(conn, ~p"/posts/#{post}") end`. `assert_error_sent/2` verifies an exception with that HTTP status; Phoenix translates exceptions (e.g. `Ecto.NotFoundError` from `Blog.get_post!/1`) to 404. `assert_raise Ecto.NotFoundError` is an alternative, but generated tests prefer checking the browser-visible status.
- **Failure coverage:** the controller is the integration layer—test broad success/failure here; individual validation outcomes belong in context/schema tests.

### JSON controller tests

`mix phx.gen.json News Article articles title body`; follow final steps and migrate. Route `resources "/articles", ArticleController, except: [:new, :edit]` (no `new`/`edit`); contexts and schemas stay identical.

A JSON view module (`ArticleJSON`) uses regular map-returning functions (`index` -> `%{data: ...}`, `show` -> `%{data: data(article)}`); no `.heex` template, and `render` is a normal call. Index test: `get(conn, ~p"/api/articles")`; `assert json_response(conn, 200)["data"] == []`.

- **Create:** sets `:created` (201) and `"location"` via `put_resp_header`, then renders `:show`. Test `post(conn, ~p"/articles", article: @create_attrs)` (guide example); extract `%{"id" => id} = json_response(conn, 201)["data"]`, GET `~p"/api/articles/#{id}"`, check data's `"id"`, `"body"`, `"title"`.
- **Action fallback:** `with` returns `{:error, changeset}` on failure, which actions don't handle by default; `action_fallback HelloWeb.FallbackController` handles non-`%Plug.Conn{}` results. Generated `call/2` maps `{:error, %Ecto.Changeset{}}` to `put_status(:unprocessable_entity)` + `put_view(json: HelloWeb.ChangesetJSON)` + `render(:error, changeset: changeset)` (422), and `{:error, :not_found}` to 404 via error views. Invalid: `post(..., article: @invalid_attrs)` -> `json_response(conn, 422)["errors"] != %{}`.
- **Delete:** empty `:no_content` (204); assert `response(conn, 204)` (not JSON/HTML), then `assert_error_sent 404` on GET; setup via `[:create_article]` / `article_fixture()`.

## Fixtures and setup helpers

Generators create fixture modules (e.g. `test/support/fixtures/blog_fixtures.ex`) and inject functions. Import `Hello.BlogFixtures` for `post_fixture()` / `article_fixture()`, which persist valid records. Setup helpers return metadata (`%{post: post}`, `%{article: article}`).

## Channel tests

Channel tests integrate route, callbacks, PubSub, and transport. `mix phx.gen.channel Room` creates `lib/hello_web/channels/room_channel.ex`, `test/hello_web/channels/room_channel_test.exs`, and `test/support/channel_case.ex`. If no socket handler exists, it prompts to create `HelloWeb.UserSocket` and `assets/js/user_socket.js`; add the endpoint socket handler (e.g. `socket "/socket", HelloWeb.UserSocket, websocket: true, longpoll: false`) and import JS in `assets/js/app.js`. **Must add the channel route in `user_socket.ex` or the channel won't function.**

`ChannelCase` imports `Phoenix.ChannelTest` and `HelloWeb.ChannelCase`, sets `@endpoint HelloWeb.Endpoint`, and starts SQL Sandbox via `Hello.DataCase.setup_sandbox(tags)` (returns `:ok`); tests use `use HelloWeb.ChannelCase`. Setup:

```elixir
{:ok, _, socket} =
  HelloWeb.UserSocket
  |> socket("user_id", %{some: :assign})
  |> subscribe_and_join(HelloWeb.RoomChannel, "room:lobby")
%{socket: socket}
```

`socket/2` builds a `Phoenix.Socket`; `subscribe_and_join/3` emulates joining and subscribes the test process to the topic (clients must join before events).

- **Sync reply:** `ref = push(socket, "ping", %{"hello" => "there"})`; `assert_reply ref, :ok, %{"hello" => "there"}`. `push` triggers `handle_in/3`; keep `ref`. Use a sync reply when the client should receive the event only after server processing (e.g. DB save).
- **Broadcast:** `push(socket, "shout", %{"hello" => "all"})`; `assert_broadcast "shout", %{"hello" => "all"}`. `assert_broadcast/3` checks PubSub; use `assert_push/3` to check client receipt.
- **Async server push:** `broadcast_from` / `broadcast_from!` triggers `handle_out/3` (default pushes to client; bang raises on failure). Assert with `assert_push "broadcast", %{"some" => "data"}`.

See `Phoenix.ChannelTest` for more helpers.
