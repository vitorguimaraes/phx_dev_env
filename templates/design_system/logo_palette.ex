defmodule __APP_WEB_MODULE__.DesignSystem.LogoPalette do
  @moduledoc """
  The alternatives of `/design-system` for the colors of a theme, built from the colors of the
  logo. The browser counts the pixels of the logo (see `DesignSystem.LogoColors`); what counts
  as a color of the logo and what to paint with each one is decided here.

  Only the brand colors, the neutral one and, in one alternative, a tint of the backgrounds come
  from the logo. The state colors (info, success, warning and error) are kept: their meaning
  does not depend on the brand.
  """
  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Theme

  @max_samples 64
  @max_colors 6

  # distance in OKLab under which two colors of the file are the same one
  @same 0.08
  # the share of the painted pixels below which a color is only the edge between two others
  @min_share 0.015
  # below this chroma a color reads as white, gray or black
  @chromatic 0.05
  # below this one it has no hue to give to the text over it
  @hued 0.01
  # {lightness, chroma} of the pale and of the deep shade, from the most colored to the least
  @tints [
    [{0.93, 0.08}, {0.27, 0.09}],
    [{0.95, 0.06}, {0.22, 0.08}],
    [{0.965, 0.04}, {0.17, 0.06}]
  ]

  @brand ~w(primary secondary accent neutral)

  @text_styles [{"tint", "Tom da cor"}, {"plain", "Branco ou preto"}, {"logo", "Cor do logo"}]

  def brand, do: @brand
  def text_styles, do: @text_styles

  @doc """
  The colors of a logo, as hex, the most used first. `samples` are the `[hex, pixels]` pairs sent
  by the browser; anything else is ignored.
  """
  def colors(samples) when is_list(samples) do
    samples =
      for [value, count] <- Enum.take(samples, @max_samples),
          is_integer(count) and count > 0,
          {:ok, "#" <> _ = hex} <- [Color.normalize(value)],
          do: {hex, count}

    total = samples |> Enum.map(&elem(&1, 1)) |> Enum.sum()

    samples
    |> Enum.sort_by(&elem(&1, 1), :desc)
    |> Enum.reduce([], &group/2)
    |> Enum.filter(fn {_, _, count} -> count / total >= @min_share end)
    |> Enum.sort_by(&elem(&1, 2), :desc)
    |> Enum.take(@max_colors)
    |> Enum.map(&elem(&1, 0))
  end

  def colors(_samples), do: []

  @doc """
  Whether the logo has a color other than white, grays and black.
  """
  def chromatic?(colors), do: Enum.any?(colors, &chromatic_color?/1)

  @doc """
  The alternatives for a theme: `%{id, name, description, changes}`, where `changes` maps color
  names to values. `text` is how the text over the brand colors is chosen, one of
  `text_styles/0`. Alternatives that would paint the same are listed once.
  """
  def options(_theme, [], _text), do: []

  def options(theme, colors, text) do
    colors
    |> palettes(theme)
    |> Enum.map(fn {id, name, description, fills, bases} ->
      changes =
        Enum.reduce(fills, bases, fn {color, value}, changes ->
          Map.merge(changes, %{
            color => value,
            (color <> "-content") => text_over(value, colors, text)
          })
        end)

      %{id: id, name: name, description: description, changes: changes}
    end)
    |> Enum.uniq_by(& &1.changes)
  end

  @doc """
  A theme with the colors of an alternative.
  """
  def apply_option(theme, %{changes: changes}) do
    Enum.reduce(changes, theme, fn {color, value}, theme ->
      Theme.put_color(theme, color, value)
    end)
  end

  @doc """
  Whether some text over a brand color can be painted with a color of the logo.
  """
  def logo_text?(theme, colors) do
    theme
    |> options(colors, "tint")
    |> Enum.any?(fn option ->
      Enum.any?(@brand, &logo_color_over(option.changes[&1], colors))
    end)
  end

  # gathers the shades of one color: the most used one stands for them all
  defp group({hex, count}, groups) do
    lab = lab(hex)

    case Enum.find_index(groups, fn {_, other, _} -> distance(lab, other) < @same end) do
      nil -> groups ++ [{hex, lab, count}]
      index -> List.update_at(groups, index, fn {hex, lab, sum} -> {hex, lab, sum + count} end)
    end
  end

  defp palettes(colors, theme) do
    case Enum.split_with(colors, &chromatic_color?/1) do
      {[], grays} -> gray_palettes(grays, theme)
      {brand, grays} -> color_palettes(brand, grays, theme)
    end
  end

  # {id, name, description, fills of the brand colors, changes of the backgrounds}
  defp color_palettes([first | rest], grays, theme) do
    second = Enum.at(rest, 0) || shade(first)
    # with fewer than three colors, the others are tones of the ones it has
    third = Enum.at(rest, 1) || tone(first, theme)
    neutral = Enum.find(grays, &dark?/1) || neutral(first, theme)
    faithful = fills(first, second, third, neutral)

    swapped =
      if rest != [] do
        {"swapped", "Segunda cor à frente", "A segunda cor do logo vira a ação principal",
         fills(second, first, third, neutral), %{}}
      end

    [
      {"faithful", "Fiel ao logo", "As cores do logo sem ajuste; o que falta são tons delas", faithful, %{}},
      {"readable", "Legível como texto",
       "Os mesmos tons, ajustados para também servir a links e contornos",
       for({color, value} <- faithful, do: {color, readable(value, color, theme)}), %{}},
      swapped,
      {"tones", "Tons de uma cor", "Tudo a partir da cor mais usada do logo",
       fills(first, shade(first), tone(first, theme), neutral(first, theme)), %{}},
      {"complement", "Com cor complementar", "Um destaque oposto à cor do logo no círculo",
       fills(first, rotate(first, -30), rotate(first, 180), neutral(first, theme)), %{}},
      {"tinted", "Com fundos tingidos", "Como no logo, e os fundos puxam para a cor dele",
       faithful, bases(first, theme)}
    ]
    |> Enum.reject(&is_nil/1)
  end

  # a black and white logo: its own tones, turned around on a dark theme so buttons stay visible
  defp gray_palettes(grays, theme) do
    [strong, soft] =
      if theme.scheme == "dark",
        do: [Color.oklch(0.93, 0, 0), Color.oklch(0.72, 0, 0)],
        else: [Color.oklch(0.22, 0, 0), Color.oklch(0.44, 0, 0)]

    exact = Enum.find(grays, strong, &(dark?(&1) == (theme.scheme == "light")))
    neutral = Enum.find(grays, Color.oklch(0.3, 0, 0), &dark?/1)

    [
      {"faithful", "Fiel ao logo", "Os tons do arquivo nas ações",
       fills(exact, soft, soft, neutral), %{}},
      {"outlined", "Cinza à frente", "A ação principal mais discreta",
       fills(soft, exact, exact, neutral), %{}}
    ]
  end

  defp fills(primary, secondary, accent, neutral),
    do: Enum.zip(@brand, [primary, secondary, accent, neutral])

  defp chromatic_color?(value), do: elem(lch(value), 1) >= @chromatic
  defp dark?(value), do: elem(lch(value), 0) < 0.4

  # a darker shade of a light color, a lighter one of a dark color
  defp shade(value) do
    {l, c, h} = lch(value)
    Color.oklch(if(l > 0.55, do: l - 0.2, else: l + 0.2), c, h)
  end

  # a third shade, away from the other two
  defp tone(value, theme) do
    {_, c, h} = lch(value)
    Color.oklch(if(theme.scheme == "dark", do: 0.88, else: 0.36), c * 0.6, h)
  end

  # a very light or very dark color has no room for another hue: the new one stays in between
  defp rotate(value, degrees) do
    {l, c, h} = lch(value)
    Color.oklch(min(max(l, 0.45), 0.75), c, turn(h, degrees))
  end

  defp turn(hue, degrees), do: :math.fmod(hue + degrees + 360, 360)

  defp neutral(value, theme) do
    {_, _, h} = lch(value)
    Color.oklch(if(theme.scheme == "dark", do: 0.36, else: 0.27), 0.03, h)
  end

  # the backgrounds keep their lightness, so what is read on them stays as readable
  defp bases(value, theme) do
    {_, _, h} = lch(value)

    for {color, chroma} <- [
          {"base-100", 0.008},
          {"base-200", 0.012},
          {"base-300", 0.02},
          {"base-content", 0.03}
        ],
        into: %{} do
      {l, _, _} = lch(theme.vars["--color-" <> color])
      # pure white has no room for a tint
      l = if color != "base-content" and theme.scheme == "light", do: min(l, 0.99), else: l

      {color, Color.oklch(l, chroma, h)}
    end
  end

  # the nearest shade that reads on the backgrounds of the theme
  defp readable(value, "neutral", _theme), do: value

  defp readable(value, _color, theme) do
    base = theme.vars["--color-base-100"]

    backgrounds = [
      {base, 1.0},
      {theme.vars["--color-base-200"], 1.0},
      {:tint, base, Theme.soft_tint()}
    ]

    if Enum.all?(backgrounds, &(contrast_over(value, &1) >= 4.5)),
      do: value,
      else: Color.readable(value, backgrounds) || value
  end

  defp contrast_over(text, {:tint, base, amount}),
    do: Color.contrast_on(rgb(text), {:tint, rgb(base), amount})

  defp contrast_over(text, {background, opacity}),
    do: Color.contrast_on(rgb(text), {rgb(background), opacity})

  defp text_over(background, _colors, "plain") do
    Enum.max_by(["#ffffff", "#000000"], &Color.contrast(rgb(&1), rgb(background)))
  end

  defp text_over(background, colors, "logo"),
    do: logo_color_over(background, colors) || tinted_over(background)

  defp text_over(background, _colors, _tint), do: tinted_over(background)

  # a pale or deep shade of the hue of the background, told apart from white and black: the
  # most colored pair of shades with one that reads. A gray, or a background where none does,
  # takes the text of any other color
  defp tinted_over(background) do
    {_, chroma, hue} = lch(background)
    ladder = if chroma >= @hued, do: @tints, else: []

    Enum.find_value(ladder, &tint_over(&1, hue, background)) || Theme.content_of(background)
  end

  defp tint_over(shades, hue, background) do
    shades
    |> Enum.map(fn {l, c} -> hex(Color.oklch(l, c, hue)) end)
    |> Enum.map(&{&1, Color.contrast(rgb(&1), rgb(background))})
    |> Enum.filter(fn {_, ratio} -> ratio >= 4.5 end)
    |> Enum.max_by(&elem(&1, 1), fn -> {nil, 0} end)
    |> elem(0)
  end

  # hex, so what is measured is what the browser paints, even out of the sRGB gamut
  defp hex(value), do: Color.to_hex(value)

  # the color of the logo that reads best over a background, or nil when none reaches 4.5:1
  defp logo_color_over(background, colors) do
    colors
    |> Enum.map(&{&1, Color.contrast(rgb(&1), rgb(background))})
    |> Enum.filter(fn {_, ratio} -> ratio >= 4.5 end)
    |> Enum.max_by(&elem(&1, 1), fn -> {nil, 0} end)
    |> elem(0)
  end

  defp rgb(value) do
    {:ok, rgb} = Color.parse(value)
    rgb
  end

  defp lch(value), do: Color.lch(value)

  defp lab(value) do
    {l, c, h} = lch(value)
    radians = h * :math.pi() / 180
    {l, c * :math.cos(radians), c * :math.sin(radians)}
  end

  defp distance({l1, a1, b1}, {l2, a2, b2}),
    do: :math.sqrt((l1 - l2) ** 2 + (a1 - a2) ** 2 + (b1 - b2) ** 2)
end
