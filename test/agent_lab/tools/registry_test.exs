defmodule AgentLab.Tools.RegistryTest do
  use ExUnit.Case, async: true

  import Mox

  alias AgentLab.Tools.{Registry, SecondToolMock, ToolMock}

  setup :verify_on_exit!

  describe "new/1" do
    test "creates an empty registry" do
      registry = Registry.new()

      assert Registry.names(registry) == []
    end

    test "creates a registry with multiple tools and lists their names in order" do
      expect(ToolMock, :name, fn -> "first_tool" end)
      expect(SecondToolMock, :name, fn -> "second_tool" end)

      registry = Registry.new([SecondToolMock, ToolMock])

      assert Registry.names(registry) == ["first_tool", "second_tool"]
    end
  end

  describe "register/2" do
    test "registers a new tool" do
      expect(ToolMock, :name, fn -> "first_tool" end)

      registry =
        Registry.new()
        |> Registry.register(ToolMock)

      assert Registry.fetch(registry, "first_tool") == {:ok, ToolMock}
    end

    test "does not mutate the original registry" do
      expect(ToolMock, :name, fn -> "first_tool" end)
      expect(SecondToolMock, :name, fn -> "second_tool" end)

      original = Registry.new([ToolMock])
      updated = Registry.register(original, SecondToolMock)

      assert Registry.names(original) == ["first_tool"]
      assert Registry.names(updated) == ["first_tool", "second_tool"]
    end

    test "rejects duplicate tool names" do
      expect(ToolMock, :name, fn -> "first_tool" end)
      expect(SecondToolMock, :name, fn -> "first_tool" end)

      registry = Registry.new([ToolMock])

      assert_raise ArgumentError, "tool already registered: first_tool", fn ->
        Registry.register(registry, SecondToolMock)
      end
    end
  end

  describe "fetch/2" do
    test "fetches a registered tool" do
      expect(ToolMock, :name, fn -> "first_tool" end)
      expect(SecondToolMock, :name, fn -> "second_tool" end)

      registry = Registry.new([ToolMock, SecondToolMock])

      assert Registry.fetch(registry, "first_tool") == {:ok, ToolMock}
      assert Registry.fetch(registry, "second_tool") == {:ok, SecondToolMock}
    end

    test "rejects unknown tools" do
      expect(ToolMock, :name, fn -> "first_tool" end)

      registry = Registry.new([ToolMock])

      assert Registry.fetch(registry, "missing_tool") == {:error, :unknown_tool}
    end
  end

  describe "definitions/1" do
    test "returns the definitions of registered tools sorted by tool name" do
      first_definition = %{type: "function", function: %{name: "first_tool"}}
      second_definition = %{type: "function", function: %{name: "second_tool"}}

      expect(ToolMock, :name, fn -> "first_tool" end)
      expect(SecondToolMock, :name, fn -> "second_tool" end)
      expect(ToolMock, :definition, fn -> first_definition end)
      expect(SecondToolMock, :definition, fn -> second_definition end)

      registry = Registry.new([SecondToolMock, ToolMock])

      assert Registry.definitions(registry) == [first_definition, second_definition]
    end

    test "returns an empty list for an empty registry" do
      assert Registry.definitions(Registry.new()) == []
    end
  end
end
