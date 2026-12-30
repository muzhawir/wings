defmodule WingsTest do
  use ExUnit.Case

  doctest Wings

  test "greets the world" do
    assert Wings.hello() == :world
  end
end
