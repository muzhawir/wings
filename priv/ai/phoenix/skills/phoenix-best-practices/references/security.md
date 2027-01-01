---
adapted-from:
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/security.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/authn_authz/authn_authz.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/authn_authz/mix_phx_gen_auth.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/authn_authz/scopes.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/authn_authz/api_authentication.md"
copyright: "Copyright (c) 2014 Chris McCord"
license: "MIT"
license-file: "LICENSE"
---

# Security

## RCE

Never pass untrusted input to `Code.eval_string/3`, `Code.eval_file/2`, `Code.eval_quoted/3`, EEx `eval_string/3`/`eval_file/3`, `:os.cmd/2`, `System.cmd/3`, or `System.shell/2`.

`binary_to_term/2`: `[:safe]` blocks new atoms/non-GC'd atoms/remote references (DoS), **not executable terms**. Use `Plug.Crypto.non_executable_binary_to_term(input, [:safe])`; even it permits injected `{module, function, args}` tuples anywhere in decoded data (including structs) calling custom code. Sign/encrypt `term_to_binary/2` payloads to untrusted actors and verify receipt.

## SQL injection

Ecto queries are safe (`from f in Fruit, where: f.quantity >= ^min_q and f.secret == false`). `fragment/1` forbids first-arg interpolation (`^` → compile-time `Ecto.Query.CompileError`); parameterize (`fragment("... >= ?", ^min_q)`) after converting input. Parameterized raw SQL (`Ecto.Adapters.SQL.query(Repo, q, [val])`, `$1`) is safe; interpolating `#{val}` into `query/2` without params is vulnerable.

## SSRF

SSRF: user-built outbound HTTP URLs expose internal services (AWS metadata `169.254.169.254/iam/security-credentials`, PostgreSQL, MySQL, Redis, Elasticsearch, micro-services). Needs user-controlled URLs and a reachable vulnerable server; IMDSv2 does not prevent it. Base URLs are not a boundary: Req `base_url:`/Tesla `BaseUrl` are overridden by absolute URLs. Avoid user-driven requests; consider internal services.

## CORS

Allow only trusted origins (`plug CORSPlug, origin: ["https://app.example.com"]`). Broad policies like `origin: ~r/^http.*/` let malicious sites read sensitive data for logged-in users.

## Broken access control

Authorize from `conn.assigns.current_user`, never params (looking up `params["user_email"]` allows impersonation); standard wrapper: `apply(__MODULE__, action_name(conn), [conn, conn.params, conn.assigns.current_user])`. Ecto casts only `cast/3` fields—never cast `:is_admin` from public signup.

## XSS

Phoenix escapes output (`<%= "<hello>" %>` → `&lt;hello&gt;`); `raw/1` bypasses this—never pass user input. Other vectors: `html(conn, "... #{i} ...")`; `put_resp_content_type("text/html")` with interpolated `send_resp`; serving uploads with attacker-controlled `content_type` (uploaded HTML executes JS); restrict uploads to safe content types.

## CSRF

Forms embed a random hidden `_csrf_token`; `:protect_from_forgery` (default `:browser` pipeline) validates it—keep enabled (SameSite helps but is not the baseline). **Action re-use CSRF:** never change state on GET (GETs cannot carry CSRF tokens); exposing a state-changing action on both `get` and `post` lets crafted links (e.g. `?user[bio]=Hacked`) bypass CSRF. State changes require POST + CSRF protection.

# Authentication and authorization

Authentication verifies identity; authorization grants/denies access by identity/permissions. `mix phx.gen.auth` scaffolds both; Ueberauth can complement/replace.

# mix phx.gen.auth

Generates auth: email-confirmed registration; magic-link login; opt-in password auth; sudo mode (recent identity confirmation before sensitive actions). Prompts for LiveView (`Y`, default) or controller-only (`n`); both create identical contexts/schemas/tables/routes.

Commit first. `mix phx.gen.auth Accounts User users` (context, schema, plural table) creates `Accounts` with `User`/`UserToken`; run `mix deps.get`, `mix ecto.migrate`, `mix test`, `mix phx.server`. Modifiable but **never updated**; port later changes yourself (security/important ones marked in `CHANGELOG.md`/upgrade notes).

