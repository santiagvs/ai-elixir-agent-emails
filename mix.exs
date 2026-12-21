defmodule AgentLab.MixProject do
  use Mix.Project

  def project do
    [
      app: :elixir_agent_lab,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps()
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
      {:req, "~> 0.7.5"},
      {:mox, "~> 1.3.2", only: :test}
    ]
  end
end
