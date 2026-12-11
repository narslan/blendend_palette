defmodule BlendendPalette.MixProject do
  use Mix.Project

  def project do
    [
      app: :blendend_palette,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger],
      mod: {BlendendPalette.Application, []}
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:blendend, "~> 0.3.7"}
    ]
  end
end
