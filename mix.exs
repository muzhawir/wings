defmodule Wings.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/muzhawir/wings"

  def project do
    [
      app: :wings,
      version: @version,
      elixir: "~> 1.15",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: description(),
      package: package(),
      name: "Wings",
      source_url: @source_url,
      docs: docs()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:nimble_options, "~> 1.1"},

      # Development
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:styler, "~> 1.12", only: [:dev, :test], runtime: false}
    ]
  end

  defp description do
    "Elixir- and Phoenix-focused guidelines and skills that give your AI coding agents wings."
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{
        "GitHub" => @source_url,
        "Author on GitHub" => "https://github.com/muzhawir",
        "Author on Hex" => "https://hex.pm/users/muzhawir"
      }
    ]
  end

  defp docs do
    [
      authors: ["Muzhawir Amri"],
      main: "readme",
      source_ref: "v#{@version}",
      extras: ["README.md"]
    ]
  end
end
