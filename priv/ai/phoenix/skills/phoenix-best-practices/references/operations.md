---
adapted-from:
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/asset_management.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/telemetry.md"
copyright: "Copyright (c) 2014 Chris McCord"
license: "MIT"
license-file: "LICENSE"
---

# Operations: Assets and Telemetry

`cfg` = `config/config.exs`; `dev_cfg` = `config/dev.exs`; `mix` = `mix.exs`.

## Assets

**Pipeline.** v1.7+: esbuild + tailwindcss (Elixir wrappers) for JS/CSS; no Node.js/external build tool. `assets/js/app.js` → `priv/static/assets/js/app.js` (dev watcher auto; prod `mix assets.deploy`). esbuild can handle CSS, but tailwind builds CSS by default; unprocessed assets → `priv/static`. `mix phx.digest` digests all `priv/static` assets (cache busting).

**Third-party JS:** (1) vendor + import `../vendor/topbar`; (2) `npm install topbar --prefix assets` (writes `package.json`/`package-lock.json` there), import `"topbar"`, add `"cmd --cd assets npm ci"` before tailwind/esbuild in `mix` `assets.build`/`assets.deploy` (`--minify`, `phx.digest` in deploy); (3) git dep `{:topbar, github: "buunguyen/topbar", app: false, compile: false}`, `mix deps.get`, import `"topbar"`—used for Heroicons (no vendoring, tracks versions, avoids npm). Git deps can't back Hex packages; other JS managers may need deployment changes (`mix phx.gen.release --docker` docs).

**Images/fonts/external.** esbuild validates/manages referenced files unless told otherwise; CSS `url(/images/bg.png)` (`priv/static/images/bg.png`) can fail `Could not resolve "/images/bg.png" (mark it as external to exclude it from the bundle)`. Mark `/images`, `/fonts` external (default since v1.6.1+ in `cfg`):

```elixir
args: ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
```

Update for other dirs; `mix phx.digest` still cache-busts them. Third-party fonts/images aren't processed/copied by default: add `--loader:.woff=copy --loader:.ttf=copy --loader:.eot=copy --loader:.woff2=copy`.

**esbuild plugins.** Default wrapper config disallows plugins; for plugins (e.g. SASS→CSS) replace the build with a custom script (Node.js in dev/prod). In `assets`: `npm install esbuild --save-dev`, `npm install ../deps/phoenix ../deps/phoenix_html ../deps/phoenix_live_view --save` (Yarn equivalents). `assets/build.js` handles `--watch`/`--deploy` (plain `node build.js` = dev/test/CI): esbuild options entry `js/app.js`, `bundle: true`, `target: "es2022"`, `outdir: "../priv/static/assets"`, external `*.css`/`fonts/*`/`images/*`, `nodePaths: ["../deps"]`, `loader`, `plugins`; `--deploy` → `minify: true`; `--watch` → `sourcemap: "inline"` + `esbuild.context(opts).then(ctx => ctx.watch())` (exit 1 on error); else `esbuild.build(opts)`. `dev_cfg`: replace `:esbuild` watcher with `node: ["build.js", "--watch", cd: Path.expand("../assets", __DIR__)]`. `mix` aliases: add `"cmd --cd assets npm install"` to `setup`; `"assets.deploy": ["cmd --cd assets node build.js --deploy", "phx.digest"]`. Remove esbuild config from `cfg` and dep from `mix`.

**Alternatives.**
- **JS tool:** remove esbuild (`cfg`/`dev_cfg` config, `assets.deploy` task + dep in `mix`, `mix deps.unlock esbuild`); follow tool's steps.
- **CSS:** default tailwind/plugins; remove tailwind likewise (both configs, `assets.deploy` task, dep, `mix deps.unlock tailwind`), optionally remove/delete `heroicons`; use esbuild plugin or other framework.
- **Icons:** Heroicons embed as CSS classes; Tailwind sends only used icons. Remix: use `{:remixicons, github: "Remix-Design/RemixIcon", sparse: "icons", tag: "v4.6.0", app: false, compile: false, depth: 1}` in `mix`; replace `assets/vendor/heroicons.js` with `remixicons.js` (Tailwind plugin over `../../deps/remixicons/icons`, `matchComponents({ri: ...})`, newlines stripped, returns `--ri-${name}: url('data:image/svg+xml;utf8,${content}')` with `-webkit-mask`/`mask: var(--ri-${name})`, `background-color: "currentColor"`, `vertical-align: "middle"`, `display: "inline-block"`, `theme("spacing.10")` width/height). Import in `assets/css/app.css`; in `lib/my_app_web/components/core_components.ex` match `icon` on `ri-` (`:name` required string, `:class` any default `"size-5"`), rendering `<i class={[@name, @class]} aria-hidden="true"></i>`. Other libraries adapt the plugin; some iconsets are Hex packages.

## Telemetry

`:telemetry` emits lifecycle events; handlers aggregate into metrics/reports. Events live by name in ETS with a handler; execution invokes it. Phoenix's supervisor declares events/metric types via `Telemetry.Metrics`; reporters aggregate/report.

**Supervisor.** v1.5+ apps generate `MyAppWeb.Telemetry` (manages Telemetry processes; `metrics/0` → `Telemetry.Metrics`; starts `:telemetry_poller` by default, whose dep yields VM events on an interval). Older apps add `{:telemetry_metrics, "~> 1.0"}`, `{:telemetry_poller, "~> 1.0"}`; create `lib/my_app_web/telemetry.ex` (`use Supervisor`, `import Telemetry.Metrics`) with child `{:telemetry_poller, measurements: periodic_measurements(), period: 10_000}` (`strategy: :one_for_one`). `metrics/0` returns `summary`s for `phoenix.endpoint.stop.duration` (`unit: {:native, :millisecond}`), `phoenix.router_dispatch.stop.duration` (`tags: [:route]`, same unit), `vm.memory.total` (`{:byte, :kilobyte}`), `vm.total_run_queue_lengths.total/cpu/io`. `periodic_measurements/0` entries `{module, function, args}` must call `:telemetry.execute/3` for a defined metric (e.g. `{MyApp, :count_users, []}`). Replace `MyApp`; add to main supervision tree (`lib/my_app/application.ex`).

