defmodule Wings.Skills.GitPullRequestWrapTest do
  use ExUnit.Case, async: true

  @moduletag :tmp_dir

  @script Path.expand("../../priv/ai/elixir/skills/git-pull-request/scripts/wrap.exs", __DIR__)

  # 24 words of 4 letters are 119 columns, so one more word no longer fits in 120.
  @full_line Enum.map_join(1..24, " ", fn _ -> "word" end)

  defp wrap(description, tmp_dir) do
    input = Path.join(tmp_dir, "description.md")
    output = Path.join(tmp_dir, "message.txt")
    File.write!(input, description)

    assert {"", 0} = System.cmd("elixir", [@script, input, output], stderr_to_stdout: true)
    File.read!(output)
  end

  test "breaks a long paragraph at 120 columns", %{tmp_dir: tmp_dir} do
    assert wrap(@full_line <> " next", tmp_dir) == @full_line <> "\nnext\n"
  end

  test "fills a line up to exactly 120 columns, counting characters", %{tmp_dir: tmp_dir} do
    long = String.duplicate("é", 115)

    assert wrap(long <> " word next", tmp_dir) == long <> " word\nnext\n"
    assert wrap(long <> " word", tmp_dir) == long <> " word\n"
    assert wrap(long <> " words", tmp_dir) == long <> "\nwords\n"
  end

  test "indents the continuation of a bullet and a sub-bullet", %{tmp_dir: tmp_dir} do
    # "  - ", 109 characters, and " second" are exactly 120 columns.
    long = String.duplicate("a", 109)

    assert wrap("Git skills:\n- #{long} second third\n  - #{long} second third", tmp_dir) ==
             "Git skills:\n- #{long} second\n  third\n  - #{long} second\n    third\n"
  end

  test "keeps fences, indented code, and tags whole, and wraps after them", %{tmp_dir: tmp_dir} do
    long = @full_line <> " next"
    fence = "````text\n```\n#{long}\n```\n#{long}\n````"

    tags =
      "Link: https://example.com/#{String.duplicate("a", 120)} # [1]\nCo-Authored-By: #{long}"

    assert wrap("#{fence}\n\n    #{long}\n\n#{long}\n\n#{tags}", tmp_dir) ==
             "#{fence}\n\n    #{long}\n\n#{@full_line}\nnext\n\n#{tags}\n"
  end

  test "wraps a last paragraph that only looks like a tag in one line", %{tmp_dir: tmp_dir} do
    assert wrap("Note: short\n#{@full_line} next", tmp_dir) ==
             "Note: short\n#{@full_line}\nnext\n"
  end

  test "removes the carriage returns of an edit on the web", %{tmp_dir: tmp_dir} do
    assert wrap("One.\r\n\r\nTwo.\r\n", tmp_dir) == "One.\n\nTwo.\n"
  end

  test "never breaks a word longer than the limit", %{tmp_dir: tmp_dir} do
    url = "https://example.com/" <> String.duplicate("a", 130)

    assert wrap("See #{url} for more", tmp_dir) == "See\n#{url}\nfor more\n"
  end
end
