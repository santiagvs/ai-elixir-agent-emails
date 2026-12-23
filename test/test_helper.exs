ExUnit.start()

Mox.defmock(
  AgentLab.Tools.ToolMock,
  for: AgentLab.Tools.Tool
)

Mox.defmock(
  AgentLab.Tools.SecondToolMock,
  for: AgentLab.Tools.Tool
)

Mox.defmock(AgentLab.LLM.ClientMock,
  for: AgentLab.LLM.Client
)
