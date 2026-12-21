defmodule AgentLab.Tools.Executor do
  @moduledoc """
  Coordinates the execution of registered agent tools.
  """

  alias AgentLab.LLM.Message
  alias AgentLab.Tools.{Registry, ToolCall}

  @doc """
  Executes a raw tool call and returns a tool result message
  """
  @spec execute(map(), Registry.t()) ::
          {:ok, Message.t()} | {:error, term()}
  def execute(raw_call, %Registry{} = registry) do
    with {:ok, call} <- ToolCall.parse(raw_call),
         {:ok, module} <- Registry.fetch(registry, call.name),
         {:ok, result} <- module.execute(call.arguments) do
      {:ok, Message.tool_result(call.id, result)}
    end
  end

  @doc """
  Execute multiple tool calls sequentially.

  Stops at the first error without undoing previous executions.
  """
  @spec execute_all([map()], Registry.t()) ::
          {:ok, [Message.t()]} | {:error, term()}
  def execute_all(calls, %Registry{} = registry)
      when is_list(calls) do
    result =
      Enum.reduce_while(calls, {:ok, []}, fn raw_call, {:ok, acc} ->
        case execute(raw_call, registry) do
          {:ok, message} ->
            {:cont, {:ok, [message | acc]}}

          {:error, reason} ->
            {:halt, {:error, reason}}
        end
      end)

    case result do
      {:ok, messages} ->
        {:ok, Enum.reverse(messages)}

      {:error, reason} ->
        {:error, reason}
    end
  end
end