**Events.** `name`: string (`"my_app.worker.stop"`) or atom list; `measurements`: atom→number map; `metadata`: map for tags. Phoenix `[:phoenix, :endpoint, :stop]` (`Plug.Telemetry`, default endpoint plug, on response): `%{duration: native_time}`, metadata `%{conn: Plug.Conn.t}`; `:telemetry.execute([:phoenix, :endpoint, :stop], %{duration: duration}, %{conn: conn})`. Full list: `Phoenix.Logger` "Instrumentation". Ecto `[:ecto, :repo, :init]` (`Ecto.Repo`): `%{system_time: native_time}`, metadata `%{repo: Ecto.Repo, opts: Keyword.t()}`; `:telemetry.execute([:ecto, :repo, :init], %{system_time: System.system_time()}, %{repo: repo, opts: opts})`. Adapters emit `[:my_app, :repo, :query]` etc., e.g. `summary("my_app.repo.query.query_time", unit: {:native, :millisecond})` (max/mean/percentiles), `distribution("my_app.repo.query.queue_time", unit: {:native, :millisecond})` (queue time); see `Ecto.Repo` docs.

**Metrics/reporters.** Metrics aggregate named events over time. `Telemetry.Metrics` has five metric type functions (`counter/2`, `summary/2`, `distribution/2`, ...); it only defines, reporters aggregate/report. E.g. `counter("phoenix.endpoint.stop.duration")` counts requests, `distribution("phoenix.endpoint.stop.duration")` buckets durations, `summary("phoenix.endpoint.stop.duration", unit: {:native, :millisecond})` listens on that event. Reporters: `Phoenix.LiveDashboard` (charts); `Telemetry.Metrics.ConsoleReporter` prints events/metrics (child `{Telemetry.Metrics.ConsoleReporter, metrics: metrics()}`); StatsD/Prometheus etc. ("telemetry_metrics" on hex.pm).

**Tags/labels.** `[:phoenix, :router_dispatch, :stop]` (`Phoenix.Router`, after matched-route dispatch): `%{duration: native_time}`, metadata `%{conn: Plug.Conn.t, route: binary, plug: module, plug_opts: term, path_params: map, pipe_through: [atom]}`. Metric types accept `:tags` (grouping metadata keys; backends differ), `:tag_values` (per-event transform—keep fast at high rates); see `Telemetry.Metrics` docs. Example: `summary("phoenix.router_dispatch.stop.duration", tags: [:method, :route], tag_values: &get_and_put_http_method/1, unit: {:native, :millisecond})` with `defp get_and_put_http_method(%{conn: %{method: method}} = metadata), do: Map.put(metadata, :method, method)`. Labels: `summary("phoenix.live_view.mount.stop.duration", unit: {:native, :millisecond}, tags: [:view, :connected?], tag_values: &live_view_metric_tag_values/1)` lifts `metadata.socket.view` and `Phoenix.LiveView.connected?(metadata.socket)`; `inspect/1` on view drops `Elixir.`, mapping `connected?` to `"Connected"`/`"Disconnected"` turns `"Elixir.Phoenix.LiveDashboard.MetricsLive true"` into `"Phoenix.LiveDashboard.MetricsLive Connected"`. Keep fast (per event).

**Periodic measurements.** `:telemetry_poller` custom measurements (process info/app values): `periodic_measurements/0` entries `{MyApp, :measure_users, []}`, `{:process_info, event: [:my_app, :my_server], name: MyApp.MyServer, keys: [:message_queue_len, :memory]}`. `MyApp.measure_users/0` calls `:telemetry.execute([:my_app, :users], %{total: MyApp.users_count()}, %{})`. Metrics: `last_value("my_app.users.total")`, `last_value("my_app.my_server.memory", unit: :byte)`, `last_value("my_app.my_server.message_queue_len")`, `summary("my_app.my_server.call.stop.duration")`, `counter("my_app.my_server.call.exception")`.

**Custom events.** Use `:telemetry` directly. GenServer `MyApp.MyServer` (`lib/my_app/my_server.ex`), prefix `[:my_app, :my_server, :call]`, `call!/0` emits `:start` (before function, always; `%{system_time: system_time}`, `%{}`), `:stop` (after success; `%{duration: native_time}`, `%{}`), `:exception` (after throw/raise; `%{duration: native_time}`, `%{kind: kind, reason: reason, stacktrace: stacktrace}`). Span: `start_time = System.monotonic_time()`; emit `:start` (`%{system_time: System.system_time()}`); `catch kind, reason` → `stacktrace = System.stacktrace()`, emit `:exception` with `duration = System.monotonic_time() - start_time`, then `:erlang.raise(kind, reason, stacktrace)`; `else result` → emit `:stop` with duration, return result. Add `{MyApp.MyServer, fn -> "Hello, world!" end}` to supervision tree. ConsoleReporter prints event `my_app.my_server.call.stop`, `%{duration: 4000}`, `%{}`, summary `0.004 millisecond`.

Libraries emitting Telemetry events: Absinthe, Ash, Broadway, Ecto, Oban, Phoenix, Plug, Tesla.
