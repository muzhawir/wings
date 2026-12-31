---
adapted-from:
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/data_modelling/contexts.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/data_modelling/your_first_context.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/data_modelling/in_context_relationships.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/data_modelling/cross_context_boundaries.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/data_modelling/more_examples.md"
    - "https://github.com/phoenixframework/phoenix/blob/v1.8.19/guides/data_modelling/faq.md"
copyright: "Copyright (c) 2014 Chris McCord"
license: "MIT"
license-file: "LICENSE"
---

# Contexts and Data Modelling

## What contexts are

A Phoenix project is an Elixir application with a web interface. **Contexts** are plain modules encapsulating data access and validation via `Ecto` or an HTTP client such as `Req`. They group related schemas behind intent-named functions hiding query/storage details. Controllers, LiveViews, and templates call contexts, so business/storage logic stays out of the web layer: storage changes need no controller changes, and contexts are reusable from channels, tasks, and background processes.

`mix phx.gen.html`, `phx.gen.json`, `phx.gen.live`, and `phx.gen.context` scaffold contexts. `mix phx.gen.live Post posts title body:text` emits `MyApp.Posts.Post` at `lib/my_app/posts/post.ex` and context `MyApp.Posts` centralizing post DB access. Pass an existing context first (`mix phx.gen.live Posts Comment comments post_id:references:posts body:text`) to colocate related schemas. `mix phx.gen.auth Accounts User users` requires an explicit context name because accounts have a clear boundary. Contexts live in `lib/my_app`, web code in `lib/my_app_web`; generators also add tests and fixtures.

## Naming and placement

- Context names are optional in resource generators; default to the plural resource name. Use it when uncertain; related resources (categories, galleries) can join later.
- Use clear, obvious names, not clever ones; rename/move later by renaming modules/files and callers.
- Unsure whether resources share a context? **Prefer separate contexts and refactor later**; otherwise contexts become large loosely related piles. Relation does not imply same context—most resources connect, creating one giant context.
- Generating into an existing context reports function/file count and confirms; proceed only if closely related.
- Generated functions (`list_products/0`, `create_product/1`, ...) are starting points; add purpose-built intent-named functions.

## Context API, schemas, and changesets

Context `Hello.Catalog` is the public API, e.g. `list_products/0` (`Repo.all(Product)`), `create_product/1` (`%Product{} |> Product.changeset(attrs) |> Repo.insert()`). Schema `Hello.Catalog.Product` uses `Ecto.Schema`; `changeset/2` is usually `@doc false`—callable but **not public context API**; callers go through the context. `create_product/1` returns `{:ok, %Product{}}` or `{:error, %Ecto.Changeset{}}`; `change_product/2` returns a form changeset. Controllers render changesets for inline errors and handle ok/error with flash/redirect or rerender.

### Migration and schema rules

Keep integrity in the database, not ad-hoc application cleanup:

- Money: `:decimal, precision: 15, scale: 6, null: false` (prices, totals, point-in-time prices).
- Counters: explicit defaults (`default: 0, null: false`).
- Parent FKs: `references(..., on_delete: :delete_all)` so deleting a product/cart/order prunes dependents in the DB without context coupling.
- Join tables: `table(:product_categories, primary_key: false)` with `product_id`/`category_id` references, `on_delete: :delete_all`.
- Index FKs; a composite index covers its leftmost column, so omit redundant single-column indexes (e.g. `category_id`)—they add write overhead. Enforce uniqueness with `unique_index` (e.g. `[:category_id, :product_id]`, `[:cart_id, :product_id]`).
- Edit migrations and run `mix ecto.migrate`.

### Atomic operations

Avoid read-modify-write counters: concurrent readers both write 14 from 13, and callers learn internals. Expose an intent-named atomic function (e.g. `inc_page_views/1`): select `[:views]` by ID via `Repo.update_all(inc: [views: 1])`, match `{1, [%Product{views: views}]}`, return the struct updated via `put_in(product.views, views)`. `Repo.update_all` is atomic and returns count plus selected values; controllers pipe `get_product!` into it.

## In-context relationships

