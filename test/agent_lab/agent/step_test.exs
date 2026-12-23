defmodule AgentLab.Agent.StepTest do
  use ExUnit.Case, async: true

  import Mox

  alias AgentLab.Agent.{State,Step}
  alias AgentLab.LLM.{ClientMock, Message}
  alias AgentLab.Tools.{Registry, ToolMock}

  setup :verify_on_exit!

  defp completion_response(content) do
    %{
      "choices" => [
        %{
          "finish_reason" => "stop",
          "message" => Message.assistant(content)
        }
      ]
    }
  end

  defp tool_calls_response(calls) do
    %{
      "choices" => [
        %{
          "finish_reason" => "tool_calls",
          "message" => Message.assistant_tool_calls(calls)
        }
      ]
    }
  end

  defp raw_call(id, name, arguments) do
    %{
      "id" => id,
      "type" => "function",
      "function" => %{
        "name" => name,
        "arguments" => JSON.encode!(arguments)
      }
    }
  end

  describe "execute/3" do
    test "completes the agent when the LLM returns a final answer" do
      user_message = Message.user("Hello")

      state = State.new([user_message])
      registry = Registry.new()

      expect(ClientMock, :chat, fn messages, opts ->
        assert messages == [user_message]

        assert opts == [tools: []]

        {:ok, completion_response("Hello")}
      end)

      assert {:ok, updated} =
        Step.execute(state, registry, ClientMock)

      assert updated.status == :completed
      assert updated.iterations == 1

      assert updated.messages == [
        user_message,
        Message.assistant("Hello")
      ]

      assert state.status == :running
      assert state.iterations == 0
    end

    test "executes requested tools and preserves the conversation" do
      user_message = Message.user("List my e-mails.")

      state = State.new([user_message])

      definition = %{
        type: "function",
        function: %{
          name: "list_emails"
        }
      }

      expect(ToolMock, :name, fn ->
        "list_emails"
      end)

      expect(ToolMock, :definition, fn ->
        definition
      end)

      registry = Registry.new([ToolMock])

      call = raw_call("call_001", "list_emails", %{limit: 2})

      response = tool_calls_response([call])

      expect(ClientMock, :chat, fn messages, opts ->
        assert messages == [user_message]
        assert opts == [tools: [definition]]

        {:ok, response}
      end)

      emails = ["email_001", "email_002"]

      expect(ToolMock, :execute, fn arguments ->
        assert arguments == %{"limit" => 2}

        {:ok, emails}
      end)

      assert {:ok, updated} =
        Step.execute(state, registry, ClientMock)

      assert updated.status == :running
      assert updated.iterations == 1

      assert updated.messages == [
        user_message,
        Message.assistant_tool_calls([call]),
        Message.tool_result("call_001", emails)
      ]
    end

    test "fails the execution when the LLM returns an error" do
      message = Message.user("Hello")

      state = State.new([message])
      registry = Registry.new()

      reason = {:transport_error, :timeout}

      expect(ClientMock, :chat, fn _messages, _opts ->
        {:error, reason}
      end)

      assert {:error, ^reason, updated} =
        Step.execute(state, registry, ClientMock)

      assert updated.status == :failed
      assert updated.iterations == 1
      assert updated.messages == [message]
    end

    test "fails when the LLM requests an unavailable tool" do
      user_message = Message.user("List my e-mails.")

      state = State.new([user_message])
      registry = Registry.new()

      call = raw_call("call_001", "missing_tool", %{})

      expect(ClientMock, :chat, fn _messages, opts ->
        assert opts == [tools: []]

        {:ok, tool_calls_response([call])}
      end)

      assert {:error, :unknown_tool, updated} =
        Step.execute(state, registry, ClientMock)

      assert updated.status == :failed
      assert updated.iterations == 1

      assert updated.messages == [
        user_message,
        Message.assistant_tool_calls([call])
      ]
    end

    test "fails when the LLM reaches token limit" do
      user_message = Message.user("List my e-mails")

      state = State.new([user_message])
      registry = Registry.new()

      expect(ClientMock, :chat, fn messages, opts ->
        assert messages == [user_message]
        assert opts == [tools: []]

        {:ok, %{"choices" => [%{"finish_reason" => "length"}]}}
      end)

      assert {:error, :token_limit_reached, updated} =
        Step.execute(state, registry, ClientMock)

      assert updated.status == :failed
      assert updated.iterations == 1

      assert updated.messages == [user_message]
    end

    test "fails when LLM replies an unexpected response" do
      user_message = Message.user("List my e-mails")

      state = State.new([user_message])
      registry = Registry.new()

      expect(ClientMock, :chat, fn messages, opts ->
        assert messages == [user_message]
        assert opts == [tools: []]

        {:ok, %{"choices" => %{}}}
      end)

      assert {:error, :unexpected_response, updated} =
        Step.execute(state, registry, ClientMock)

      assert updated.status == :failed
      assert updated.iterations == 1

      assert updated.messages == [user_message]
    end

    test "fails when LLM replies an unexpected response" do
      user_message = Message.user("List my e-mails")

      state = State.new([user_message])
      registry = Registry.new()

      expect(ClientMock, :chat, fn messages, opts ->
        assert messages == [user_message]
        assert opts == [tools: []]

        {:ok, %{"choices" => %{}}}
      end)

      assert {:error, :unexpected_response, updated} =
        Step.execute(state, registry, ClientMock)

      assert updated.status == :failed
      assert updated.iterations == 1

      assert updated.messages == [user_message]
    end
  end
end
