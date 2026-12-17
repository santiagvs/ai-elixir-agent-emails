defmodule AgentLab.LLM.Message do
  @moduledoc """
  Constructs messages for the Chat Completions protocol
  """

  @type role :: :system | :user | :assistant | :tool

  @type t :: %{
          required(String.t()) => term()
        }

  @doc """
  Creates a system message containing model instructions.
  """
  @spec system(String.t()) :: t()
  def system(content) when is_binary(content) do
    build(:system, content)
  end

  @doc """
  Creates an user message
  """
  @spec user(String.t()) :: t()
  def user(content) when is_binary(content) do
    build(:user, content)
  end

  @doc """
  Creates an assistant text message
  """
  @spec assistant(String.t()) :: t()
  def assistant(content) when is_binary(content) do
    build(:assistant, content)
  end

  @doc """
  Creates an assistant message containing tool calls
  """
  @spec assistant_tool_calls([map()], String.t() | nil) :: t()
  def assistant_tool_calls(calls, content \\ nil)
      when is_list(calls) and calls != [] and
             (is_binary(content) or is_nil(content)) do
    %{
      "role" => "assistant",
      "content" => content,
      "tool_calls" => calls
    }
  end

  @doc """
  Creates a tool message associated with a tool call
  """
  @spec tool_result(String.t(), term()) :: t()
  def tool_result(call_id, result)
      when is_binary(call_id) and call_id != "" do
    %{
      "role" => "tool",
      "tool_call_id" => call_id,
      "content" => JSON.encode!(result)
    }
  end

  defp build(role, content) do
    %{
      "role" => Atom.to_string(role),
      "content" => content
    }
  end
end
