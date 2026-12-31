---
adapted-from:
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/request_lifecycle.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/plug.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/routing.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/cheatsheets/router.cheatmd"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/controllers.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/components.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/json_and_apis.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/directory_structure.md"
copyright: "Copyright (c) 2014 Chris McCord"
license: "MIT"
license-file: "LICENSE"
---

# Web Layer: Lifecycle, Plugs, Routing, Controllers, Components, JSON

## Request lifecycle

- Requests are verb + path; the router maps each pair to a controller/action. Controller actions are functions: `get "/hello", HelloController, :index` routes `GET /hello` to `HelloController.index/2`.
- Actions receive `(conn, params)`: `conn` is a `Plug.Conn` (host, path, port, query string, etc.); `params` keys are **always strings**. Pattern match (`%{"messenger" => messenger}`), bind all (`%{"messenger" => messenger} = params`), or use `_params`. Actions gather data, call the domain, and prepare assigns for `render(conn, :show, messenger: messenger)`.
- HTML views are modules named by controller root + format (`HelloWeb.HelloHTML`), using `use HelloWeb, :html`. Templates are function components defined inline (`def index(assigns) do ~H"""...""" end`) or embedded via `embed_templates "hello_html/*"`; filenames use `NAME.FORMAT.TEMPLATING_LANGUAGE` (e.g. `index.html.heex`). Both compile to the same `index/1` with no runtime/performance difference.
- `render` requires matching controller/view root names (`HelloController`/`HelloHTML`) and a view embedding the template directory (`controllers/hello_html/show.html.heex`). Controller, view, and template directory conventionally collocate under `controllers/`; directories may be renamed if `embed_templates` is updated.
- Flow: **endpoint** (`Phoenix.Endpoint`, `lib/hello_web/endpoint.ex`) handles common cross-request behavior; **router** (`Phoenix.Router`) dispatches verb/path pairs and scopes functionality (e.g. auth); **controller** (`Phoenix.Controller`) reads request data, calls the domain, and prepares presentation data; **view** converts data into a presentation named by content format.

## Plugs and pipelines

Plug is a spec for composable modules and web-server connection adapters; unlike middleware with separate request/response, it transforms one `%Plug.Conn{}`. Endpoints, routers, controllers, and pipelines are all plugs.

- **Function plug**: accepts `(conn, opts)`, returns `conn`; plugged by atom (`plug :introspect`).
- **Module plug**: `init/1` initializes options; `call/2` transforms the connection (receives `init/1` result as `opts`). In `HelloWeb.Plugs.Locale` (`import Plug.Conn`):

```elixir
def init(default), do: default
def call(%Plug.Conn{params: %{"locale" => loc}} = conn, _) when loc in ["en", "fr", "de"],
  do: assign(conn, :locale, loc)
def call(conn, default), do: assign(conn, :locale, default)
```

- `Plug.Conn.assign/3` stores values in `conn` for downstream plugs, actions, and templates (`@locale`); plug with options via `plug HelloWeb.Plugs.Locale, "en"`.
- **Endpoint plugs** run for every request before router dispatch. Defaults, in order:
  - `Plug.Static` — serves static assets before logging (static requests not logged).
  - `Phoenix.LiveDashboard.RequestLogger` — streams LiveDashboard request logs via query param/cookie.
  - `Plug.RequestId` — unique request ID.
  - `Plug.Telemetry` — request path, status code, and request time instrumentation.
  - `Plug.Parsers` — parses URL-encoded, multipart, and JSON bodies (Jason); body untouched if content type is unparseable.
  - `Plug.MethodOverride` — POST with valid `_method` becomes PUT/PATCH/DELETE; `Plug.Head` converts HEAD to GET.
  - `Plug.Session` — sets up session management; call `fetch_session/2` explicitly before using the session.
  - Finally `plug HelloWeb.Router` delegates onward.
