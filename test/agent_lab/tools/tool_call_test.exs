defmodule AgentLab.Tools.ToolCallTest do
  use ExUnit.Case, async: true

  alias AgentLab.Tools.ToolCall

  defp valid_call do
    %{
      "id" => "call_001",
      "type" => "function",
      "function" => %{
        "name" => "list_emails",
        "arguments" => "{\"limit\":3}"
      }
    }
  end

  describe "parse/1" do
    test "parses a valid tool call" do
      assert ToolCall.parse(valid_call()) ==
               {:ok,
                %{
                  id: "call_001",
                  name: "list_emails",
                  arguments: %{"limit" => 3}
                }}
    end

    test "rejects missing id" do
      call = Map.delete(valid_call(), "id")

      assert ToolCall.parse(call) ==
               {:error, :invalid_tool_call}
    end

    test "rejects invalid ids" do
      for id <- [nil, "", 123] do
        call = Map.put(valid_call(), "id", id)

        assert ToolCall.parse(call) ==
                 {:error, :invalid_tool_call}
      end
    end

    test "rejects invalid tool names" do
      for name <- [nil, "", 123] do
        call = put_in(valid_call(), ["function", "name"], name)

        assert ToolCall.parse(call) ==
                 {:error, :invalid_tool_call}
      end
    end

    test "rejects unsupported tool types" do
      call = Map.put(valid_call(), "type", "unknown")

      assert ToolCall.parse(call) ==
               {:error, :invalid_tool_call}
    end

    test "rejects arguments that are not strings" do
      call =
        put_in(
          valid_call(),
          ["function", "arguments"],
          %{"limit" => 3}
        )

      assert ToolCall.parse(call) ==
               {:error, :invalid_tool_call}
    end

    test "rejects invalid JSON arguments" do
      for arguments <- ["", "invalid json", "{"] do
        call =
          put_in(
            valid_call(),
            ["function", "arguments"],
            arguments
          )

        assert ToolCall.parse(call) ==
                 {:error, :invalid_arguments}
      end
    end

    test "rejects JSON arguments that are not objects" do
      for arguments <- ["[]", "123", "null", "true", "\"hello\""] do
        call =
          put_in(
            valid_call(),
            ["function", "arguments"],
            arguments
          )

        assert ToolCall.parse(call) ==
                 {:error, :invalid_arguments}
      end
    end

    test "accepts an empty arguments object" do
      call =
        put_in(
          valid_call(),
          ["function", "arguments"],
          "{}"
        )

      assert {:ok, %{arguments: %{}}} =
               ToolCall.parse(call)
    end

    test "rejects malformed tool calls" do
      assert ToolCall.parse(%{}) ==
               {:error, :invalid_tool_call}
    end
  end
end
