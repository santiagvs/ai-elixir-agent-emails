defmodule AgentLab.Tools.ToolCall do
  @spec parse(map()) :: {:ok, map()} | {:error, atom()}
  def parse(%{
        "id" => call_id,
        "type" => "function",
        "function" => %{
          "name" => function_name,
          "arguments" => raw_args
        }
      })
      when is_binary(raw_args) and
             is_binary(call_id) and call_id != "" and
             is_binary(function_name) and function_name != "" do
    case JSON.decode(raw_args) do
      {:ok, %{} = arguments} ->
        {:ok,
         %{
           id: call_id,
           name: function_name,
           arguments: arguments
         }}

      _ ->
        {:error, :invalid_arguments}
    end
  end

  def parse(_response) do
    {:error, :invalid_tool_call}
  end
end