- Development-only `if code_reloading?` adds live reloading (`Phoenix.LiveReloader.Socket`, `Phoenix.LiveReloader`: CSS updates without refresh), code reloading (`Phoenix.CodeReloader`), and `Phoenix.Ecto.CheckRepoStatus` (readable, actionable error if DB is stale).
- **Router pipelines**: `pipeline :browser do plug ... end`; `pipe_through` accepts multiple pipelines. When a route matches, all plugs in all associated pipelines run in order. Pipelines are plugs and can nest (`plug :browser`). Routes outside a scope have no pipeline; nested scopes run parent `pipe_through` plugs before nested ones. No matching route runs no pipeline and raises 404.
- **Controller plugs**: controllers accept `plug`; use `when action in [:index]` to run only for those actions.
- **Composition/halting**: flatten condition checks into plug chains (`plug :authenticate`, `plug :fetch_message`, `plug :authorize_message`). On failure, put flash, redirect, and call `halt(conn)` to stop subsequent plugs: `conn |> put_flash(:info, "...") |> redirect(to: ~p"/") |> halt()`.

## Routing

`lib/hello_web/router.ex` starts with `use HelloWeb, :router` (module prefix is application name + `Web`). Routers match requests to controller actions, wire channel handlers, and define route-scoped pipelines.

- Verb macros: `get`, `post`, `put`, `patch`, `delete`, `options`, `connect`, `trace`, `head`. Macros compile routes into an optimized case-statement pattern match and record metadata for `Phoenix.VerifiedRoutes`; macros are compile-time only. Inspect routes with `mix phx.routes`.
- Routes live in scopes with `pipe_through`, e.g. `scope "/", HelloWeb do pipe_through :browser; get "/", PageController, :home end`.
- `resources "/users", UserController` expands to eight routes: `GET /users`→`:index`, `GET /users/:id/edit`→`:edit`, `GET /users/new`→`:new`, `GET /users/:id`→`:show`, `POST /users`→`:create`, `PATCH /users/:id` and `PUT /users/:id`→`:update`, `DELETE /users/:id`→`:delete`. Filter with `only: [:index, :show]` or `except: [:delete]`; see `Phoenix.Router.resources/4` for more options.
- Nested resources: `resources "/users", UserController do resources "/posts", PostController end` yields `/users/:user_id/posts`→`:index`, `/users/:user_id/posts/:id/edit`, `/users/:user_id/posts/new`, `/users/:user_id/posts/:id`, etc.; actions receive `user_id` and `post_id`. Build paths with `~p"/users/#{user_id}/posts/#{post_id}"`. Structs interpolate directly (`~p"/users/#{user}/posts/#{post}"`) via `Phoenix.Param`, so routes survive switching IDs to slugs.

- `scope "/admin", HelloWeb.Admin do ... end` prefixes `/admin` and namespaces controllers under `HelloWeb.Admin` (`HelloWeb.Admin.ReviewController`); `pipe_through` applies pipelines. Multiple scopes can share a path if routes are distinct; duplicates warn `this clause cannot match because a previous clause at line ... always matches`. Scopes can nest arbitrarily but nesting can confuse, e.g. `scope "/api", HelloWeb.Api do pipe_through :api; scope "/v1", V1 do resources "/images", ImageController end end`.
- Default pipelines: `:browser` = `plug :accepts, ["html"]`, `:fetch_session`, `:fetch_live_flash` (merges LiveView flash with controller flash), `:put_root_layout, html: {HelloWeb.Layouts, :root}`, `:protect_from_forgery`, `:put_secure_browser_headers`. `:api` = `plug :accepts, ["json"]`.
- Custom pipelines: `pipeline :auth do plug HelloWeb.Authentication end`; attach via `pipe_through [:browser, :auth]`. Split routes into scopes by pipeline (e.g. public/auth/admin); pipelines are reusable and make auth requirements auditable.
- **Forward**: `forward "/jobs", BackgroundJob.Plug` sends all paths starting with `/jobs` to a module plug that may match subroutes (`/pending`, `/active`). Wrap in a scope with `pipe_through` so auth plugs run before the forwarded plug and can respond/halt. Do not forward to another Phoenix endpoint: plugs from both would run twice, which may cause errors.

### Verified routes

