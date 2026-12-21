defmodule AgentLab.Tools.ExecutorTest do
  use ExUnit.Case, async: true

  alias AgentLab.Tools.{
    Executor,
    ListEmails,
    Registry
  }

  defp raw_call(name, arguments) do
    %{
      "id" => "call_001",
      "type" => "function",
      "function" => %{
        "name" => name,
        "arguments" => JSON.encode!(arguments)
      }
    }
  end

  describe "execute/2" do
    test "executes a registered email tool" do
      registry = Registry.new([ListEmails])

      call = raw_call("list_emails", %{limit: 2})

      assert {:ok, message} =
               Executor.execute(call, registry)

      assert message["role"] == "tool"
      assert message["tool_call_id"] == "call_001"

      emails = JSON.decode!(message["content"])

      assert length(emails) == 2
    end

    test "rejects unregistered tools" do
      registry = Registry.new([ListEmails])

      call = raw_call("delete_emails", %{})

      assert Executor.execute(call, registry) ==
               {:error, :unknown_tool}
    end

    test "propagates invalid arguments" do
      registry = Registry.new([ListEmails])

      call = raw_call("list_emails", %{limit: -1})

      assert Executor.execute(call, registry) ==
               {:error, :invalid_arguments}
    end

    test "rejects malformed tool calls" do
      registry = Registry.new([ListEmails])

      assert Executor.execute(%{}, registry) ==
               {:error, :invalid_tool_call}
    end

    test "rejects invalid JSON" do
      registry = Registry.new([ListEmails])

      call =
        raw_call("list_emails", %{limit: 2})
        |> put_in(["function", "arguments"], "invalid json")

      assert Executor.execute(call, registry) ==
               {:error, :invalid_arguments}
    end

    # test "only executes tools available in the given registry" do
    #   registry = Registry.new([Calculator])
    #
    #   call = raw_call("list_emails", %{limit: 2})
    #
    #   assert Executor.execute(call, registry) ==
    #            {:error, :unknown_tool}
    # end
  end

  describe "execute_all/2" do
    test "executes multiple tool calls in order" do
      registry = Registry.new([ListEmails])

      first_call =
        raw_call("list_emails", %{limit: 2})
        |> Map.put("id", "call_001")

      second_call =
        raw_call("list_emails", %{limit: 3})
        |> Map.put("id", "call_002")

      assert {:ok, [first, second]} =
               Executor.execute_all(
                 [first_call, second_call],
                 registry
               )

      assert first["tool_call_id"] == "call_001"
      assert second["tool_call_id"] == "call_002"

      assert length(JSON.decode!(first["content"])) == 2
      assert length(JSON.decode!(second["content"])) == 3
    end

    test "returns an empty list when no calls exist" do
      registry = Registry.new([ListEmails])

      assert Executor.execute_all([], registry) ==
               {:ok, []}
    end

    test "propagates unknown tool errors" do
      registry = Registry.new([ListEmails])

      calls = [
        raw_call("list_emails", %{limit: 2}),
        raw_call("unknown_tool", %{})
      ]

      assert Executor.execute_all(calls, registry) ==
               {:error, :unknown_tool}
    end

    test "propagates invalid argument errors" do
      registry = Registry.new([ListEmails])

      calls = [
        raw_call("list_emails", %{limit: 2}),
        raw_call("list_emails", %{limit: -1})
      ]

      assert Executor.execute_all(calls, registry) ==
               {:error, :invalid_arguments}
    end

    test "propagates malformed tool call errors" do
      registry = Registry.new([ListEmails])

      assert Executor.execute_all([%{}], registry) ==
               {:error, :invalid_tool_call}
    end
  end
end