Use `mix phx.gen.context Catalog Category categories title:string:unique --no-scope` (no web files; injects `create_category/1`, `list_categories/0`, ...). Plan for growth vs hardcoding one-to-one.

Generate the join migration via `mix ecto.gen.migration create_product_categories` (join-table rules above). Schema: `many_to_many :categories, Category, join_through: "product_categories", on_replace: :delete`; `on_replace: :delete` deletes join rows when associations are replaced.

- `get_product!/1` preloads categories so `product.categories` works in controllers/templates.
- create/update call `change_product/2`: preloads `:categories`, looks up `attrs["category_ids"]`, calls `Ecto.Changeset.put_assoc(:categories, categories)`.
- `list_categories_by_id(nil)` returns `[]`; else `where: c.id in ^category_ids`.
- Form input `<.input field={f[:category_ids]} type="select" multiple options={...} />`; options mark `selected: cat.id in existing_ids`, deriving IDs via `Ecto.Changeset.get_change(:categories, [])` mapped to `.data.id`.

Seed with `create_category/1` in `priv/repo/seeds.exs`; DB constraints prune join rows on deletion.

## Cross-context boundaries

Catalog exhibition and carting are distinct → separate `ShoppingCart` context. Cart needs: add products from product page; store **point-in-time** price when carted (to detect later price changes); store/update quantities; calculate/display totals. Resources: `Cart` and `CartItem`.

### Authentication, scopes, ownership

Generate auth with `mix phx.gen.auth Accounts User users`. Auth identifies the user by email, not ownership; **authorization via scopes** ties resources to users. `Accounts.Scope` has `user: nil`, `for_user(%User{})` returning `%__MODULE__{user: user}`, `for_user(nil)` returning `nil`; auth sets `current_scope`.

Scoped generators add `user_id` and scope queries: `mix phx.gen.context ShoppingCart Cart carts`, then `mix phx.gen.context ShoppingCart CartItem cart_items cart_id:references:carts product_id:references:products price_when_carted:decimal quantity:integer --no-scope` (unscoped because its `Cart` is scoped). Auth user scope is default in `config/config.exs`; use `--scope` for multiple scopes. `Cart.changeset(attrs, scope)` includes scoping.

### Cross-context data access

`ShoppingCart` has a hard data dependency on `Catalog`. Two valid options: expose `Catalog` APIs and stitch product data, or join in the database. Tradeoffs depend on app size; joining for a hard dependency suits many apps and is used here. Couple boundaries minimally:

- `Cart`: `belongs_to :user, Hello.Accounts.User`; `has_many :items, Hello.ShoppingCart.CartItem`.
- `CartItem`: `belongs_to :cart, Hello.ShoppingCart.Cart`; `belongs_to :product, Hello.Catalog.Product`.
- Exclude `price_when_carted` from cast attributes so user-supplied prices are discarded.
- `validate_number(:quantity, greater_than_or_equal_to: 0, less_than: 100)`.

### Cart functions and web layer

Add `:fetch_current_cart` to browser pipeline after `:fetch_current_scope_for_user`: no-op without scope; else find/create user's cart and assign `:cart`. Cart routes use `pipe_through [:browser, :require_authenticated_user]` (plugs in `user_auth.ex`; it redirects guests): `resources "/cart_items", CartItemController, only: [:create, :delete]`, `get "/cart", CartController, :show`, `put "/cart", CartController, :update`. Controllers call intent-named functions (`add_item_to_cart/3`, ...); links/buttons POST via `method="post"`.

