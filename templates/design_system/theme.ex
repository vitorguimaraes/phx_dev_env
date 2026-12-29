defmodule __APP_WEB_MODULE__.DesignSystem.Theme do
  @moduledoc """
  One daisyUI theme: its name, color scheme, flags and CSS variables (colors and shape).

  Every value goes through `put_color/3` or `put_shape/3`, which only accept canonical colors
  and the options of the daisyUI theme generator, so a theme is always safe to write to CSS.
  """
  alias __APP_WEB_MODULE__.DesignSystem.Color

  @color_groups [
    {"Base", ~w(base-100 base-200 base-300 base-content)},
    {"Primary", ~w(primary primary-content)},
    {"Secondary", ~w(secondary secondary-content)},
    {"Accent", ~w(accent accent-content)},
    {"Neutral", ~w(neutral neutral-content)},
    {"Info", ~w(info info-content)},
    {"Success", ~w(success success-content)},
    {"Warning", ~w(warning warning-content)},
    {"Error", ~w(error error-content)}
  ]

  @colors Enum.flat_map(@color_groups, &elem(&1, 1))

  # the options of the daisyUI theme generator
  @radius ~w(0rem 0.25rem 0.5rem 1rem 2rem)
  @size ~w(0.1875rem 0.21875rem 0.25rem 0.28125rem 0.3125rem)
  @shape [
    {"radius-box", @radius},
    {"radius-field", @radius},
    {"radius-selector", @radius},
    {"size-field", @size},
    {"size-selector", @size},
    {"border", ~w(0.5px 1px 1.5px 2px)},
    {"depth", ~w(0 1)},
    {"noise", ~w(0 1)}
  ]

  @shape_names Enum.map(@shape, &elem(&1, 0))

  @color_uses %{
    "base-100" => "Fundo da página e dos cartões",
    "base-200" => "Fundo de áreas secundárias, um tom abaixo",
    "base-300" => "Bordas e divisores",
    "base-content" => "Texto sobre os fundos base",
    "primary" => "Ação principal de cada tela e destaques da marca",
    "secondary" => "Segunda cor da marca, em realces; não marca a ação secundária",
    "accent" => "Realces pontuais, com parcimônia",
    "neutral" => "Superfícies escuras ou neutras (rodapé, tooltip)",
    "info" => "Avisos informativos",
    "success" => "Sucesso e confirmação",
    "warning" => "Atenção, algo pede cuidado",
    "error" => "Erro e ações destrutivas"
  }

  @solid ~w(primary secondary accent neutral info success warning error)

  # the colors that are also painted as text (links; soft, outline and dash variants). neutral is
  # a surface color: the components use base-content where its variants would paint text
  @as_text @solid -- ["neutral"]
  # the soft variants of daisyUI paint a color over this much of itself
  @soft_tint 0.08

  def soft_tint, do: @soft_tint

  # {text color, background, opacity, required}: what the components paint. The required pairs
  # are the ones the application always uses as text; the others are advice. A solid color over
  # base-100 stands for that color as text, measured on every surface of backgrounds/4
  @pairs for(color <- @solid, do: {color <> "-content", color, 1.0, true}) ++
           for(
             background <- ~w(base-100 base-200 base-300),
             do: {"base-content", background, 1.0, true}
           ) ++
           [{"error", "base-100", 1.0, true}] ++
           for(
             background <- ~w(base-100 base-200),
             do: {"base-content", background, 0.7, false}
           ) ++
           for(color <- @as_text -- ["error"], do: {color, "base-100", 1.0, false})

  # where the installed daisyUI keeps its built-in themes, and the order of its generator
  @presets_file "deps/daisyui/packages/bundle/daisyui-theme.js"
  @preset_order ~w(light dark cupcake bumblebee emerald corporate synthwave retro cyberpunk
                   valentine halloween garden forest aqua lofi pastel fantasy wireframe black
                   luxury dracula cmyk autumn business acid lemonade night coffee winter dim nord
                   sunset caramellatte abyss silk)

  @theme_block ~r/@plugin\s+"[^"]*daisyui(?:-|\/)theme"\s*\{([^}]*)\}/

  # lightness of the bases, base-content, neutral and semantic colors; range of the brand colors
  @random %{
    "light" => %{bases: [0.99, 0.96, 0.92], content: 0.24, neutral: 0.26, semantic: 0.5},
    "dark" => %{bases: [0.22, 0.19, 0.16], content: 0.94, neutral: 0.36, semantic: 0.76}
  }

  # the brand lightness "Sortear cores" draws, in percent. A light theme stops at 48: at 49 one
  # of its accents falls short of 4.5:1 as text
  @random_lightness %{"light" => 41..48, "dark" => 73..80}

  def color_groups, do: @color_groups
  def colors, do: @colors
  def as_text_colors, do: @as_text
  def shape, do: @shape
  def shape_names, do: @shape_names
  def options(name), do: @shape |> List.keyfind(name, 0, {name, []}) |> elem(1)

  @doc """
  What a color is for, shown in the previews and written to `design/DESIGN.md`.
  """
  def use_of(color) do
    case String.split(color, "-content") do
      [base, ""] when base != "base" -> "Texto sobre #{base}"
      _ -> Map.fetch!(@color_uses, color)
    end
  end

  def valid_name?(name), do: is_binary(name) and name =~ ~r/\A[a-z][a-z0-9-]{0,29}\z/

  @doc """
  A neutral theme, the base of the ones read from files that miss a variable.
  """
  def new(name, scheme \\ "light") when scheme in ~w(light dark) do
    colors =
      for {color, value} <- random_colors(scheme, 260, &brand_lightness/1), into: %{} do
        {"--color-" <> color, value}
      end

    shape = %{
      "--radius-box" => "0.5rem",
      "--radius-field" => "0.25rem",
      "--radius-selector" => "0.25rem",
      "--size-field" => "0.25rem",
      "--size-selector" => "0.25rem",
      "--border" => "1px",
      "--depth" => "1",
      "--noise" => "0"
    }

    %{
      name: name,
      scheme: scheme,
      default: false,
      prefersdark: false,
      vars: Map.merge(colors, shape)
    }
  end

  @doc """
  Sets one color. A value that is not a color is ignored, and so is the hex of the current
  color, which keeps its `oklch()` form (a native picker only speaks `#rrggbb`).
  """
  def put_color(theme, color, value) when color in @colors do
    variable = "--color-" <> color

    case Color.normalize(value) do
      {:ok, value} ->
        if value == Color.to_hex(theme.vars[variable]),
          do: theme,
          else: put_in(theme.vars[variable], value)

      :error ->
        theme
    end
  end

  def put_color(theme, _color, _value), do: theme

  @doc """
  Sets one shape option, e.g. `put_shape(theme, "radius-box", "1rem")`.
  """
  def put_shape(theme, name, option) do
    if option in options(name), do: put_in(theme.vars["--" <> name], option), else: theme
  end

  @doc """
  Copies the colors, shape and color scheme of a preset or of an imported block to a theme;
  invalid values are ignored.
  """
  def put_variables(theme, variables, scheme) do
    theme = Enum.reduce(@colors, theme, &put_color(&2, &1, variables["--color-" <> &1]))
    theme = Enum.reduce(@shape_names, theme, &put_shape(&2, &1, variables["--" <> &1]))

    if scheme in ~w(light dark), do: %{theme | scheme: scheme}, else: theme
  end

  @doc """
  The colors and shape options of an imported block that `put_variables/3` does not accept.
  """
  def ignored(variables) do
    colors =
      for color <- @colors,
          {:ok, value} <- [Map.fetch(variables, "--color-" <> color)],
          Color.normalize(value) == :error,
          do: "--color-" <> color

    shape =
      for name <- @shape_names,
          {:ok, value} <- [Map.fetch(variables, "--" <> name)],
          value not in options(name),
          do: "--" <> name

    colors ++ shape
  end

  @doc """
  Random colors, with every content color readable on its color, and a random radius.
  """
  def randomize(theme) do
    lightness = Enum.random(random_lightness(theme.scheme))
    theme = draw(theme, :rand.uniform(360) - 1, lightness)

    radius =
      for name <- ~w(--radius-box --radius-field --radius-selector),
          into: theme.vars,
          do: {name, Enum.random(@radius)}

    %{theme | vars: radius}
  end

  def random_lightness(scheme), do: Map.fetch!(@random_lightness, scheme)

  @doc """
  The colors of one draw of `randomize/1`: a hue from 0 to 359 and a brand lightness of
  `random_lightness/1`. The tests go through every draw.
  """
  def draw(theme, hue, lightness) do
    colors =
      for {color, value} <- random_colors(theme.scheme, hue, fn _ -> lightness / 100 end),
          into: theme.vars,
          do: {"--color-" <> color, value}

    %{theme | vars: colors}
  end

  @doc """
  The text color for a background: a light or a dark shade of its own hue, or white or black,
  whichever reads first. One of the last two always reaches 4.5:1.
  """
  def content_of(value) do
    {_, _, hue} = Color.lch(value)

    [Color.oklch(0.97, 0.01, hue), Color.oklch(0.18, 0.04, hue)]
    |> Enum.concat([Color.oklch(1, 0, 0), Color.oklch(0, 0, 0)])
    |> Enum.find(&(ratio(&1, [{value, 1.0}]) >= 4.5))
  end

  @doc """
  The value of a color variable as `#rrggbb`, for its picker.
  """
  def hex(theme, color), do: Color.to_hex(theme.vars["--color-" <> color]) || "#000000"

  @doc """
  The contrast of every text pair of a theme. WCAG asks for 4.5:1 for text. A color as text
  (see `as_text?/1`) has the ratio of the worst surface it is read on, and `checks` has the
  ratio on each: `on` is the color under the text, or `"tint"`, the soft tint of the text color
  over base-100.
  """
  def contrasts(theme) do
    for {text, background, opacity, required} <- @pairs do
      checks =
        for {on, spec} <- backgrounds(theme, text, background, opacity),
            do: %{on: on, ratio: ratio(value(theme, text), [spec])}

      ratio = checks |> Enum.map(& &1.ratio) |> Enum.min()

      %{
        id: "#{text}-on-#{background}-#{round(opacity * 100)}",
        text: text,
        background: background,
        opacity: opacity,
        required: required,
        checks: checks,
        ratio: ratio,
        pass: ratio >= 4.5
      }
    end
  end

  @doc """
  Whether a pair is a solid color used as text.
  """
  def as_text?(%{text: text, background: background}),
    do: text in @as_text and background == "base-100"

  @doc """
  A pair in words, `primary como texto` or `primary-content sobre primary`, with `mark` around
  the color names.
  """
  def describe(pair, mark \\ "") do
    text = mark <> pair.text <> mark
    opacity = if pair.opacity < 1, do: " a #{round(pair.opacity * 100)}%", else: ""

    if as_text?(pair),
      do: "#{text} como texto",
      else: "#{text}#{opacity} sobre #{mark}#{pair.background}#{mark}"
  end

  @doc """
  A ratio with two decimals, rounded down so that 4.499 is not shown as passing.
  """
  def format_ratio(ratio), do: :erlang.float_to_binary(Float.floor(ratio, 2), decimals: 2)

  @doc """
  The changes that make a failing pair readable, as `%{color => value}`, or `nil`. Nothing is
  changed here: the developer accepts the suggestion on the page.
  """
  def suggestion(theme, %{text: text, background: background, opacity: opacity}) do
    backgrounds =
      if text == "base-content" do
        opacities = if opacity < 1, do: [opacity], else: []

        for(name <- ~w(base-100 base-200 base-300), do: {value(theme, name), 1.0}) ++
          for(level <- opacities, name <- ~w(base-100 base-200), do: {value(theme, name), level})
      else
        for {_on, spec} <- backgrounds(theme, text, background, opacity), do: spec
      end

    case Color.readable(value(theme, text), backgrounds) do
      nil -> nil
      color -> keep_content(theme, text, color)
    end
  end

  @doc """
  The built-in themes of the installed daisyUI, empty when its file cannot be read.
  """
  def presets(root) do
    case File.read(Path.join(root, @presets_file)) do
      {:ok, source} -> parse_presets(source)
      {:error, _} -> []
    end
  end

  @doc """
  The daisyUI theme blocks of a CSS source, as `%{meta: %{...}, variables: %{...}}`.
  """
  def blocks(css) do
    css = Regex.replace(~r/\/\*.*?\*\//s, css, "")

    for [_, body] <- Regex.scan(@theme_block, css) do
      meta =
        for [_, key, value] <-
              Regex.scan(
                ~r/^\s*(name|default|prefersdark|color-scheme):\s*"?([^";]+)"?\s*;/m,
                body
              ),
            into: %{},
            do: {key, String.trim(value)}

      variables =
        for [_, variable, value] <- Regex.scan(~r/(--[\w-]+)\s*:\s*([^;]+);/, body),
            into: %{},
            do: {variable, String.trim(value)}

      %{meta: meta, variables: variables}
    end
  end

  @doc """
  The CSS of a theme, for the daisyUI theme plugin of the project.
  """
  def css(theme) do
    variables =
      for name <- Enum.map(@colors, &("--color-" <> &1)) ++ Enum.map(@shape_names, &("--" <> &1)),
          do: "  #{name}: #{theme.vars[name]};\n"

    """
    @plugin "daisyui/packages/bundle/daisyui-theme" {
      name: "#{theme.name}";
      default: #{theme.default};
      prefersdark: #{theme.prefersdark};
      color-scheme: "#{theme.scheme}";
    #{variables}}
    """
  end

  # dark enough (or light enough) for the brand colors to be read as text on the bases
  defp brand_lightness("light"), do: 0.47
  defp brand_lightness("dark"), do: 0.76

  defp value(theme, color), do: theme.vars["--color-" <> color]

  # where a pair is read. A color used as text shows up on base-100, on base-200 and on the soft
  # tint of itself
  defp backgrounds(theme, text, "base-100", _opacity) when text in @as_text do
    base = value(theme, "base-100")
    [
      {"base-100", {base, 1.0}},
      {"base-200", {value(theme, "base-200"), 1.0}},
      {"tint", {:tint, base, @soft_tint}}
    ]
  end

  defp backgrounds(theme, _text, background, opacity),
    do: [{background, {value(theme, background), opacity}}]

  # a new color that is also a background keeps its content color readable
  defp keep_content(theme, color, value) when color in @solid do
    content = color <> "-content"
    readable = Color.readable(value(theme, content), [{value, 1.0}])

    if ratio(value(theme, content), [{value, 1.0}]) >= 4.5 or readable == nil,
      do: %{color => value},
      else: %{color => value, content => readable}
  end

  defp keep_content(_theme, color, value), do: %{color => value}

  # the lowest contrast of a text color over the backgrounds of Color.contrast_on/2
  defp ratio(text, backgrounds) do
    {:ok, text} = Color.parse(text)

    backgrounds
    |> Enum.map(fn
      {:tint, base, amount} -> Color.contrast_on(text, {:tint, rgb(base), amount})
      {background, opacity} -> Color.contrast_on(text, {rgb(background), opacity})
    end)
    |> Enum.min()
  end

  defp rgb(color) do
    {:ok, rgb} = Color.parse(color)
    rgb
  end

  defp random_colors(scheme, hue, brand) do
    %{bases: bases, content: content, neutral: neutral, semantic: semantic} = @random[scheme]

    bases =
      for {shade, lightness} <- Enum.zip(~w(100 200 300), bases),
          do: {"base-" <> shade, Color.oklch(lightness, 0.01, hue)}

    brand =
      for {name, offset} <- [{"primary", 0}, {"secondary", 120}, {"accent", 240}],
          do: {name, Color.oklch(brand.(scheme), 0.16, rem(hue + offset, 360))}

    # dark enough (or light enough) to be read as text on base-100
    semantic =
      for {name, hue} <- [{"info", 245}, {"success", 150}, {"warning", 65}, {"error", 25}],
          do: {name, Color.oklch(semantic, 0.13, hue)}

    colored = brand ++ [{"neutral", Color.oklch(neutral, 0.03, hue)}] ++ semantic
    contents = for {name, value} <- colored, do: {name <> "-content", content_of(value)}

    [{"base-content", Color.oklch(content, 0.02, hue)} | bases] ++ colored ++ contents
  end

  defp parse_presets(source) do
    themes =
      for [_, name, body] <- Regex.scan(~r/(\w+):\s*\{\s*("color-scheme":[^{}]*)\}/, source),
          valid_name?(name),
          into: %{} do
        values =
          for [_, key, value] <- Regex.scan(~r/"([\w-]+)":\s*"([^"]*)"/, body),
              into: %{},
              do: {key, value}

        {name, values}
      end

    themes
    |> Enum.sort_by(fn {name, _} ->
      {Enum.find_index(@preset_order, &(&1 == name)) || length(@preset_order), name}
    end)
    |> Enum.map(fn {name, values} ->
      %{name: name, scheme: values["color-scheme"], variables: Map.delete(values, "color-scheme")}
    end)
  end
end
