defmodule AgentLab.Agent.State do
  @moduledoc """
  Represents the state of an agent execution.

  Only running executions can be updated. Updating a completed or failed
  execution raises `FunctionClauseError`.
  """

  alias AgentLab.LLM.Message

  defstruct messages: [],
            iterations: 0,
            status: :running

  @type status :: :running | :completed | :failed

  @type t :: %__MODULE__{
          messages: [Message.t()],
          iterations: non_neg_integer(),
          status: status()
        }

  @doc """
  Creates a new agent state with its initial messages.
  """
  @spec new([Message.t()]) :: t()
  def new(messages \\ []) when is_list(messages) do
    %__MODULE__{messages: messages}
  end

  @doc """
  Appends a message to a running execution.
  """
  @spec append_message(t(), Message.t()) :: t()
  def append_message(%__MODULE__{messages: messages, status: :running} = state, message) do
    %{state | messages: messages ++ [message]}
  end

  @doc """
  Appends messages to a running execution while preserving their chronological order.
  """
  @spec append_messages(t(), [Message.t()]) :: t()
  def append_messages(
        %__MODULE__{messages: messages, status: :running} = state,
        new_messages
      )
      when is_list(new_messages) do
    %{state | messages: messages ++ new_messages}
  end

  @doc """
  Increments the number of attempted LLM iterations for a running execution.
  """
  @spec increment_iteration(t()) :: t()
  def increment_iteration(
        %__MODULE__{
          iterations: iterations,
          status: :running
        } = state
      ) do
    %{state | iterations: iterations + 1}
  end

  @doc """
  Checks whether the execution is still running.
  """
  @spec running?(t()) :: boolean()
  def running?(%__MODULE__{status: :running}), do: true
  def running?(%__MODULE__{}), do: false

  @doc """
  Marks a running execution as completed.
  """
  @spec complete(t()) :: t()
  def complete(%__MODULE__{status: :running} = state), do: %{state | status: :completed}

  @doc """
  Marks a running execution as failed.
  """
  @spec fail(t()) :: t()
  def fail(%__MODULE__{status: :running} = state), do: %{state | status: :failed}
end
