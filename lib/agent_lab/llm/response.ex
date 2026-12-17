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
          %{
            "finish_reason" => "stop",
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

  @spec usage(map()) :: {:ok, map()} | {:error, atom()}
  def usage(%{
        "usage" => %{
          "prompt_tokens" => prompt_tokens,
          "completion_tokens" => completion_tokens,
          "total_tokens" => total_tokens
        }
      })
      when is_integer(prompt_tokens) and prompt_tokens >= 0 and
             is_integer(completion_tokens) and completion_tokens >= 0 and
             is_integer(total_tokens) and total_tokens >= 0 do
    {:ok,
     %{
       input_tokens: prompt_tokens,
       output_tokens: completion_tokens,
       total_tokens: total_tokens
     }}
  end

  def usage(_response) do
    {:error, :usage_not_available}
  end
end
