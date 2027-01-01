# Wraps a pull request description, written without line breaks inside a paragraph, into a commit
# message body of at most 120 columns.
#
#     elixir wrap.exs INPUT OUTPUT
#
# Only lines that are too long change. A continued bullet keeps its indent. Code fences, lines
# indented by four or more spaces, closing tags, and words longer than the limit stay whole.

defmodule WrapDescription do
  @moduledoc false

  @width 120
  @tag ~r/^[A-Z][A-Za-z]*(-[A-Za-z]+)*: \S/

  @spec wrap(String.t()) :: String.t()
  def wrap(description) do
    {prose, tags} =
      description
      |> String.replace("\r\n", "\n")
      |> String.trim()
      |> String.split("\n")
      |> split_tags()

    Enum.join(wrap_prose(prose) ++ tags, "\n") <> "\n"
  end

  # The tags are the last paragraph, when every line of it is a tag.
  defp split_tags(lines) do
    {last, _rest} = lines |> Enum.reverse() |> Enum.split_while(&(String.trim(&1) != ""))

    if Enum.all?(last, &(&1 =~ @tag)) do
      Enum.split(lines, -length(last))
    else
      {lines, []}
    end
  end

  defp wrap_prose(lines) do
    {wrapped, _fence} = Enum.flat_map_reduce(lines, nil, &wrap_or_keep/2)
    wrapped
  end

  # Outside a fence the state is nil, inside it is the marker that opened the fence, because a
  # fence of four backticks may hold one of three.
  defp wrap_or_keep(line, nil) do
    case Regex.run(~r/^\s*(`{3,}|~{3,})/, line) do
      [_match, marker] -> {[line], marker}
      nil -> {wrap_line(line), nil}
    end
  end

  defp wrap_or_keep(line, marker) do
    text = String.trim(line)
    closes? = String.starts_with?(text, marker) and String.trim(text, String.first(marker)) == ""
    {[line], if(closes?, do: nil, else: marker)}
  end

  defp wrap_line(line) do
    [_match, indent, bullet] = Regex.run(~r/^(\s*)([-*] |)/, line)

    cond do
      String.length(line) <= @width -> [line]
      bullet == "" and String.length(indent) >= 4 -> [line]
      true -> fill(line, indent <> bullet, indent <> String.duplicate(" ", String.length(bullet)))
    end
  end

  defp fill(line, first_prefix, next_prefix) do
    [word | words] = line |> String.replace_prefix(first_prefix, "") |> String.split()

    {lines, current} =
      Enum.reduce(words, {[], first_prefix <> word}, fn word, {lines, current} ->
        longer = current <> " " <> word

        if String.length(longer) <= @width do
          {lines, longer}
        else
          {[current | lines], next_prefix <> word}
        end
      end)

    Enum.reverse([current | lines])
  end
end

case System.argv() do
  [input, output] ->
    File.write!(output, input |> File.read!() |> WrapDescription.wrap())

  _other ->
    IO.puts(:stderr, "usage: elixir wrap.exs INPUT OUTPUT")
    System.halt(1)
end
