defmodule AgentLab.LLM.ResponseTest do
  use ExUnit.Case, async: true

  alias AgentLab.LLM.Response

  describe "extract_content/1" do
    test "extracts the final assistant response" do
      response = %{
        "choices" => [
          %{
            "finish_reason" => "stop",
            "message" => %{
              "role" => "assistant",
              "content" => "Agent Lab funcionando!"
            }
          }
        ]
      }

      assert {:ok, "Agent Lab funcionando!"} =
               Response.extract_content(response)
    end
  end

  test "handles token limit exhaustion" do
    response = %{
      "choices" => [
        %{
          "finish_reason" => "length",
          "message" => %{
            "content" => "Incomplete answer..."
          }
        }
      ]
    }

    assert {:error, :token_limit_reached} =
             Response.extract_content(response)
  end

  test "handles unsupported tool calls" do
    response = %{
      "choices" => [
        %{
          "finish_reason" => "tool_calls"
        }
      ]
    }

    assert {:error, :tool_calls_not_supported} =
             Response.extract_content(response)
  end

  test "rejects empty content" do
    response = %{
      "choices" => [
        %{
          "finish_reason" => "stop",
          "message" => %{
            "content" => ""
          }
        }
      ]
    }

    assert {:error, :unexpected_response} =
             Response.extract_content(response)
  end

  test "rejects malformed responses" do
    assert {:error, :unexpected_response} =
             Response.extract_content(%{})
  end
end
