defmodule __APP_WEB_MODULE__.DesignSystem.ModelTest do
  use ExUnit.Case, async: true

  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.CSS
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Logo
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.Tokens
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale

  @theme_css """
  @font-face {
    font-family: "Lato";
    src: url("/fonts/lato-400.woff2") format("woff2");
    font-weight: 400;
    font-style: normal;
  }

  @theme {
    --font-display: "Lato", ui-sans-serif, system-ui, sans-serif;
  }

  @plugin "daisyui/packages/bundle/daisyui-theme" {
    name: "dark";
    default: false;
    prefersdark: true;
    color-scheme: "dark";
    --color-base-100: oklch(30% 0.016 252.42);
    --radius-box: 0.5rem;
  }

  @plugin "daisyui/packages/bundle/daisyui-theme" {
    name: "light";
    default: true;
    prefersdark: false;
    color-scheme: "light";
    --color-base-100: oklch(98% 0 0);
    --color-primary: #3b2f91;
    --radius-box: 1rem;
  }
  """

  @moduletag :tmp_dir

  setup %{tmp_dir: root} do
    File.mkdir_p!(Path.join(root, "assets/css"))
    File.write!(Path.join(root, "assets/css/theme.css"), @theme_css)
    File.mkdir_p!(Path.join(root, "priv/static/fonts"))
    File.write!(Path.join(root, "priv/static/fonts/lato-400.woff2"), "wOF2 lato")
    {:ok, model} = Model.load(root)

    %{root: root, model: model}
  end

  describe "colors" do
    test "takes hex, rgb and oklch in a canonical form" do
      assert Color.normalize("#FFF") == {:ok, "#ffffff"}
      assert Color.normalize(" rgb(255, 0, 0) ") == {:ok, "#ff0000"}
      assert Color.normalize("oklch(0.7 0.213 47.604)") == {:ok, "oklch(70% 0.213 47.604)"}
      assert Color.normalize("oklch(70% 0.213 47.604deg)") == {:ok, "oklch(70% 0.213 47.604)"}
    end

    test "refuses anything else, so nothing can be injected into the CSS" do
      for value <- [
            "red",
            "#12345",
            "#ffff",
            "oklch(70% 0.2 30 / 50%)",
            "rgb(300, 0, 0)",
            "oklch(120% 0 0)",
            "#fff; } body { display: none",
            "url(https://example.com)",
            nil
          ] do
        assert Color.normalize(value) == :error
      end
    end

    test "suggests a readable color without changing the theme", %{model: model} do
      theme =
        model
        |> Model.theme("light")
        |> Theme.put_color("primary", "#cccccc")
        |> Theme.put_color("primary-content", "#ffffff")

      pair = Enum.find(Theme.contrasts(theme), &(&1.text == "primary-content"))
      refute pair.pass

      changes = Theme.suggestion(theme, pair)

      fixed =
        Enum.reduce(changes, theme, fn {color, value}, t -> Theme.put_color(t, color, value) end)

      assert Enum.find(Theme.contrasts(fixed), &(&1.id == pair.id)).pass
      assert theme.vars["--color-primary-content"] == "#ffffff"
    end

    test "random and new themes are readable, also with the colors as text", %{model: model} do
      random =
        for theme <- model.themes,
            hue <- 0..359,
            lightness <- Theme.random_lightness(theme.scheme),
            do: Theme.draw(theme, hue, lightness)

      failing =
        for theme <- random ++ [Theme.new("claro"), Theme.new("escuro", "dark")],
            pair <- Theme.contrasts(theme),
            pair.required or Theme.as_text?(pair),
            not pair.pass,
            do: {theme.scheme, theme.vars["--color-accent"], Theme.describe(pair), pair.ratio}

      assert failing == []
    end

    test "measures a color as text on the worst surface that shows it", %{model: model} do
      # 4.74:1 on a white base-100, less on base-200 and on the soft tint of the color
      theme =
        model
        |> Model.theme("light")
        |> Theme.put_color("base-100", "#ffffff")
        |> Theme.put_color("base-200", "#f0f0f0")
        |> Theme.put_color("secondary", "#737373")

      pair = Enum.find(Theme.contrasts(theme), &(Theme.describe(&1) == "secondary como texto"))
      assert pair.ratio < 4.5

      changes = Theme.suggestion(theme, pair)

      fixed =
        Enum.reduce(changes, theme, fn {color, value}, t -> Theme.put_color(t, color, value) end)

      assert Enum.find(Theme.contrasts(fixed), &(&1.id == pair.id)).pass
    end

    test "suggests a color as text without turning it gray", %{model: model} do
      theme = model |> Model.theme("light") |> Theme.put_color("secondary", "#ffd000")
      pair = Enum.find(Theme.contrasts(theme), &(Theme.describe(&1) == "secondary como texto"))

      {_, chroma, _} =
        theme |> Theme.suggestion(pair) |> Map.fetch!("secondary") |> Color.channels()

      assert chroma > 0.1
    end

    test "neutral is a surface color, not measured as text", %{model: model} do
      texts =
        for pair <- Theme.contrasts(Model.theme(model, "dark")),
            Theme.as_text?(pair),
            do: pair.text

      assert Enum.sort(texts) == Enum.sort(Theme.as_text_colors())
      refute "neutral" in texts
    end

    test "mixes colors in OKLab, as CSS color-mix does" do
      assert Color.mix({0, 0, 0}, {255, 255, 255}, 0.0) == {255, 255, 255}
      assert Color.mix({0, 0, 0}, {255, 255, 255}, 1.0) == {0, 0, 0}
      # color-mix(in oklab, black 50%, white) is #636363, not the #808080 of sRGB
      assert Color.mix({0, 0, 0}, {255, 255, 255}, 0.5) == {99, 99, 99}
    end
  end

  describe "themes" do
    test "start from theme.css, with the default one first", %{model: model} do
      assert Enum.map(model.themes, & &1.name) == ["light", "dark"]
      assert Model.theme(model, "light").vars["--color-primary"] == "#3b2f91"
      assert Model.theme(model, "light").vars["--radius-box"] == "1rem"
      assert Model.theme(model, "dark").prefersdark
      assert [%{name: "Lato"}] = model.fonts.families
    end

    test "ignore invalid values", %{model: model} do
      theme = Model.theme(model, "light")

      assert Theme.put_color(theme, "primary", "expression(alert(1))") == theme
      assert Theme.put_shape(theme, "radius-box", "99rem") == theme
      assert Theme.put_shape(theme, "unknown", "1rem") == theme
    end

    test "are added, renamed and removed, with one default and one dark one", %{model: model} do
      assert {:ok, model} = Model.add_theme(model, "brand", "dark")
      assert Model.theme(model, "brand").scheme == "dark"
      assert {:error, _} = Model.add_theme(model, "brand", "dark")
      assert {:error, _} = Model.add_theme(model, "Brand }", "dark")
      assert {:ok, model} = Model.rename_theme(model, "brand", "noite")

      model = model |> Model.set_default("noite") |> Model.set_prefersdark("noite", true)
      assert Enum.map(model.themes, & &1.default) == [false, false, true]
      assert Enum.map(model.themes, & &1.prefersdark) == [false, false, true]
      assert Model.light_theme(model).name == "light"
      assert Model.dark_theme(model).name == "noite"

      assert {:ok, model} = Model.remove_theme(model, "noite")
      assert Enum.count(model.themes, & &1.default) == 1
      assert {:ok, model} = Model.remove_theme(model, "light")
      assert {:error, _} = Model.remove_theme(model, "dark")
    end

    test "are compared with a theme of the other color scheme, if there is one", %{model: model} do
      light = Model.theme(model, "light")
      dark = Model.theme(model, "dark")
      assert Model.counterpart(model, light).name == "dark"
      assert Model.counterpart(model, dark).name == "light"

      # a light theme preferred in the dark is not a dark one
      {:ok, model} = Model.add_theme(model, "creme", "light")
      model = Model.set_prefersdark(model, "creme", true)
      assert Model.counterpart(model, light).name == "dark"

      model = Model.set_scheme(model, "dark", "light")
      refute Model.counterpart(model, light)
    end

    test "are imported from a daisyUI CSS", %{model: model} do
      css = """
      @plugin "daisyui/theme" {
        name: "brand";
        default: true;
        color-scheme: "light";
        --color-primary: oklch(45% 0.24 277.023);
        --color-secondary: nope;
      }
      """

      assert {:ok, imported, ["brand"]} = Model.import_css(model, css)
      assert Model.theme(imported, "brand").default
      assert Model.theme(imported, "brand").vars["--color-primary"] == "oklch(45% 0.24 277.023)"

      assert {:error, _} = Model.import_css(model, "body {}")
      assert {:error, _} = Model.import_css(model, ~s(@plugin "daisyui/theme" { name: "a b"; }))
    end
  end

  describe "tokens.json" do
    test "reopens what was written", %{model: model, root: root} do
      {:ok, model} = Model.add_theme(model, "brand", "dark")
      {:ok, fonts} = Fonts.add_role(model.fonts, "Assinatura")

      typography =
        model.typography
        |> TypeScale.put(:base, "17")
        |> TypeScale.put(:scale, "1.25")
        |> TypeScale.put(:line_height, "1.6")
        |> TypeScale.put(:tracking, "-0.015")

      fonts = Fonts.put_role(fonts, "assinatura", "Lato", "Só na assinatura")
      model = %{model | fonts: fonts, typography: typography}
      model = Model.update_theme(model, "brand", &Theme.put_shape(&1, "border", "2px"))

      json = Tokens.encode(model)
      assert {:ok, read} = Tokens.decode(json)
      assert read == model
      assert Tokens.encode(read) == json

      File.mkdir_p!(Path.join(root, "design"))
      File.write!(Path.join(root, "design/tokens.json"), json)
      assert Model.load(root) == {:ok, model}
    end

    test "follows the Design Tokens 2025.10 format", %{model: model} do
      data = model |> Tokens.encode() |> Jason.decode!()
      light = data["themes"]["light"]

      assert light["color"]["$type"] == "color"

      assert %{"colorSpace" => "srgb", "components" => [_, _, _], "hex" => "#3b2f91"} =
               light["color"]["primary"]["$value"]

      assert %{"colorSpace" => "oklch", "components" => [0.98, c, h]} =
               light["color"]["base-100"]["$value"]

      assert c == 0 and h == 0
      assert light["radius"]["box"]["$value"] == %{"value" => 1, "unit" => "rem"}
      assert light["effect"]["$type"] == "number"

      assert data["font"]["display"]["$value"] == [
               "Lato",
               "ui-sans-serif",
               "system-ui",
               "sans-serif"
             ]

      assert %{"fontFamily" => "{font.display}", "lineHeight" => height, "fontWeight" => 700} =
               data["typography"]["text-3xl"]["$value"]

      assert is_number(height)
    end

    test "refuses values edited by hand that could reach the CSS", %{model: model} do
      json = Tokens.encode(model)

      for {from, to} <- [
            {~s("hex": "#3b2f91"), ~s("hex": "#3b2f91")},
            {~s("#3b2f91"), ~s("#3b2f91")}
          ],
          do: assert(String.replace(json, from, to) == json)

      for broken <- [
            String.replace(json, ~s("light": {), ~s("light } body {": {), global: false),
            String.replace(json, ~s("unit": "rem"), ~s("unit": "rem; }"), global: false),
            String.replace(json, ~s("Lato"), ~s("Lato\\"; } x {")),
            String.replace(json, ~s("lato-400.woff2"), ~s("../../config.woff2")),
            "not json"
          ] do
        assert {:error, _} = Tokens.decode(broken)
      end
    end
  end

  test "theme.css has the themes, the fonts in use and the variables of the app", %{model: model} do
    {:ok, model} = Model.add_theme(model, "noite", "dark")
    unused = %{file: "extra.woff2", weight: "400", style: "normal", range: nil}
    model = %{model | fonts: Fonts.add_face(model.fonts, "Extra", "upload", unused)}
    css = CSS.theme_css(model)

    assert css =~ ~s(name: "noite";)
    assert css =~ ~s(url("/fonts/lato-400.woff2"\))
    refute css =~ "extra.woff2"
    assert css =~ ~s(--font-display: "Lato", ui-sans-serif, system-ui, sans-serif;)
    assert css =~ "--text-base: 1rem;"
    assert css =~ "--ds-tema-light: light;"
    assert css =~ "--ds-tema-dark: dark;"

    assert css =~
             "@custom-variant dark (&:where([data-theme=dark], [data-theme=dark] *, " <>
               "[data-theme=noite], [data-theme=noite] *));"
  end

  test "the base size is the size of the root, and the steps are multiples of it", %{
    model: model
  } do
    refute CSS.theme_css(model) =~ "html:not(:has(#design-system))"

    model = %{model | typography: TypeScale.put(model.typography, :base, "18")}
    css = CSS.theme_css(model)

    # the editor at /design-system keeps its own size
    assert css =~ ~r/html:not\(:has\(#design-system\)\) \{\s+font-size: 112\.5%;/
    assert css =~ "--text-base: 1rem;"

    [theme | _] = model.themes
    assert {"font-size", "112.5%"} in CSS.variables(model, theme)
  end

  test "the line height of the text does not stretch the controls", %{model: model} do
    assert CSS.theme_css(model) =~ ~r/\.menu li > \* \{\s+line-height: 1\.5;/
    # the button that says "Salvando…" is read while disabled
    assert CSS.theme_css(model) =~ ".btn:is(.phx-submit-loading, .phx-click-loading):disabled"
  end

  test "a button grows with a label of two lines", %{model: model} do
    css = CSS.theme_css(model)

    assert css =~ ~r/:where\(\.btn:not\(\.btn-square, \.btn-circle\)\) \{\s+height: max-content;/
    assert css =~ "min-height: var(--size);"
  end

  test "the breadcrumbs leave room for the focus ring", %{model: model} do
    assert CSS.theme_css(model) =~
             ~r/:where\(\.breadcrumbs\) \{[^}]+margin-inline: -0\.25rem;\s+padding-inline: 0\.25rem;/
  end

  test "the breadcrumbs wrap instead of scrolling sideways", %{model: model} do
    assert CSS.theme_css(model) =~
             ~r/:where\(\.breadcrumbs > :is\(menu, ul, ol\)\) \{\s+flex-wrap: wrap;[^}]+white-space: normal;\s+overflow-wrap: anywhere;/
  end

  test "a long last item of the breadcrumbs ends in an ellipsis", %{model: model} do
    css = CSS.theme_css(model)

    assert css =~
             ~r/:where\(\.breadcrumbs li:last-child\) \{\s+min-width: 6rem;\s+flex: 1 1 0%;\s+white-space: nowrap;/

    assert css =~ ~r/:where\(\.breadcrumbs li\)::before \{\s+flex-shrink: 0;/
    assert css =~ ~r/:where\(\.breadcrumbs li:last-child > \*\) \{[^}]+text-overflow: ellipsis;/
  end

  test "a long label of a field wraps", %{model: model} do
    assert CSS.theme_css(model) =~
             ~r/> \.label, label\.label\) \{[^}]+white-space: normal;\s+overflow-wrap: anywhere;/
  end

  describe "weights a family lacks" do
    defp family(weights) do
      faces =
        for weight <- weights,
            do: %{file: "marca-#{weight}.woff2", weight: weight, style: "normal", range: nil}

      %{name: "Marca", source: "upload", faces: faces}
    end

    test "a medium file takes the place of a black one" do
      family = family(~w(300 400 500 900))

      assert Fonts.missing_weights(family) == [{600, :stand_in, 500}, {700, :stand_in, 500}]

      assert Fonts.face_css([family]) =~
               ~r/marca-500\.woff2"\) format\("woff2"\);\s+font-weight: 600 700;/
    end

    test "says what shows, without a rule more, when nothing heavy would take over" do
      for {weights, missing} <- [
            {~w(400 700), [{600, :shows, 700}]},
            {~w(400 900), [{600, :shows, 900}, {700, :shows, 900}]},
            {~w(400 500), [{600, :faux, 500}, {700, :faux, 500}]}
          ] do
        family = family(weights)
        assert Fonts.missing_weights(family) == missing
        assert length(String.split(Fonts.face_css([family]), "@font-face")) == 3
      end

      assert Fonts.missing_weights(family(["100 900"])) == []
    end

    test "the extra rule does not change the file when the CSS is read back" do
      css = Fonts.face_css([family(~w(400 500 900))])

      assert [%{faces: faces}] = Fonts.from_css(css, fn _ -> true end).families
      assert Enum.map(faces, & &1.weight) == ~w(400 500 900)
    end
  end

  describe "logo" do
    test "takes the four formats by their content" do
      assert Logo.check(<<0x89, "PNG\r\n", 0x1A, "\n", 0, 0>>) == {:ok, "png"}
      assert Logo.check(<<0xFF, 0xD8, 0xFF, 0xE0>>) == {:ok, "jpg"}
      assert Logo.check("RIFF\0\0\0\0WEBPVP8 ") == {:ok, "webp"}

      assert Logo.check(~s(<?xml version="1.0"?>\n<!-- a -->\n<svg xmlns="x"><path/></svg>)) ==
               {:ok, "svg"}
    end

    test "refuses scripts, other files and files over 2 MB" do
      for svg <- [
            "<svg><script>alert(1)</script></svg>",
            "<svg><s:script>alert(1)</s:script></svg>",
            ~s(<svg onload="alert(1\)"></svg>),
            ~s(<svg/onload=alert(1\)></svg>),
            ~s(<svg><a href="java&#115;cript:alert(1\)">x</a></svg>),
            ~s(<!DOCTYPE svg [<!ENTITY x "y">]><svg></svg>),
            "<svg><foreignObject></foreignObject></svg>"
          ] do
        assert {:error, _} = Logo.check(svg)
      end

      assert {:error, _} = Logo.check("GIF89a")
      assert {:error, _} = Logo.check("<html></html>")
      assert {:error, _} = Logo.check("<svg>" <> String.duplicate("a", 2_000_000) <> "</svg>")
    end

    test "keeps the bytes as sent", %{root: root} do
      source = Path.join(root, "upload")
      File.write!(source, "<svg><path d=\"M0 0\"/></svg>\n")

      assert {:ok, logo} = Logo.store(root, source)
      assert File.read!(Logo.locate(root, logo)) == File.read!(source)
    end
  end

  describe "colors of the logo" do
    alias __APP_WEB_MODULE__.DesignSystem.LogoPalette

    # a logo of two colors on white, with the edges between them
    @samples [
      ["#ffffff", 600],
      ["#1d3a8a", 300],
      ["#1f3c8c", 40],
      ["#f59e0b", 120],
      ["#8c8fa0", 5]
    ]

    test "gathers the shades of a color and drops the edges and what is not a color" do
      samples = @samples ++ [["red; }", 900], ["#000000", -1], "x"]

      assert LogoPalette.colors(samples) == ["#ffffff", "#1d3a8a", "#f59e0b"]
      assert LogoPalette.colors([]) == []
      assert LogoPalette.colors("nada") == []
    end

    test "paints the brand colors with those of the logo, and keeps the states", %{model: model} do
      theme = hd(model.themes)
      [faithful | _] = options = LogoPalette.options(theme, LogoPalette.colors(@samples), "tint")

      assert faithful.changes["primary"] == "#1d3a8a"
      assert faithful.changes["secondary"] == "#f59e0b"
      assert length(options) > 3

      for option <- options do
        refute Enum.any?(Map.keys(option.changes), &(&1 =~ ~r/info|success|warning|error/))
      end
    end

    test "the faithful alternative takes no hue that the logo does not have", %{model: model} do
      theme = hd(model.themes)
      [faithful | _] = LogoPalette.options(theme, ["#be185d", "#1e3a8a"], "tint")
      {_, _, hue} = Color.lch("#be185d")
      {_, _, accent} = Color.lch(faithful.changes["accent"])

      assert_in_delta accent, hue, 3
    end

    test "every text over a brand color can be read, however it is chosen", %{model: model} do
      logos = [
        LogoPalette.colors(@samples),
        ["#ffff00"],
        ["#777777", "#ff0000"],
        ["#000000", "#ffffff"]
      ]

      for theme <- model.themes,
          colors <- logos,
          {text, _} <- LogoPalette.text_styles(),
          option <- LogoPalette.options(theme, colors, text),
          painted = LogoPalette.apply_option(theme, option),
          pair <- Theme.contrasts(painted),
          pair.text in Enum.map(LogoPalette.brand(), &(&1 <> "-content")) do
        assert pair.pass, "#{option.id} #{text}: #{Theme.describe(pair)}"
      end
    end

    test "the tinted text is told apart from white and black", %{model: model} do
      theme = hd(model.themes)
      [tinted | _] = LogoPalette.options(theme, ["#1d3a8a"], "tint")
      [plain | _] = LogoPalette.options(theme, ["#1d3a8a"], "plain")
      {_, chroma, _} = Color.lch(tinted.changes["primary-content"])

      assert plain.changes["primary-content"] == "#ffffff"
      assert chroma > 0.02
    end

    test "the text over a button can be another color of the logo", %{model: model} do
      theme = hd(model.themes)
      colors = LogoPalette.colors(@samples)

      assert LogoPalette.logo_text?(theme, colors)
      [faithful | _] = LogoPalette.options(theme, colors, "logo")
      assert faithful.changes["primary-content"] == "#ffffff"
      assert faithful.changes["secondary-content"] == "#1d3a8a"
    end

    test "the readable alternative also serves as text", %{model: model} do
      for theme <- model.themes do
        options = LogoPalette.options(theme, ["#ffff00"], "tint")
        # where the colors of the logo already read, it paints the same and is not listed again
        readable = Enum.find(options, hd(options), &(&1.id == "readable"))
        painted = LogoPalette.apply_option(theme, readable)

        for pair <- Theme.contrasts(painted),
            Theme.as_text?(pair) and pair.text in ~w(primary secondary accent) do
          assert pair.pass, Theme.describe(pair)
        end
      end
    end

    test "a black and white logo keeps to its tones", %{model: model} do
      refute LogoPalette.chromatic?(["#000000", "#ffffff"])

      for theme <- model.themes do
        [faithful | _] = LogoPalette.options(theme, ["#000000", "#ffffff"], "tint")
        expected = if theme.scheme == "light", do: "#000000", else: "#ffffff"

        assert faithful.changes["primary"] == expected
      end
    end
  end

  describe "fonts" do
    test "only WOFF2 and TTF files are kept, by their content", %{root: root} do
      source = Path.join(root, "upload")
      File.write!(source, "wOF2 data")

      assert {:ok, "Playfair Display", face} =
               Fonts.store(root, "PlayfairDisplay-BoldItalic.woff2", source)

      assert face == %{
               file: "playfairdisplay-bolditalic.woff2",
               weight: "700",
               style: "italic",
               range: nil
             }

      File.write!(source, <<0, 1, 0, 0, "data">>)

      assert {:ok, "Marca", %{file: "marca-bold.ttf"}} =
               Fonts.store(root, "Marca-Bold.ttf", source)

      assert {:ok, _, %{file: "outra.ttf"}} = Fonts.store(root, "Outra.woff2", source)

      File.write!(source, "OTTO data")
      assert {:error, _} = Fonts.store(root, "font.ttf", source)
    end

    test "downloads the Latin files of a Google family", %{root: root} do
      request = [plug: &google/1]

      assert {:ok, "Inter", [regular]} = Fonts.google(root, "Inter", [400, 700], false, request)
      assert regular.weight == "400 700"
      assert regular.range == "U+0000-00FF"
      assert File.read!(Fonts.locate(root, regular.file)) == "wOF2 inter"

      assert {:error, _} = Fonts.google(root, "Missing", [400], false, request)
      assert {:error, _} = Fonts.google(root, "Inter&family=x", [400], false, request)
      assert {:error, _} = Fonts.google(root, "Inter", [450], false, request)
    end
  end

  defp google(%{host: "fonts.googleapis.com"} = conn) do
    if conn.query_string =~ "Inter" do
      faces =
        for {subset, weight} <- [{"cyrillic", 400}, {"latin", 400}, {"latin", 700}] do
          """
          /* #{subset} */
          @font-face {
            font-family: 'Inter';
            font-style: normal;
            font-weight: #{weight};
            src: url(https://fonts.gstatic.com/s/inter/#{subset}.woff2) format('woff2');
            unicode-range: U+0000-00FF;
          }
          """
        end

      Plug.Conn.send_resp(conn, 200, Enum.join(faces))
    else
      Plug.Conn.send_resp(conn, 400, "not found")
    end
  end

  defp google(%{host: "fonts.gstatic.com"} = conn),
    do: Plug.Conn.send_resp(conn, 200, "wOF2 inter")
end
