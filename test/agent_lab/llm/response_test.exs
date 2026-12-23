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

  describe "usage/1" do
    test "extracts and normalizes token usage" do
      response = %{
        "usage" => %{
          "prompt_tokens" => 30,
          "completion_tokens" => 100,
          "total_tokens" => 130
        }
      }

      assert {:ok,
              %{
                input_tokens: 30,
                output_tokens: 100,
                total_tokens: 130
              }} = Response.usage(response)
    end

    test "handles missing usage information" do
      assert {:error, :usage_not_available} =
               Response.usage(%{})
    end

    test "handles incomplete usage information" do
      response = %{
        "usage" => %{
          "prompt_tokens" => 30
        }
      }

      assert {:error, :usage_not_available} = Response.usage(response)
    end

    test "rejects invalid token values" do
      response = %{
        "usage" => %{
          "prompt_tokens" => -30,
          "completion_tokens" => nil,
          "total_tokens" => "invalid"
        }
      }

      assert {:error, :usage_not_available} =
               Response.usage(response)
    end
  end

  describe "message/1" do
    test "extracts the assistant message" do
      message = %{
        "role" => "assistant",
        "content" => "Hello"
      }

      response = %{
        "choices" => [
          %{
            "finish_reason" => "stop",
            "message" => message
          }
        ]
      }

      assert Response.message(response) == {:ok, message}
    end

    test "preserves tool calls and additional fields" do
      message = %{
        "role" => "assistant",
        "content" => nil,
        "tool_calls" => [
          %{
            "id" => "call_001",
            "type" => "function",
            "function" => %{
              "name" => "list_emails",
              "arguments" => "{\"limit\":5}"
            }
          }
        ],
        "metadata" => %{"version" => 1}
      }

      response = %{
        "choices" => [
          %{
            "finish_reason" => "tool_calls",
            "message" => message
          }
        ]
      }

      assert Response.message(response) == {:ok, message}
    end

    test "rejects messages with an invalid role" do
      response = %{
        "choices" => [
          %{
            "message" => %{
              "role" => "user",
              "content" => "Hello"
            }
          }
        ]
      }

      assert Response.message(response) ==
               {:error, :unexpected_response}
    end

    test "handles empty choices" do
      assert Response.message(%{"choices" => []}) ==
               {:error, :unexpected_response}
    end

    test "handles missing messages" do
      assert Response.message(%{"choices" => [%{}]}) ==
               {:error, :unexpected_response}
    end

    test "rejects messages that are not maps" do
      response = %{
        "choices" => [
          %{"message" => "Hello"}
        ]
      }

      assert Response.message(response) ==
               {:error, :unexpected_response}
    end

    test "extracts messages regardless of finish reason" do
      message = %{
        "role" => "assistant",
        "content" => "Incomplete answer..."
      }

      response = %{
        "choices" => [
          %{
            "finish_reason" => "length",
            "message" => message
          }
        ]
      }

      assert Response.message(response) == {:ok, message}
    end

    test "rejects invalid finish reasons" do
      response = %{
        "choices" => [
          %{"finish_reason" => nil}
        ]
      }

      assert Response.finish_reason(response) ==
               {:error, :unexpected_response}
    end
  end
end