## Generated code

`MyAppWeb.UserAuth` plugs: `fetch_current_scope_for_user` (current user → `:current_scope`); `require_authenticated_user` (after it); `redirect_if_user_is_authenticated` (controller-only); `require_sudo_mode` (recent auth for sensitive actions). LiveView auth also has `:on_mount` hooks.

**Scope:** `lib/my_app/accounts/scope.ex` defines `defstruct user: nil` and `for_user/1` (`%__MODULE__{user: user}` for `User`, `nil` for `nil`). Stored in assigns for controllers/LiveViews; can hold teams/organizations, permissions, metadata (IP). Generators pass it to context functions so data is scoped to the current identity—essential for ownership.

**Password hashing:** `bcrypt` (Unix) / `pbkdf2` (Windows) via Comeonin; `--hashing-lib` also supports `argon2` (most robust, CPU/memory-intensive; may need larger instances).

**Notifiers/tests:** no SMS/email delivery—code logs to terminal; integrate yourself. `mix phx.new` uses Swoosh (`/dev/mailbox` in dev). Tests run concurrently where supported (PostgreSQL). Other options: custom namespace, binary IDs, defaults, tables (see generator docs).

## Security

- **Sessions:** tokens are stored separately (active session counts trackable/exposable). Password changes (reset/direct) delete all tokens; re-login required everywhere.
- **Enumeration:** not prevented—registration reveals existing emails; sensitive apps need custom workflows balancing security/UX. **Timing:** new-account work (DB writes, emails) differs measurably from existing accounts; applies to all endpoints sending email/in-app notifications (registration, login, etc.).
- **Confirmation/pre-stuffing:** accounts are confirmed (usually email); unconfirmed users cannot use the app. See "Mixing magic link and password registration" docs before changing.
- **Case:** email lookup is case-insensitive—MySQL/MSSQL default, SQLite3 `COLLATE NOCASE`, PostgreSQL `citext` (generator); if separate, install `postgres-contrib`.
- **Migrating from v1.7 (magic links/sudo mode):** optional; scope recommended (`SteffenDE/phoenix_gen_auth_magic_link` #1 LiveView, #2 controller). Password registration removed. Do **not** edit existing migrations; set `hashed_password` `null: true`; after removing password features, set it to `nil` for all **unconfirmed** accounts to avoid credential stuffing. Deploy in low-traffic periods, ideally when no just-registered user's password would be nullified; otherwise add magic links atop existing auth (`srcrip/phoenix-magic-links`).

# Scopes

A scope holds request/session context: current user, organization/company, permissions, metadata (IP). CRUD must be scoped to the current identity/team/organization (OWASP broken access control); `gen.html`/`gen.json`/`gen.live` use configured scopes, selectable per run.

## Generated scope and integration

`mix phx.gen.auth` generates the scope (same for `--live`/`--no-live`), default if none exists (`config :my_app, :scopes, user: [default: true, ...]`). `fetch_current_scope_for_user` in `:browser` resolves session `user_token` via `Accounts.get_user_by_session_token/1` to `:current_scope`; LiveViews use `mount_current_scope` `:on_mount` (`assign_new`, reading `session["user_token"]`).

Generators create scoped resources and pass `socket.assigns.current_scope`/`conn.assigns.current_scope` as first context arg; filters use it (e.g. `where: post.user_id == ^scope.user.id`). LiveViews need an authenticated `live_session` (e.g. `require_authenticated_user`, `on_mount: [{MyAppWeb.UserAuth, :ensure_authenticated}]`). Router `scope` and `current_scope` act at distinct layers. Scoped PubSub only processes current-scope messages.

## Scope config

`config :my_app, :scopes` lists named scopes (`user: [...]`):

- `default` — at most one; used by `gen.schema`/`context`/`live`/`html`/`json`.
- `module` — struct module (first context arg); `assign_key` — conn/socket assign (e.g. `:current_scope`).
- `access_path` — keys to identifying field; generators emit `where: schema_key == ^scope.user.id`.
- `route_prefix` / `route_access_path` (optional) — path template (`/organizations/:org` → `/organizations/:org/posts`; param becomes scope access value in templates/LiveViews) and route-value keys (e.g. slug; default `Enum.drop(access_path, -1)` or `access_path`; must implement `Phoenix.Param`).
- `schema_key` — FK to scope; new scoped schemas get this field typed `schema_type` → `schema_table`.
- `schema_type`/`schema_table` — FK type (`:id`/`:binary_id`; optional `schema_migration_type` overrides DB column type) and referenced table.
- `test_data_fixture`/`test_setup_helper` — context fixture (`NAME_scope_fixture/0` returning a unique scope) and ExUnit `setup` for LiveView/controller tests, imported there (usually via `ConnCase`).

## Manual/augmented scopes

Manual scope (e.g. session): struct `id: nil`, `for_id/1`; `:browser` `assign_scope` plug reads session `:scope_id` or creates one (`System.unique_integer()`), stores via `put_session`, assigns `:current_scope`. Fixture + `ConnCase` helper use `init_test_session/2`/`put_session/3`. `schema_table: nil` means no FK—a `bigint` column holds the scope id. Cross-session access raises `Ecto.NoResultsError` → 404 unless `debug_errors` on.

Organizations: extend scope (`organization: nil`, `put_organization/2`); slugged `Organization` (`many_to_many :users`, `@derive {Phoenix.Param, key: :slug}`). Router plug reads `conn.params["org"]`, fetches via current-scope-filtered `get_organization_by_slug!/2`, reassigns `:current_scope`; LiveView needs `:on_mount` for `%{"org" => slug}` in `live_session`. `Ecto.NoResultsError` → 404 (or flash/redirect). Config: `access_path: [:organization, :id]`, `route_prefix: "/organizations/:org"`, `route_access_path: [:organization, :slug]`, `schema_key: :org_id`, `schema_table: :organizations`, fixture/setup helpers; generate with `--scope organization`. Separate modules isolate user-facing vs admin scopes; `Scope.for/1` helpers (IDs/emails/slugs) + `.iex.exs` alias simplify calls.

# API authentication

Extends `mix phx.gen.auth` (assumes `Accounts User users`), reusing the token table. `create_user_api_token/1` uses `UserToken.build_email_token(user, "api-token")` + `Repo.insert!` to return the encoded token; `fetch_user_by_api_token/1` uses `UserToken.verify_api_token_query(token)` + `Repo.one/1` for `{:ok, user}`/`:error`. Tokens cannot be recovered from DB; as email tokens they expire on email change. `fetch_*` (not `get_*`) returns tuples for API status codes.

Add `@api_token_validity_in_days 365` to `user_token.ex` (tune to sensitivity) and `verify_api_token_query/1`: `Base.url_decode64(token, padding: false)` → `:crypto.hash(@hash_algorithm, decoded_token)` → query `by_token_and_context_query(hashed, "api-token")` joined to `:user` where `token.inserted_at > ago(^@api_token_validity_in_days, "day")` and `token.sent_to == user.email`, selecting user; return `{:ok, query}` or `:error`.

Add to `lib/my_app_web/user_auth.ex`:

```elixir
def fetch_current_scope_for_api_user(conn, _opts) do
  with [<<bearer::binary-size(6), " ", token::binary>>] <- get_req_header(conn, "authorization"),
       true <- String.downcase(bearer) == "bearer",
       {:ok, user} <- Accounts.fetch_user_by_api_token(token),
       do: assign(conn, :current_scope, Scope.for_user(user)),
       else: (_ -> conn |> send_resp(:unauthorized, "No access for you") |> halt())
end
```

Needs `Authorization: Bearer <token>` (else 401); add to `:api` pipeline after `plug :accepts, ["json"]`. JS client: return `Accounts.create_user_api_token/1` JSON from `UserSessionController`. Third-party users: create tokens, show once, store safely, send via `Authorization`.
