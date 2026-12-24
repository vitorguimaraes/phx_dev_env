defmodule __APP_WEB_MODULE__.DesignSystem.TypeScale do
  @moduledoc """
  The typography controls: base size, scale ratio, line height of the body text and letter
  spacing of the headings, and the Tailwind `--text-*` steps they produce.

  The base size is the font size of the root of the document: everything measured in rem follows
  it, the fixed sizes of the daisyUI components included. The steps are multiples of it.
  """
  alias __APP_WEB_MODULE__.DesignSystem.Color

  @steps ~w(xs sm base lg xl 2xl 3xl 4xl 5xl 6xl)
  # the steps used as headings
  @headings ~w(2xl 3xl 4xl 5xl 6xl)
  # the sizes of Tailwind, in multiples of the base size
  @tailwind [0.75, 0.875, 1.0, 1.125, 1.25, 1.5, 1.875, 2.25, 3.0, 3.75]

  @options %{
    base: [14, 15, 16, 17, 18],
    scale: ~w(tailwind 1.125 1.2 1.25 1.333),
    line_height: Enum.map(26..36, &(&1 / 20)),
    tracking: Enum.map(-10..10, &(&1 / 200))
  }

  def default, do: %{base: 16, scale: "tailwind", line_height: 1.5, tracking: 0.0}
  def options(key), do: Map.fetch!(@options, key)

  @doc """
  Sets one control from a form value; values outside the options are ignored.
  """
  def put(typography, key, value) when is_map_key(@options, key) do
    case Enum.find(options(key), &(to_text(&1) == to_text(value))) do
      nil -> typography
      option -> Map.put(typography, key, option)
    end
  end

  def put(typography, _key, _value), do: typography

  @doc """
  The font size of the root of the document, a percentage so that the reader's own setting still
  counts.
  """
  def root_size(%{base: base}), do: "#{Color.number(base * 100 / 16, 4)}%"

  @doc """
  Every step with its size in rem, line height, letter spacing in em and whether it is a
  heading.
  """
  def steps(typography) do
    for {name, index} <- Enum.with_index(@steps) do
      heading? = name in @headings
      size = size(typography, index)

      %{
        name: name,
        heading?: heading?,
        size: Float.round(size * 1.0, 4),
        line_height: line_height(typography, name, heading?),
        tracking: if(heading?, do: typography.tracking, else: 0.0)
      }
    end
  end

  @doc """
  The CSS variables of the steps, in order.
  """
  def variables(typography) do
    Enum.flat_map(steps(typography), fn step ->
      [
        {"--text-#{step.name}", "#{Color.number(step.size, 4)}rem"},
        {"--text-#{step.name}--line-height", Color.number(step.line_height, 3)}
      ]
    end)
  end

  defp size(%{scale: "tailwind"}, index), do: Enum.at(@tailwind, index)

  # a modular scale around the base step; the small steps stay readable
  defp size(%{scale: scale}, index) do
    {ratio, ""} = Float.parse(scale)
    size = :math.pow(ratio, index - 2)

    case index do
      0 -> max(size, 0.75)
      1 -> max(size, 0.8125)
      _ -> size
    end
  end

  # headings are tighter than the body text
  defp line_height(typography, name, true) when name in ~w(2xl 3xl),
    do: Float.round(typography.line_height * 0.8, 3)

  defp line_height(typography, _name, true), do: Float.round(typography.line_height * 0.74, 3)
  defp line_height(typography, _name, false), do: typography.line_height

  defp to_text(value) when is_float(value), do: Color.number(value, 3)

  defp to_text(value) when is_binary(value) do
    case Float.parse(value) do
      {number, ""} -> Color.number(number, 3)
      _ -> value
    end
  end

  defp to_text(value), do: to_string(value)
end