- `get_cart/1`: `Repo.one` with `where: c.user_id == ^scope.user.id`, joins items and item product, `order_by: [asc: i.inserted_at]`, `preload: [items: {i, product: p}]`. `create_cart/2` returns `{:ok, get_cart(scope)}`.
- Cart mutations assert `true = cart.user_id == scope.user.id`.
- `add_item_to_cart/3` fetches product via `Catalog.get_product!/1` (contexts may call other contexts; product arg also valid). Build `%CartItem{quantity: 1, price_when_carted: product.price}`, `put_assoc` cart/product, insert with `on_conflict: [inc: [quantity: 1]], conflict_target: [:cart_id, :product_id]`.
- `remove_item_from_cart/3` uses `Repo.delete_all` by cart and product IDs, returning `{:ok, get_cart(scope)}`.
- `update_cart/3` casts nested items via `Ecto.Changeset.cast_assoc(:items, with: &CartItem.changeset/2)`. `<.inputs_for field={f[:items]}>` hidden IDs let `cast_assoc` map existing items. In `Repo.transact/2`, update cart then delete items with `quantity == 0`; return `{:ok, cart}` or an error to roll back. On success broadcast for LiveViews.
- Totals use `Decimal`: `total_item_price/1` = `Decimal.mult(item.product.price, item.quantity)`; `total_cart_price/1` reduces with `Decimal.add` from `0`; display `Decimal.round(val, 2)` plus `$`.
- Cart show renders `change_cart(scope, cart)`; failures flash/redirect.

## Orders: a third context

Checkout differs from carting: orders have different data/rules (back-ordered items can be carted, but an order with no inventory must not complete) and capture **price at payment transaction time** because prices change later. Generate `mix phx.gen.context Orders Order orders total_price:decimal`, then `mix phx.gen.context Orders LineItem order_line_items price:decimal quantity:integer order_id:references:orders product_id:references:products --no-scope`. Money columns need `precision: 15, scale: 6, null: false`.

- `Order`: `belongs_to :user, Hello.Accounts.User`; `has_many :line_items, Hello.Orders.LineItem`; `has_many :products, through: [:line_items, :product]`.
- `LineItem`: `belongs_to :order, Hello.Orders.Order`; `belongs_to :product, Hello.Catalog.Product`.

`get_order!/2` takes `%Scope{}` and ID, uses `Repo.get_by!(id: id, user_id: scope.user.id)` for owner-only auth, and preloads `[line_items: [:product]]`. Show renders user, title, quantity, charged price, total.

### Completing an order

Name the operation for its domain meaning, e.g. `complete_order/2`, not `create_order`: completion may move money or ship goods. The controller calls `Orders.complete_order(conn.assigns.current_scope, conn.assigns.cart)` and flashes/redirects on success/failure. Contexts naturally accept other contexts' data (cart, current user/project).

1. Verify `true = cart.user_id == scope.user.id`.
2. Map cart items to maps: `product_id: item.product_id`, `price: item.product.price` (transaction-time price), `quantity: item.quantity`.
3. Build a bare changeset: `Ecto.Changeset.change(%Order{}, %{user_id: scope.user.id, total_price: ShoppingCart.total_cart_price(cart), line_items: line_items})`.
4. In `Repo.transact/2`, insert the order then call `ShoppingCart.prune_cart_items(scope, cart)`. The transaction fun returns `{:ok, result}` or an error (halts/rolls back); operations run sequentially. Pruning uses `Repo.delete_all(from i in CartItem, where: i.cart_id == ^cart.id)` and returns `{:ok, get_cart(scope)}`.
5. On success broadcast `{:created, order}` and return `{:ok, order}`; else `{:error, reason}`.

Separating `CartItem` and `LineItem` keeps historical sold prices independent of future catalog prices and leaves room for payments, price-change detection, and fulfillment.

## FAQ rules and caveats

- **Generators:** use when Phoenix defaults fit, but decide whether each new schema/table/fields belongs to an existing or new context; they encourage grouping related functionality. If naming is hard, use the plural resource name.
- **Inside contexts:** private modules such as `ProductChangesets` or `ProductQueries` are an internal choice that does not affect the public contract. The context is your public surface area, not all your code; internal style may vary by team/context. Focus on context definitions and interactions with other contexts and the web layer.
- **Returning Ecto structures:** changesets are source-independent structures for changes, validations, and errors, so returning `%Ecto.Changeset{}` at the context/web boundary is appropriate. Phoenix is not hardcoded to Ecto (`phoenix_ecto` implements `Phoenix.Param`/`Phoenix.HTML.FormData` for Ecto); implement them for custom structs.
