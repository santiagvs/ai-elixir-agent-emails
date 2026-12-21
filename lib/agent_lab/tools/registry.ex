defmodule AgentLab.Tools.Registry do
  @moduledoc """
  Stores the tools available to an agent.
  """

  defstruct tools: %{}

  @type t :: %__MODULE__{
          tools: %{optional(String.t()) => module()}
        }

  @doc """
  Creates a registry from a list of tool modules

  Raises if a tool name is duplicated.
  """
  @spec new([module()]) :: t()
  def new(modules \\ []) when is_list(modules) do
    Enum.reduce(modules, %__MODULE__{}, fn module, registry ->
      register(registry, module)
    end)
  end

  @doc """
  Registers a tool module.

  Raises if the tool name is already registered.
  """
  @spec register(t(), module()) :: t()
  def register(%__MODULE__{} = registry, module)
      when is_atom(module) do
    name = module.name()

    if Map.has_key?(registry.tools, name) do
      raise ArgumentError, "tool already registered: #{name}"
    end

    %{registry | tools: Map.put(registry.tools, name, module)}
  end

  @doc """
  Fetches a registered tool by name.
  """
  @spec fetch(t(), String.t()) ::
          {:ok, module()} | {:error, :unknown_tool}
  def fetch(%__MODULE__{tools: tools}, name)
      when is_binary(name) do
    case Map.fetch(tools, name) do
      {:ok, module} ->
        {:ok, module}

      :error ->
        {:error, :unknown_tool}
    end
  end

  @doc """
  Returns the names of all registered tools.
  """
  @spec names(t()) :: [String.t()]
  def names(%__MODULE__{tools: tools}) do
    tools
    |> Map.keys()
    |> Enum.sort()
  end

  @doc """
  Returns the definitions exposed to the language model
  """
  @spec definitions(t()) :: [map()]
  def definitions(%__MODULE__{tools: tools}) do
    tools
    |> Enum.sort_by(fn {name, _module} -> name end)
    |> Enum.map(fn {_name, module} ->
      module.definition()
    end)
  end
end
