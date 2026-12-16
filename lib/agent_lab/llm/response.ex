defmodule AgentLab.LLM.Response do
  @moduledoc """
  Parses and interprets language model responses.
  """

  @doc """
  Extracts the final textual answer from a completion response.
  """
  @spec extract_content(map()) ::
          {:ok, String.t()} | {:error, term()}
  def extract_content(%{
    "choices" => [
      %{"finish_reason" => "stop",
        "message" => %{
          "content" => content
        }
      }
      | _
    ]
  })
    when is_binary(content) and content != "" do
  {:ok, content}
  end

  def extract_content(%{
    "choices" => [
      %{"finish_reason" => "length"} | _
    ]
  }) do
    {:error, :token_limit_reached}
  end

  def extract_content(%{
    "choices" => [
      %{"finish_reason" => "tool_calls"} | _
    ]
  }) do
    {:error, :tool_calls_not_supported}
  end

  def extract_content(_response) do
    {:error, :unexpected_response}
  end
end
