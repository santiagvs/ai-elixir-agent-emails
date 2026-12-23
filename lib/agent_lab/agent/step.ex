defmodule AgentLab.Agent.Step do
  @moduledoc """
  Executes a single iteration of an agent.
  """

  alias AgentLab.Agent.State
  alias AgentLab.LLM.{Message,Response}
  alias AgentLab.Tools.{Executor,Registry}

  
  @spec execute(State.t(), Registry.t(), module()) :: 
    {:ok, State.t()} | {:error, term(), State.t()}
  def execute(
        %State{status: :running} = state,
        %Registry{} = registry,
        llm_client
      )
      when is_atom(llm_client) do
    tools = Registry.definitions(registry)

    state = State.increment_iteration(state)

    case llm_client.chat(state.messages, tools: tools) do
      {:ok, response} ->
        handle_response(state, response, registry)

      {:error, reason} ->
        failure(state, reason)
    end
  end

  defp handle_response(state, response, registry) do
    case Response.finish_reason(response) do
      {:ok, "stop"} ->
        handle_completion(state, response)

      {:ok, "tool_calls"} ->
        handle_tool_calls(state, response, registry)

      {:ok, "length"} ->
        failure(state, :token_limit_reached)

      {:ok, reason} ->
        failure(state, {:unexpected_finish_reason, reason})

      {:error, reason} ->
        failure(state, reason)
    end
  end

  defp handle_completion(state, response) do
    case Response.extract_content(response) do
      {:ok, content} ->
        updated_state =
          state
          |> State.append_message(Message.assistant(content))
          |> State.complete()
        
        {:ok, updated_state}

      {:error, reason} ->
        failure(state, reason)
    end
  end

  defp handle_tool_calls(state, response, registry) do
    with {:ok, message} <- Response.message(response),
         {:ok, calls} <- Response.tool_calls(response) do
      state = State.append_message(state, message)

      case Executor.execute_all(calls, registry) do
        {:ok, results} ->
          {:ok, State.append_messages(state, results)}

        {:error, reason} ->
          failure(state, reason)
      end
    else
      {:error, reason} ->
        failure(state, reason)
    end
  end

  defp failure(state, reason) do
    {:error, reason, State.fail(state)}
  end
end
