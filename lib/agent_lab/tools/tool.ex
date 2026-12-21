defmodule AgentLab.Tools.Tool do
  @moduledoc """
  Defines the contract implemented by agent tools.
  """

  @type arguments :: %{optional(String.t()) => term()}
  @type result :: {:ok, term()} | {:error, term()}

  @doc """
  Returns the unique name used to identify the tool.
  """
  @callback name() :: String.t()

  @doc """
  Returns the tool definition exposed to the language model.
  """
  @callback definition() :: map()

  @doc """
  Executes the tool with decoded arguments.
  """
  @callback execute(arguments()) :: result()
end
