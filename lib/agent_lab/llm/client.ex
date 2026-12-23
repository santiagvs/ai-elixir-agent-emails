defmodule AgentLab.LLM.Client do
  @moduledoc """
  Defines the contract for language model clients.
  """

  alias AgentLab.LLM.Message

  @callback chat([Message.t()], keyword()) ::
              {:ok, map()} | {:error, term()}
end
