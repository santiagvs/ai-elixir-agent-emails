defmodule AgentLab.Email.Mock do
  @moduledoc """
  Provides fictional e-mails for local agent development.
  """

  @emails [
    %{
      id: "email_001",
      from: "joao@example.com",
      subject: "Code review",
      body: "Could you review my pull request by Friday?",
      received_at: "2026-12-18T09:00:00Z"
    },
    %{
      id: "email_002",
      from: "maria@example.com",
      subject: "Sprint planning",
      body: "Our sprint planning meeting is scheduled for Monday 10 a.m.",
      received_at: "2026-12-18T08:13:58Z"
    },
    %{
      id: "email_003",
      from: "github@example.com",
      subject: "CI Pipeline Failed",
      body: "The CI pipeline failed on the main branch.",
      received_at: "2026-12-18T08:00:00Z"
    },
    %{
      id: "email_004",
      from: "newsletter@example.com",
      subject: "Elixir Weekly",
      body: "Discover the latest news from the Elixir ecosystem.",
      received_at: "2026-12-18T07:30:00Z"
    },
    %{
      id: "email_005",
      from: "finance@example.com",
      subject: "Invoice Approval",
      body: "Please approve invoice #123 by the end of the day.",
      received_at: "2026-12-18T07:00:00Z"
    }
  ]

  @doc """
  Returns the most recent fictional e-mails
  """
  @spec list(pos_integer()) :: [map()]
  def list(limit) when is_integer(limit) and limit > 0 do
    Enum.take(@emails, limit)
  end
end