- `use HelloWeb, :verified_routes` enables `~p`; Phoenix projects import it throughout the web layer and tests.
- `~p` verifies paths against the router at compile time; mismatch emits a compiler warning (`no route path for HelloWeb.Router matches "/unknown/123"`).
- Use in templates (`<a href={~p"/comments"}>View Comments</a>`) and redirects (`redirect(conn, to: ~p"/comments/#{comment}")`).
- Query strings: inline `~p"/users/17?admin=true&active=false"` or keyword/map interpolation `~p"/users/17?#{[admin: true]}"`, `~p"/users/17?#{%{admin: true}}"`. Full URL `url(~p"/users")` uses configured host, port, proxy port, and SSL.
- Cheatsheet: single routes also accept `put`, `patch`, `options`, `delete`, `head`; nested resources yield `~p"/users/#{@user}/posts/#{@post}/edit"`; scoped nested routes prefix path and namespace (`~p"/api/v1/users/#{@user}/edit"`).

## Controllers

Controllers are intermediary modules/plugs. Actions are router-invoked functions matching route action names (Elixir naming rules). Conventions: `index` (list all), `show` (one by ID), `new` (create form), `create` (save new), `edit` (edit form by ID), `update` (save edited), `delete` (delete by ID). Controllers `use HelloWeb, :controller`, importing `Plug.Conn` (so `assign/3` is unqualified).

### Rendering and formats

- `text(conn, "...")` returns plain text; `json(conn, %{id: messenger})` encodes a map with Jason; `html/2` returns HTML.
- `render(conn, :show, messenger: messenger)` is preferred for HTML (views give performance/security benefits). Assigns may be keyword pairs, chained `assign/3` calls, or both; `render` also passes parameter values as assigns.
- Views are per format, named by controller root + format (`HelloHTML`, `HelloJSON`). `lib/hello_web.ex` sets `use Phoenix.Controller, formats: [:html, :json]`; override with `plug :put_view, html: HelloWeb.PageHTML, json: HelloWeb.PageJSON`. A view function takes assigns and returns format data, e.g. `PageJSON.home(_assigns)` returns `%{message: "this is some JSON"}`.
- Rendering both HTML and JSON requires both in `:accepts` (`plug :accepts, ["html", "json"]`); `_format` query param switches at runtime (`?_format=json`). Prefer separate pipelines (e.g. `:api`) for mixed formats.
- Direct response: `Plug.Conn.send_resp(conn, 201, "")`; set type via `conn |> put_resp_content_type("text/plain") |> send_resp(201, "")`. Without content type, some browsers (Safari) download the response.
- Other formats: `conn |> put_resp_content_type("text/xml") |> put_format(:xml) |> render(:home, content: some_xml_content)` with a `home.xml.eex` template (rendered by EEx) and `PageXML` view embedding it; valid MIME types come from the `MIME` library.
- Status: `put_status(conn, 202)` or `put_status(conn, :not_found)` (atom names from `Plug.Conn.Status.code/1`); must be valid.

### Redirects and flash

- `redirect(conn, to: ~p"/redirect_test")` issues a 302; verified paths are preferred. For security, `:to` only allows application-internal paths; use `redirect(conn, external: "https://elixir-lang.org/")` for fully-qualified/external URLs.
- `put_flash(conn, :error, "message")` stores a key/value in the `@flash` assign; read via `Phoenix.Flash.get(flash, key)`. New apps include `<.flash_group flash={@flash} />`. Flash survives redirects (commonly set before redirecting); `clear_flash(conn)` removes session-stored flash. Keys are not enforced; `:info` and `:error` are common and handled by default in templates.
- `ErrorHTML` and `ErrorJSON` in `controllers/` render general HTML/JSON errors.

## Components and HEEx

HTML rendering uses `phoenix_html` (`Phoenix.HTML`, imported by default in templates; safe HTML builders) and `phoenix_live_view` (HEEx, function components, JS commands, LiveView); Phoenix also supports JSON APIs, GraphQL, etc.

### Function components

A function component accepts an `assigns` map and returns a HEEx template:

