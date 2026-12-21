defmodule AgentLab.Tools.ListEmailsTest do
  use ExUnit.Case, async: true

  alias AgentLab.Tools.ListEmails

  test "name/0 returns the registered tool name" do
    assert ListEmails.name() == "list_emails"
  end

  describe "definition/0" do
    test "describes the allowed limit and rejects extra arguments" do
      assert %{
               type: "function",
               function: %{
                 name: "list_emails",
                 parameters: %{
                   type: "object",
                   properties: %{
                     limit: %{type: "integer", minimum: 1, maximum: 50}
                   },
                   required: ["limit"],
                   additionalProperties: false
                 }
               }
             } = ListEmails.definition()
    end
  end

  describe "execute/1" do
    test "accepts the minimum limit" do
      assert {:ok, [%{id: "email_001"}]} = ListEmails.execute(%{"limit" => 1})
    end

    test "returns the requested number of e-mails" do
      assert {:ok, emails} =
               ListEmails.execute(%{"limit" => 3})

      assert length(emails) == 3
    end

    test "returns e-mails in most recent order" do
      assert {:ok, [first, second]} =
               ListEmails.execute(%{"limit" => 2})

      assert first.id == "email_001"
      assert second.id == "email_002"
    end

    test "returns available emails when fewer exist" do
      assert {:ok, emails} =
               ListEmails.execute(%{"limit" => 50})

      assert length(emails) == 5
    end

    test "rejects invalid limits" do
      for limit <- [0, -1, 51, "3", nil, 2.5] do
        assert {:error, :invalid_arguments} =
                 ListEmails.execute(%{"limit" => limit})
      end
    end

    test "rejects missing arguments" do
      assert {:error, :invalid_arguments} =
               ListEmails.execute(%{})
    end

    test "rejects unexpected arguments" do
      assert {:error, :invalid_arguments} =
               ListEmails.execute(%{
                 "limit" => 3,
                 "unknown" => true
               })
    end
  end
end
