defmodule AgentLab.LLM.MessageTest do
  use ExUnit.Case, async: true

  alias AgentLab.LLM.Message

  describe "system/1" do
    test "creates a system message" do
      assert Message.system("Be concise") == %{
               "role" => "system",
               "content" => "Be concise"
             }
    end
  end

  describe "user/1" do
    test "creates a user message" do
      assert Message.user("Hello") == %{
               "role" => "user",
               "content" => "Hello"
             }
    end
  end

  describe "assistant/1" do
    test "creates an assistant message" do
      assert Message.assistant("Hello there") == %{
               "role" => "assistant",
               "content" => "Hello there"
             }
    end
  end

  describe "assistant_tool_calls/2" do
    test "creats a message containing tool calls" do
      calls = [
        %{
          "id" => "call_001",
          "type" => "function",
          "function" => %{
            "name" => "list_emails",
            "arguments" => "{\"limit\":2}"
          }
        }
      ]

      assert Message.assistant_tool_calls(calls) == %{
               "role" => "assistant",
               "content" => nil,
               "tool_calls" => calls
             }
    end
  end

  describe "tool_result/2" do
    test "creates a tool message with encoded content" do
      result = %{count: 2}

      message = Message.tool_result("call_001", result)

      assert message["role"] == "tool"
      assert message["tool_call_id"] == "call_001"

      assert JSON.decode!(message["content"]) == %{
               "count" => 2
             }
    end
  end
end
