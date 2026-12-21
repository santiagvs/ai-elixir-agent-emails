defmodule AgentLab.Tools.ExecutorIntegrationTest do
  use ExUnit.Case, async: true

  alias AgentLab.Tools.{Executor, ListEmails, Registry}

  setup do
    {:ok, registry: Registry.new([ListEmails])}
  end

  test "executes the concrete email tool", %{registry: registry} do
    assert {:ok, %{"role" => "tool", "tool_call_id" => "call_001", "content" => content}} =
             Executor.execute(list_emails_call(2), registry)

    assert [%{"id" => "email_001"}, %{"id" => "email_002"}] = JSON.decode!(content)
  end

  test "propagates an invalid limit from the concrete email tool", %{registry: registry} do
    assert Executor.execute(list_emails_call(0), registry) == {:error, :invalid_arguments}
  end

  defp list_emails_call(limit) do
    %{
      "id" => "call_001",
      "type" => "function",
      "function" => %{
        "name" => "list_emails",
        "arguments" => JSON.encode!(%{limit: limit})
      }
    }
  end
end