```elixir
defmodule HelloWeb.HelloHTML do
  use HelloWeb, :html
  embed_templates "hello_html/*"

  attr :messenger, :string, required: true

  def greet(assigns) do
    ~H"""
    <h2>Hello World, from {@messenger}!</h2>
    """
  end
end
```

- Same-module components: `<.greet messenger={@messenger} />`; other modules need the module name (`<Layouts.app flash={@flash}>`, `<HelloWeb.HelloHTML.greet messenger="..." />`). `attr/3` declares attributes; required ones warn when omitted; optional ones accept `default: nil`. `use HelloWeb, :html` sets up imports/aliases available in templates; `Phoenix.Component` defines component APIs.
- `CoreComponents` (`components/core_components.ex`) are reusable components imported into all HTML views by `use HelloWeb, :html` and assumed by code generators. `CoreComponents` uses `use Phoenix.Component`, not `use HelloWeb, :html`, to avoid importing itself (deadlock).

### HEEx

- HTML + Embedded Elixir: `{...}` interpolates in bodies/attributes, `@name` accesses assigns, `~H"""..."""` defines HEEx. Block constructs use `<%= ... %>` (`if`/`else`, `for`); `:if={condition}` and `:for={item <- @items}` are attribute shorthands.
- Interpolated values are HTML-escaped: `{"<b>Bold?</b>"}` renders literal markup, preventing injection; `raw/1` bypasses escaping and needs extreme care.
- `class={@class}` handles `false` (removes attribute) and class lists; dynamic attribute lists/maps use `<div title="My div" {@many_attributes}>`. HEEx validates HTML structure/interpolation syntax and reports missing or misspelled closing tags.

### Layouts

- Root layout: `plug :put_root_layout, html: {HelloWeb.Layouts, :root}`, template `components/layouts/root.html.heex`; `{@inner_content}` in `<body>` injects rendered templates. Shared by controllers and LiveViews. Rich UI (menus/sidebars) lives in the `app` function component (`components/layouts.ex`), invoked as `<Layouts.app flash={@flash}>`; add layouts as functions (e.g. `Layouts.admin`).
- Previous versions used nested layouts via `:layouts` on `Phoenix.Controller` and `:layout` on `Phoenix.LiveView`; this is discouraged in new apps.

## JSON and APIs

Phoenix renders JSON via Jason and supports any format. `mix phx.gen.json Urls Url urls link:string title:string` scaffolds web JSON controller/view, `ChangesetJSON`, `FallbackController`, context, migration, tests, and fixtures. Add the resource to the `:api` scope and run `mix ecto.migrate`: `scope "/api", HelloWeb do pipe_through :api; resources "/urls", UrlController, except: [:new, :edit] end`. The `:api` pipeline enforces JSON content negotiation. `PUT` returns 200 with the updated resource; `DELETE` returns 204.

### Rendering JSON

Controllers call `render(conn, :index, urls: urls)` like HTML. JSON views collocate (`controllers/url_json.ex`); functions turn assigns into simple Elixir structures (wrapped in `data`), which Phoenix encodes with Jason:

```elixir
defmodule HelloWeb.UrlJSON do
  alias Hello.Urls.Url
  def index(%{urls: urls}), do: %{data: for(url <- urls, do: data(url))}
  def show(%{url: url}), do: %{data: data(url)}
  defp data(%Url{} = url), do: %{id: url.id, link: url.link, title: url.title}
end
```

### Reading request data

Plug parses path, query, and body parameters into `params`; all merge into one map, with same-name fields overridden by priority: **Path parameters > Body (any kind) > Query parameters**. With route `post "/:name"`, body `{"name": "name2"}`, and query `?name=name3`, path wins; without the path segment body wins; without a body query wins. Access individually via `conn.path_params`, `conn.body_params`, `conn.query_params`.

### Action fallback

If an action does not return a `%Plug.Conn{}` (e.g. `with` returns `{:error, reason}`), Phoenix calls the configured fallback plug with the original `conn` and result:

