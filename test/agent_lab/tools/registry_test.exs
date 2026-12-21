defmodule AgentLab.Tools.RegistryTest do
  use ExUnit.Case, async: true

  alias AgentLab.Tools.{
    ListEmails,
    Registry
  }

  describe "new/1" do
    test "creates an empty registry" do
      registry = Registry.new()

      assert Registry.names(registry) == []
    end

    test "creates a registry with multiple tools" do
      registry =
        Registry.new([
          ListEmails
        ])

      assert Registry.names(registry) == [
               "list_emails"
             ]
    end
  end

  describe "register/2" do
    test "registers a new tool" do
      registry =
        Registry.new()
        |> Registry.register(ListEmails)

      assert Registry.names(registry) == ["list_emails"]
    end

    test "does not mutate the original registry" do
      original = Registry.new()

      updated = Registry.register(original, ListEmails)

      assert Registry.names(original) == []
      assert Registry.names(updated) == ["list_emails"]
    end

    test "rejects duplicate tool names" do
      registry = Registry.new([ListEmails])

      assert_raise ArgumentError, fn ->
        Registry.register(registry, ListEmails)
      end
    end
  end

  describe "fetch/2" do
    test "fetches a registered tool" do
      registry = Registry.new([ListEmails])

      assert Registry.fetch(registry, "list_emails") ==
               {:ok, ListEmails}
    end

    test "rejects unknown tools" do
      registry = Registry.new([ListEmails])

      assert Registry.fetch(registry, "delete_emails") ==
               {:error, :unknown_tool}
    end
  end

  describe "definitions/1" do
    test "returns the definitions of registered tools" do
      registry =
        Registry.new([
          ListEmails
        ])

      assert Registry.definitions(registry) == [
               ListEmails.definition()
             ]
    end

    test "returns an empty list for an empty registry" do
      assert Registry.definitions(Registry.new()) == []
    end
  end
end
