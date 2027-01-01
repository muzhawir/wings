---
adapted-from:
    - "https://elixir.hexdocs.pm/macro-anti-patterns.md"
copyright: "Copyright 2021 The Elixir Team"
license: "Apache-2.0"
license-file: "LICENSE"
---

# Meta-programming anti-patterns

Potential anti-patterns in meta-programming.

## Compile-time dependencies

**Problem.** Macros run at compile time, so using a macro creates a compile-time dependency on the module that defines
it. Arguments passed to a macro in a module body can also become compile-time dependencies, creating graphs where
changing one file recompiles many files.

**Example.** `use Plug.Builder` followed by `plug MyApp.Authentication`; the `plug` macro stores the module in an
attribute and `__before_compile__` generates a call to it. Though `MyApp.Authentication` is only invoked at runtime, it
is a compile-time dependency of `MyApp`.

**Refactoring.** When a macro argument is only used inside a generated function, expand literals as if in that
function context:

```elixir
defmacro plug(mod) do
  mod = Macro.expand_literals(mod, %{__CALLER__ | function: {:call, 2}})
  quote do
    @plugs unquote(mod)
  end
end
```

Now `MyApp.Authentication` is only a runtime dependency. Do this only when the macro does not invoke functions, access
structs, or read other metadata of the module at compile time; interacting with the module outside a function
definition is still a compile-time dependency, and sometimes unavoidable. Use `mix xref trace path/to/file.ex` to list
compile-time, runtime, and export dependencies.

## Large code generation

**Problem.** A macro that generates much code per invocation makes compilation slow and compiled artifacts large, as
Elixir expands, compiles, and executes code multiple times.

**Example.** A `get/2` router macro that generates validation and attribute code for each of hundreds of routes.

**Refactoring.** Keep the `quote/1` small and delegate work to a function called at runtime/compile time:
`Routes.__define__(__MODULE__, unquote(route), unquote(handler))`, moving validation and attribute storage into
`__define__/3`. The macro expands one call instead of the whole block.

## Unnecessary macros

**Problem.** Macros are harder to implement and reason about than functions. Using a macro where a function or existing
Elixir structure solves the problem makes code more complex and less maintainable.

**Example.** `defmacro sum(v1, v2)` expanding to `unquote(v1) + unquote(v2)`, requiring `require MyMath` at call sites.

**Refactoring.** Use a named function `def sum(v1, v2), do: v1 + v2`; no `require` is needed.

## `use` instead of `import`

**Problem.** `import/1` and `alias/1` have lexical scope and only make another module's functions available. `use/1`
injects arbitrary code into the caller and can propagate dependencies. Readers must know the internals of the used
module to understand what becomes available, and injected imports can conflict with local functions.

**Example.** `Library.__using__/1` contains `import Library` and `import ModuleA`; `ClientApp` uses `Library` and defines
its own `foo/0`, which conflicts with `ModuleA.foo/0` at compile time.

**Refactoring.** Library authors should avoid providing `__using__/1` when `alias/1` or `import/1` suffices; callers
then write `import Library`, and conflicts disappear.

**Remarks.** `use/1` can be necessary when a module needs more than importing and aliasing; it is a common extension
point in Elixir. Library authors should document the public effects of `use MyModule` in a `@moduledoc` admonition,
like a nutrition label for code generation, listing only public API changes (e.g. `use GenServer` sets
`@behaviour GenServer` and defines `child_spec/1`):

```markdown
> #### `use GenServer` {: .info}
>
> When you `use GenServer`, the `GenServer` module will
> set `@behaviour GenServer` and define a `child_spec/1`
> function, so your module can be used as a child
> in a supervision tree.
```

## Untracked compile-time dependencies

**Problem.** The opposite of **Compile-time dependencies**: bypassing dependency tracking by building module names
dynamically. The compiler cannot recompile files correctly when the hidden dependencies change.

**Example.** Calling `Module.concat(OtherModule, part).example()` for `parts = [:Foo, :Bar]`, or using atom literals
`:"Elixir.OtherModule.Foo"` and `:"Elixir.OtherModule.Bar"` in a list: Elixir sees no reference to
`OtherModule.Foo`/`OtherModule.Bar`, only to `OtherModule`, so it tracks no compile-time dependency on them. (Literal
aliases like `[OtherModule.Foo, OtherModule.Bar]` are tracked even inside a loop.)

**Refactoring.** Use full module names as literals:

```elixir
mods = [OtherModule.Foo, OtherModule.Bar]
for mod <- mods, do: mod.example()
```

If modules must be built dynamically, build the whole module name at compile time with a macro, using
`OtherModule.unquote(part).example()` inside `quote/1`. Use `mix xref trace path/to/file.ex` to check tracked
compile-time, runtime, and export dependencies.
