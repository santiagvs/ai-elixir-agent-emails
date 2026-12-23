defmodule AgentLab.Agent.StateTest do
  use ExUnit.Case, async: true

  alias AgentLab.Agent.State
  alias AgentLab.LLM.Message

  describe "new/1" do
    test "creates an empty running state" do
      state = State.new()

      assert state.messages == []
      assert state.iterations == 0
      assert state.status == :running
    end

    test "preserves initial messages" do
      messages = [
        Message.system("You are an inbox assistant."),
        Message.user("List my emails.")
      ]

      state = State.new(messages)

      assert state.messages == messages
    end
  end

  describe "append_message/2" do
    test "appends a message to the history" do
      first = Message.user("Hello")
      second = Message.assistant("How can I help?")

      state =
        State.new([first])
        |> State.append_message(second)

      assert state.messages == [first, second]
    end

    test "does not modify the original state" do
      original = State.new()
      message = Message.user("Hello")

      updated = State.append_message(original, message)

      assert original.messages == []
      assert updated.messages == [message]
    end
  end

  describe "append_messages/2" do
    test "appends multiple messages preserving their order" do
      first = Message.user("List my e-mails.")

      second =
        Message.assistant_tool_calls([
          %{
            "id" => "call_001",
            "type" => "function",
            "function" => %{
              "name" => "list_emails",
              "arguments" => JSON.encode!(%{limit: 2})
            }
          }
        ])

      third = Message.tool_result("call_001", [])

      state =
        State.new([first])
        |> State.append_messages([second, third])

      assert state.messages == [first, second, third]
    end

    test "preserves the state when appending an empty list" do
      state = State.new([Message.user("Hello")])

      assert State.append_messages(state, []) == state
    end
  end

  describe "increment_iteration/1" do
    test "increments the iteration counter" do
      state =
        State.new()
        |> State.increment_iteration()
        |> State.increment_iteration()

      assert state.iterations == 2
    end
  end

  describe "complete/1" do
    test "marks a running execution as completed" do
      original = State.new()
      completed = State.complete(original)

      assert completed.status == :completed
      assert original.status == :running
    end
  end

  describe "fail/1" do
    test "marks a running execution as failed" do
      original = State.new()
      failed = State.fail(original)

      assert failed.status == :failed
      assert original.status == :running
    end
  end

  describe "running?/1" do
    test "returns true for a running execution" do
      assert State.running?(State.new())
    end

    test "returns false for a completed execution" do
      state = State.new() |> State.complete()

      refute State.running?(state)
    end

    test "returns false for a failed execution" do
      state = State.new() |> State.fail()

      refute State.running?(state)
    end
  end

  describe "terminal states" do
    test "does not allow updates to a completed execution" do
      assert_updates_rejected(State.complete(State.new()))
    end

    test "does not allow updates to a failed execution" do
      assert_updates_rejected(State.fail(State.new()))
    end
  end

  defp assert_updates_rejected(state) do
    message = Message.user("Hello")

    updates = [
      append_message: [message],
      append_messages: [[message]],
      increment_iteration: [],
      complete: [],
      fail: []
    ]

    for {function, args} <- updates do
      assert_raise FunctionClauseError, fn ->
        apply(State, function, [state | args])
      end
    end
  end
end
