defmodule AgentLabTest do
  use ExUnit.Case
  doctest AgentLab

  test "greets the world" do
    assert AgentLab.hello() == :world
  end
end
