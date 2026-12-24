defmodule __APP_WEB_MODULE__.DesignSystem.Color do
  @moduledoc """
  CSS colors of the themes: the accepted formats and their canonical form, the conversion
  between OKLCH and sRGB and the WCAG contrast ratio.
  """

  @doc """
  The canonical form of a color typed or read from a file, `{:ok, "#rrggbb"}` or
  `{:ok, "oklch(L% C H)"}`. `rgb()` becomes hex; colors with transparency and any other text
  are refused, so a value can go into a CSS file.
  """
  def normalize(value) when is_binary(value) and byte_size(value) <= 60 do
    case value |> String.trim() |> String.downcase() do
      "#" <> hex -> normalize_hex(hex)
      "oklch(" <> _ = color -> normalize_oklch(color)
      "rgb(" <> _ = color -> normalize_rgb(color)
      _ -> :error
    end
  end

  def normalize(_value), do: :error

  @doc """
  The sRGB channels (0 to 255) of a color, or `:error`.
  """
  def parse(value) do
    case normalize(value) do
      {:ok, "#" <> hex} ->
        <<r, g, b>> = Base.decode16!(hex, case: :lower)
        {:ok, {r, g, b}}

      {:ok, color} ->
        {l, c, h} = channels(color)
        {:ok, to_rgb(l, c, h)}

      :error ->
        :error
    end
  end

  @doc """
  The color as `#rrggbb` (the format of `<input type="color">`), or `nil`.
  """
  def to_hex(value) do
    case parse(value) do
      {:ok, rgb} -> "#" <> Base.encode16(:binary.list_to_bin(Tuple.to_list(rgb)), case: :lower)
      :error -> nil
    end
  end

  @doc """
  Lightness (0 to 1), chroma and hue of a canonical `oklch()` color.
  """
  def channels(value) do
    [l, c, h] =
      ~r/[\d.]+/
      |> Regex.scan(value)
      |> Enum.map(fn [number] -> to_float(number) end)

    {l / 100, c, h}
  end

  @doc """
  Lightness (0 to 1), chroma and hue of any accepted color.
  """
  def lch(value) do
    {:ok, rgb} = parse(value)
    from_rgb(rgb)
  end

  @doc """
  The canonical `oklch()` of a lightness from 0 to 1, a chroma and a hue.
  """
  def oklch(lightness, chroma, hue),
    do: "oklch(#{number(lightness * 100, 3)}% #{number(chroma, 4)} #{number(hue, 3)})"

  @doc """
  The WCAG contrast ratio between two sRGB colors, from 1.0 to 21.0.
  """
  def contrast(first, second) do
    [lighter, darker] = Enum.sort([luminance(first), luminance(second)], :desc)
    (lighter + 0.05) / (darker + 0.05)
  end

  @doc """
  The color seen when `foreground` is painted over `background` with the given opacity.
  """
  def blend({r1, g1, b1}, {r2, g2, b2}, opacity) do
    mix = fn over, under -> round(over * opacity + under * (1 - opacity)) end
    {mix.(r1, r2), mix.(g1, g2), mix.(b1, b2)}
  end

  @doc """
  `amount` (0 to 1) of `first` in `second`, mixed in OKLab as CSS `color-mix(in oklab, ...)`
  does. Both are sRGB channels.
  """
  def mix(first, second, amount) do
    {l1, a1, b1} = oklab(first)
    {l2, a2, b2} = oklab(second)
    part = fn one, other -> one * amount + other * (1 - amount) end

    from_oklab(part.(l1, l2), part.(a1, a2), part.(b1, b2))
  end

  @doc """
  The contrast of a text color where it is read: `{background, opacity}` for text painted with
  that opacity, or `{:tint, background, amount}` for a background that has that much of the
  text color mixed in.
  """
  def contrast_on(text, {:tint, background, amount}),
    do: contrast(text, mix(text, background, amount))

  def contrast_on(text, {background, opacity}),
    do: contrast(blend(text, background, opacity), background)

  @doc """
  The color closest to `text` that reaches 4.5:1 on every background (the ones of
  `contrast_on/2`, with CSS colors): the lightness changes, with the same hue and, when
  possible, the same chroma. `nil` when no color does.
  """
  def readable(text, backgrounds) do
    with {:ok, rgb} <- parse(text),
         parsed = Enum.map(backgrounds, &parse_background/1),
         true <- Enum.all?(parsed) do
      {lightness, chroma, hue} = from_rgb(rgb)

      nearest(
        lightness,
        search(lightness, chroma, hue, parsed),
        search(lightness, 0.0, hue, parsed)
      )
    else
      _ -> nil
    end
  end

  @doc """
  A number as the page shows it, with the decimal comma of Portuguese. CSS and the written
  files keep the point.
  """
  def localized(text), do: String.replace(text, ".", ",")

  @doc """
  A number with at most `decimals` decimal places and no trailing zeros.
  """
  def number(value, decimals) do
    value
    |> Kernel.*(1.0)
    |> :erlang.float_to_binary([:compact, decimals: decimals])
    |> String.replace_suffix(".0", "")
  end

  # the answer with the chroma, unless the one without it (close to white or black) is much
  # nearer: a yellow stays a yellow, though a gray passes a little sooner
  defp nearest(_lightness, nil, gray), do: gray
  defp nearest(_lightness, colored, nil), do: colored

  defp nearest(lightness, colored, gray) do
    distance = &abs(lightness_of(&1) - lightness)
    if distance.(colored) <= distance.(gray) + 0.1, do: colored, else: gray
  end

  defp lightness_of(color), do: color |> channels() |> elem(0)

  defp search(lightness, chroma, hue, backgrounds) do
    Enum.find_value(1..200, fn step ->
      [lightness - step * 0.005, lightness + step * 0.005]
      |> Enum.filter(&(&1 >= 0 and &1 <= 1))
      |> Enum.map(&oklch(&1, chroma, hue))
      |> Enum.find(&passes?(&1, backgrounds))
    end)
  end

  defp passes?(color, backgrounds) do
    {:ok, text} = parse(color)
    Enum.all?(backgrounds, &(contrast_on(text, &1) >= 4.5))
  end

  # a background of contrast_on/2 with its CSS color as sRGB channels, or nil
  defp parse_background({:tint, value, amount}) do
    case parse(value) do
      {:ok, rgb} -> {:tint, rgb, amount}
      :error -> nil
    end
  end

  defp parse_background({value, opacity}) do
    case parse(value) do
      {:ok, rgb} -> {rgb, opacity}
      :error -> nil
    end
  end

  defp normalize_hex(<<r::binary-1, g::binary-1, b::binary-1>>),
    do: normalize_hex(r <> r <> g <> g <> b <> b)

  defp normalize_hex(hex) do
    if hex =~ ~r/\A[0-9a-f]{6}\z/, do: {:ok, "#" <> hex}, else: :error
  end

  defp normalize_oklch(color) do
    pattern = ~r/\Aoklch\(\s*([\d.]+)(%?)\s+([\d.]+)\s+([\d.]+|none)(?:deg)?\s*\)\z/

    with [_, lightness, percent, chroma, hue] <- Regex.run(pattern, color),
         l when is_float(l) <- to_float(lightness),
         c when is_float(c) <- to_float(chroma),
         h when is_float(h) <- if(hue == "none", do: 0.0, else: to_float(hue)),
         l = if(percent == "%", do: l / 100, else: l),
         true <- l <= 1 and c <= 0.5 and h <= 360 do
      {:ok, oklch(l, c, if(h == 360, do: 0.0, else: h))}
    else
      _ -> :error
    end
  end

  defp normalize_rgb(color) do
    pattern = ~r/\Argb\(\s*(\d{1,3})[\s,]+(\d{1,3})[\s,]+(\d{1,3})\s*\)\z/

    with [_ | channels] <- Regex.run(pattern, color),
         channels = Enum.map(channels, &String.to_integer/1),
         true <- Enum.all?(channels, &(&1 <= 255)) do
      {:ok, "#" <> Base.encode16(:binary.list_to_bin(channels), case: :lower)}
    else
      _ -> :error
    end
  end

  defp to_float(text) do
    case Float.parse(text) do
      {number, ""} -> number
      _ -> :error
    end
  end

  # https://bottosson.github.io/posts/oklab/, clipped to the sRGB gamut
  defp to_rgb(lightness, chroma, hue) do
    radians = hue * :math.pi() / 180
    from_oklab(lightness, chroma * :math.cos(radians), chroma * :math.sin(radians))
  end

  defp from_oklab(lightness, a, b) do
    l = cube(lightness + 0.3963377774 * a + 0.2158037573 * b)
    m = cube(lightness - 0.1055613458 * a - 0.0638541728 * b)
    s = cube(lightness - 0.0894841775 * a - 1.2914855480 * b)

    {gamma(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
     gamma(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
     gamma(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)}
  end

  defp from_rgb(rgb) do
    {lightness, a, b} = oklab(rgb)
    chroma = :math.sqrt(a * a + b * b)
    hue = if chroma < 0.0001, do: 0.0, else: :math.atan2(b, a) * 180 / :math.pi()

    {lightness, chroma, if(hue < 0, do: hue + 360, else: hue)}
  end

  defp oklab({r, g, b}) do
    {r, g, b} = {linear(r), linear(g), linear(b)}

    l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)

    lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    b = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s

    {lightness, a, b}
  end

  defp cube(value), do: value * value * value

  defp cbrt(value) when value <= 0, do: 0.0
  defp cbrt(value), do: :math.pow(value, 1 / 3)

  defp gamma(linear) when linear <= 0.0031308, do: byte(12.92 * linear)
  defp gamma(linear), do: byte(1.055 * :math.pow(linear, 1 / 2.4) - 0.055)

  defp byte(unit), do: round(min(max(unit, 0.0), 1.0) * 255)

  defp luminance({r, g, b}), do: 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)

  defp linear(channel) do
    unit = channel / 255
    if unit <= 0.04045, do: unit / 12.92, else: :math.pow((unit + 0.055) / 1.055, 2.4)
  end
end
