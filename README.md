# Wings

Elixir/Phoenix guidelines and skills that give your AI coding agents wings.

> [!CAUTION]
> Wings is in a very early stage and under heavy development. Do not use it in any project yet: `mix wings.sync` does not exist, and anything described here can change without notice.

## Introduction

Wings looks at the packages in your Mix project and gives Claude Code and Codex the guidelines and skills that match them. Phoenix's own usage rules are read from the version you have installed, so your agents follow the advice written for it.

## Installation

Add `wings` to your dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:wings, "~> 0.1", only: :dev, runtime: false}
  ]
end
```

Then fetch it and sync your project:

```shell
mix deps.get
mix wings.sync
```

This writes `AGENTS.md`, `CLAUDE.md`, and the skills for each agent. Commit them so your whole team works with the same guidance.

## Customization

Add your own guidelines and skills, or replace the built-in ones, in your project's `.ai/` directory. Run `mix wings.sync` again to apply them.

## Thanks

Wings builds on the ideas and work of these projects:

- [Laravel Boost](https://github.com/laravel/boost), the inspiration for Wings: guidelines and skills matched to the packages a project uses.
- [Tidewave Phoenix](https://github.com/tidewave-ai/tidewave_phoenix), the MCP server Wings connects your agents to when your Phoenix project has it installed, so they can work with the running app.

## License

Wings is open-source software licensed under the [MIT license](LICENSE).