```elixir
defmodule HelloWeb.MyFallbackController do
  use Phoenix.Controller
  def call(conn, {:error, :not_found}), do: conn |> put_status(:not_found) |> put_view(json: HelloWeb.ErrorJSON) |> render(:"404")
  # {:error, :unauthorized} -> status 403, render(:"403")
end
```

Set `action_fallback HelloWeb.MyFallbackController` and omit per-action `else` error handling; this centralizes `put_status`/`put_view`/`render`. Generated `FallbackController` handles `{:error, %Ecto.Changeset{} = changeset}` with status `:unprocessable_entity` (422), `put_view(json: HelloWeb.ChangesetJSON)`, and `render(:error, changeset: changeset)`; `ChangesetJSON.error/1` returns `%{errors: Ecto.Changeset.traverse_errors(changeset, &translate_error/1)}`. Changesets cast/validate (`cast(attrs, [:link, :title])`, `validate_required([:link, :title])`); invalid POSTs return 422 with JSON validation errors.

### API-only applications

`mix phx.new` flags: `--no-assets` (= `--no-esbuild` + `--no-tailwind`), `--no-dashboard` (omit LiveDashboard), `--no-ecto`, `--no-esbuild` (omit esbuild deps/assets; not recommended except API-only because JS deps must be added/tracked manually), `--no-gettext`, `--no-html` (omit HTML views/scaffolding), `--no-live` (comment out LiveView socket setup in endpoint and `assets/js/app.js`; auto-disabled with `--no-html`), `--no-mailer` (omit Swoosh), `--no-tailwind` (omit Tailwind deps/assets; generated markup still includes Tailwind classes as reference). Example: `mix phx.new hello --no-assets --no-dashboard --no-ecto --no-gettext --no-html --no-mailer`. Telemetry, PubSub, and DNS Cluster remain and can be removed manually; one app may serve both a REST API and a full web app.

## Directory structure

`mix phx.new` top level: `_build`, `assets`, `config`, `deps`, `lib` (`hello`, `hello.ex`, `hello_web`, `hello_web.ex`), `priv`, `test`.

- `_build` / `deps` — Mix compilation artifacts / dependencies from `mix.exs` (`defp deps`); neither is committed; deleting forces a rebuild / re-download.
- `assets` — front-end source (JS/CSS), bundled with esbuild since Phoenix v1.6 via the `esbuild` package configured in `config/config.exs`; images/fonts and other static files go in `priv/static`. Dev watches `assets` and updates the browser. `mix phx.new` options can customize/omit assets (e.g. APIs); custom build tools work; Tailwind CSS is included by default but replaceable.
- `config` — `config/config.exs` is the entry point and imports `config/dev.exs`, `config/test.exs`, `config/prod.exs`; `config/runtime.exs` runs afterward and is the best place for secrets and dynamic configuration.
- `priv` — production resources outside source: DB scripts, translations, images, etc. Generated assets go in `priv/static/assets`; all of `priv/static` is served by `Plug.Static` configured in `endpoint.ex`.
- `test` — application tests, often mirroring `lib`.
- `lib/hello` — business domain/model: `application.ex` (`Hello.Application`; children start `HelloWeb.Telemetry`, `Hello.Repo`, `{Phoenix.PubSub, name: Hello.PubSub}`, `HelloWeb.Endpoint` in order and stop in reverse on shutdown); `mailer.ex` (`Hello.Mailer`, `use Swoosh.Mailer, otp_app: :hello`); `repo.ex` (`Hello.Repo`, `use Ecto.Repo, otp_app: :hello, adapter: Ecto.Adapters.Postgres`; default Postgres).
- `lib/hello_web` — web layer exposing the domain: `controllers/` (`page_controller.ex`, `page_html.ex`, `error_html.ex`, `error_json.ex`, `page_html/home.html.heex`); `components/` (`core_components.ex`, `layouts.ex`, `layouts/root.html.heex`); `endpoint.ex` (HTTP entry point to router); `router.ex` (dispatch); `telemetry.ex` (telemetry supervisor/metrics/monitoring); `gettext.ex` (i18n; optional).
