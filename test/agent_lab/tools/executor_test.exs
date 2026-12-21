defmodule AgentLab.Tools.ExecutorTest do
  use ExUnit.Case, async: true

  import Mox

  alias AgentLab.Tools.{Executor, Registry, SecondToolMock, ToolMock}

  setup :verify_on_exit!

  setup do
    expect(ToolMock, :name, fn -> "first_tool" end)

    expect(SecondToolMock, :name, fn -> "second_tool" end)

    registry =
      Registry.new([
        ToolMock,
        SecondToolMock
      ])

    {:ok, registry: registry}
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

  describe "execute/2" do
    test "executes a registered tool",
         %{registry: registry} do
      expect(ToolMock, :execute, fn %{"limit" => 2} ->
        {:ok, ["first result", "second result"]}
      end)

      call = raw_call("call_001", "first_tool", %{limit: 2})

      assert {:ok, message} =
               Executor.execute(call, registry)

      assert message["role"] == "tool"
      assert message["tool_call_id"] == "call_001"

      assert JSON.decode!(message["content"]) == ["first result", "second result"]
    end

    test "rejects unregistered tools",
         %{registry: registry} do
      call = raw_call("1", "delete_emails", %{})

      assert Executor.execute(call, registry) ==
               {:error, :unknown_tool}
    end

    test "propagates invalid arguments",
         %{registry: registry} do
      expect(ToolMock, :execute, fn %{"limit" => -1} ->
        {:error, :invalid_arguments}
      end)

      call = raw_call("1", "first_tool", %{limit: -1})

      assert Executor.execute(call, registry) ==
               {:error, :invalid_arguments}
    end

    test "rejects malformed tool calls",
         %{registry: registry} do
      assert Executor.execute(%{}, registry) ==
               {:error, :invalid_tool_call}
    end

    test "rejects invalid JSON",
         %{registry: registry} do
      call =
        raw_call("1", "first_tool", %{limit: 2})
        |> put_in(["function", "arguments"], "invalid json")

      assert Executor.execute(call, registry) ==
               {:error, :invalid_arguments}
    end

    test "rejects unknown names without executing any registered tool",
         %{registry: registry} do
      deny(ToolMock, :execute, 1)
      deny(SecondToolMock, :execute, 1)

      assert Executor.execute(
               raw_call("1", "missing_tool", %{}),
               registry
             ) == {:error, :unknown_tool}
    end

    test "rejects tools outside the given registry",
         %{registry: registry} do
      expect(ToolMock, :name, fn -> "first_tool" end)

      restricted_registry = Registry.new([ToolMock])

      deny(ToolMock, :execute, 1)
      deny(SecondToolMock, :execute, 1)

      assert Registry.fetch(registry, "second_tool") ==
               {:ok, SecondToolMock}

      call = raw_call("1", "second_tool", %{})

      assert Executor.execute(call, restricted_registry) ==
               {:error, :unknown_tool}
    end

    test "propagates errors returned by tools",
         %{registry: registry} do
      expect(ToolMock, :execute, fn arguments ->
        assert arguments == %{"limit" => 2}

        {:error, :service_unavailable}
      end)

      call = raw_call("1", "first_tool", %{limit: 2})

      assert Executor.execute(call, registry) ==
               {:error, :service_unavailable}
    end

    test "dispatches to the correct registered tool",
         %{registry: registry} do
      expect(ToolMock, :execute, fn arguments ->
        assert arguments == %{"limit" => 2}

        {:ok, "first result"}
      end)

      expect(SecondToolMock, :execute, fn arguments ->
        assert arguments == %{"query" => "inbox"}

        {:ok, "second result"}
      end)

      first_call = raw_call("1", "first_tool", %{limit: 2})
      second_call = raw_call("2", "second_tool", %{query: "inbox"})

      assert {:ok, first} = Executor.execute(first_call, registry)
      assert {:ok, second} = Executor.execute(second_call, registry)

      assert JSON.decode!(first["content"]) == "first result"
      assert JSON.decode!(second["content"]) == "second result"
    end
  end

  describe "execute_all/2" do
    test "executes multiple tool calls in order",
         %{registry: registry} do
      expect(ToolMock, :execute, fn %{"limit" => 2} ->
        send(self(), :first_tool_executed)
        {:ok, ["first result"]}
      end)

      expect(SecondToolMock, :execute, fn %{"limit" => 3} ->
        assert_received :first_tool_executed
        {:ok, ["second result"]}
      end)

      first_call = raw_call("call_001", "first_tool", %{limit: 2})
      second_call = raw_call("call_002", "second_tool", %{limit: 3})

      assert {:ok, [first, second]} =
               Executor.execute_all(
                 [first_call, second_call],
                 registry
               )

      assert first["tool_call_id"] == "call_001"
      assert second["tool_call_id"] == "call_002"

      assert JSON.decode!(first["content"]) == ["first result"]
      assert JSON.decode!(second["content"]) == ["second result"]
    end

    test "executes multiple calls to the same tool",
         %{registry: registry} do
      expect(ToolMock, :execute, fn arguments ->
        assert arguments == %{"limit" => 2}

        {:ok, "first result"}
      end)

      expect(ToolMock, :execute, fn arguments ->
        assert arguments == %{"limit" => 3}

        {:ok, "second result"}
      end)

      calls = [
        raw_call("1", "first_tool", %{limit: 2}),
        raw_call("2", "first_tool", %{limit: 3})
      ]

      assert {:ok, [first, second]} =
               Executor.execute_all(calls, registry)

      assert first["tool_call_id"] == "1"
      assert second["tool_call_id"] == "2"

      assert JSON.decode!(first["content"]) == "first result"
      assert JSON.decode!(second["content"]) == "second result"
    end

    test "stops execution when a tool fails",
         %{registry: registry} do
      expect(ToolMock, :execute, fn _arguments ->
        {:error, :service_unavailable}
      end)

      deny(SecondToolMock, :execute, 1)

      calls = [
        raw_call("1", "first_tool", %{}),
        raw_call("2", "second_tool", %{})
      ]

      assert Executor.execute_all(calls, registry) ==
               {:error, :service_unavailable}
    end

    test "stops at an intermediate failure",
         %{registry: registry} do
      expect(ToolMock, :execute, fn arguments ->
        assert arguments == %{"step" => 1}

        {:ok, "done"}
      end)

      expect(SecondToolMock, :execute, fn arguments ->
        assert arguments == %{"step" => 2}

        {:error, :service_unavailable}
      end)

      calls = [
        raw_call("1", "first_tool", %{step: 1}),
        raw_call("2", "second_tool", %{step: 2}),
        raw_call("3", "first_tool", %{step: 3})
      ]

      assert Executor.execute_all(calls, registry) ==
               {:error, :service_unavailable}
    end

    test "executes different tools in the given order",
         %{registry: registry} do
      expect(ToolMock, :execute, fn _arguments ->
        send(self(), {:executed, :first_tool})

        {:ok, "first"}
      end)

      expect(SecondToolMock, :execute, fn _arguments ->
        send(self(), {:executed, :second_tool})

        {:ok, "second"}
      end)

      calls = [
        raw_call("1", "second_tool", %{}),
        raw_call("2", "first_tool", %{})
      ]

      assert {:ok, [first, second]} =
               Executor.execute_all(calls, registry)

      assert_received {:executed, first_execution}
      assert first_execution == :second_tool

      assert_received {:executed, second_execution}
      assert second_execution == :first_tool

      refute_received {:executed, _}

      assert first["tool_call_id"] == "1"
      assert second["tool_call_id"] == "2"
    end

    test "returns an empty list", %{registry: registry} do
      deny(ToolMock, :execute, 1)
      deny(SecondToolMock, :execute, 1)

      assert Executor.execute_all([], registry) == {:ok, []}
    end

    test "returns an empty list when no calls exist",
         %{registry: registry} do
      assert Executor.execute_all([], registry) ==
               {:ok, []}
    end

    test "propagates unknown tool errors",
         %{registry: registry} do
      expect(ToolMock, :execute, fn %{"limit" => 2} -> {:ok, []} end)

      calls = [
        raw_call("1", "first_tool", %{limit: 2}),
        raw_call("2", "unknown_tool", %{})
      ]

      assert Executor.execute_all(calls, registry) ==
               {:error, :unknown_tool}
    end

    test "propagates invalid argument errors",
         %{registry: registry} do
      expect(ToolMock, :execute, fn %{"limit" => 2} -> {:ok, []} end)

      expect(SecondToolMock, :execute, fn %{"limit" => -1} ->
        {:error, :invalid_arguments}
      end)

      calls = [
        raw_call("1", "first_tool", %{limit: 2}),
        raw_call("2", "second_tool", %{limit: -1})
      ]

      assert Executor.execute_all(calls, registry) ==
               {:error, :invalid_arguments}
    end

    test "propagates malformed tool call errors",
         %{registry: registry} do
      assert Executor.execute_all([%{}], registry) ==
               {:error, :invalid_tool_call}
    end
  end
end
