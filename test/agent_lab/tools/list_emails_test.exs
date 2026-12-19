defmodule AgentLab.Tools.ListEmailsTest do
  use ExUnit.Case, async: true

  alias AgentLab.Tools.ListEmails

  describe "definition/0" do
    test "returns the tool definition" do
      assert %{
               type: "function",
               function: %{
                 name: "list_emails",
                 parameters: %{
                   required: ["limit"]
                 }
               }
             } = ListEmails.definition()
    end
  end

  describe "execute/1" do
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
