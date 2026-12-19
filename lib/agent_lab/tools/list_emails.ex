defmodule AgentLab.Tools.ListEmails do
  @moduledoc """
  Lists the most recent e-mails available in the inbox
  """

  alias AgentLab.Email.Mock

  @max_emails 50

  @doc """
  Returns the tool definition for the LLM
  """
  @spec definition() :: map()
  def definition do
    %{
      type: "function",
      function: %{
        name: "list_emails",
        description: """
        Lists the most recent e-mails from the user's inbox.
        Returns the sender, subject, body and received date.
        Use this tool when the user requests recente e-mails,
        summaries or inbox analysis
        """,
        parameters: %{
          type: "object",
          properties: %{
            limit: %{
              type: "integer",
              description: "Number of recent e-mails to retrieve.",
              minimum: 1,
              maximum: @max_emails
            }
          },
          required: ["limit"],
          additionalProperties: false
        }
      }
    }
  end

  @doc """
  Executes the tool using validated arguments
  """
  @spec execute(map()) :: {:ok, [map()]} | {:error, atom()}
  def execute(%{"limit" => limit} = arguments)
      when is_integer(limit) and
             limit in 1..@max_emails and
             map_size(arguments) == 1 do
    {:ok, Mock.list(limit)}
  end

  def execute(_arguments) do
    {:error, :invalid_arguments}
  end
end
