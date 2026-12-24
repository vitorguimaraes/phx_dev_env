defmodule __APP_WEB_MODULE__.DesignSystem.Tokens do
  @moduledoc """
  `design/tokens.json`, the source of truth of the design system, in the Design Tokens 2025.10
  format. Each theme is a group; what the format has no type for (the flags of a theme, the
  controls of the typography, the font files and the logo) is in `$extensions`.

  Reading validates every value again, so a file edited by hand cannot put anything else into
  the CSS. Writing is deterministic: the same design system gives the same bytes.
  """
  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Logo
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale

  @extension "dev.phx-dev-env.design-system"

  # group, type, {token, CSS variable}
  @shape [
    {"radius", "dimension",
     [{"box", "radius-box"}, {"field", "radius-field"}, {"selector", "radius-selector"}]},
    {"size", "dimension", [{"field", "size-field"}, {"selector", "size-selector"}]},
    {"border", "dimension", [{"width", "border"}]},
    {"effect", "number", [{"depth", "depth"}, {"noise", "noise"}]}
  ]

  @doc """
  The JSON of a design system. Only the families in use are listed, since their files are the
  ones saved in the application; `all_families: true` keeps the others, for the page state.
  """
  def encode(%Model{} = model, opts \\ []) do
    families =
      if opts[:all_families], do: model.fonts.families, else: Fonts.used(model.fonts)

    object([
      {"$description",
       "Design system salvo por /design-system, que reabre a partir deste arquivo."},
      {"$extensions", object([{@extension, settings(model, families)}])},
      {"themes", object(for theme <- model.themes, do: {theme.name, theme_group(theme)})},
      {"font", font_group(model.fonts)},
      {"typography", typography_group(model.typography)}
    ])
    |> Jason.encode!(pretty: true)
    |> Kernel.<>("\n")
  end

  def decode(json) do
    case Jason.decode(json, objects: :ordered_objects) do
      {:ok, data} -> {:ok, read(data)}
      {:error, error} -> {:error, "JSON inválido (#{Exception.message(error)})"}
    end
  catch
    {:invalid, path} -> {:error, "valor inválido em #{path}"}
  end

  defp settings(model, families) do
    typography = model.typography

    object([
      {"version", 1},
      {"typography",
       object([
         {"base", typography.base},
         {"scale", typography.scale},
         {"lineHeight", typography.line_height},
         {"headingTracking", typography.tracking}
       ])},
      {"roles",
       for role <- model.fonts.roles do
         object([{"token", role.token}, {"family", role.family}, {"usage", role.usage}])
       end},
      {"families", Enum.map(families, &family_object/1)},
      {"logo",
       model.logo &&
         object([{"file", Logo.file_name(model.logo)}, {"sha256", model.logo.digest}])}
    ])
  end

  defp family_object(family) do
    faces =
      for face <- family.faces do
        object([
          {"file", face.file},
          {"weight", face.weight},
          {"style", face.style},
          {"unicodeRange", face.range}
        ])
      end

    object([{"name", family.name}, {"source", family.source}, {"faces", faces}])
  end

  defp theme_group(theme) do
    meta =
      object([
        {"colorScheme", theme.scheme},
        {"default", theme.default},
        {"prefersDark", theme.prefersdark}
      ])

    colors =
      for color <- Theme.colors() do
        {color, token(color_value(theme.vars["--color-" <> color]))}
      end

    shape =
      for {group, type, tokens} <- @shape do
        values =
          for {name, variable} <- tokens,
              do: {name, token(shape_value(type, theme.vars["--" <> variable]))}

        {group, object([{"$type", type} | values])}
      end

    object(
      [
        {"$extensions", object([{@extension, meta}])},
        {"color", object([{"$type", "color"} | colors])}
      ] ++ shape
    )
  end

  defp color_value("#" <> hex = color) do
    <<r, g, b>> = Base.decode16!(hex, case: :lower)

    object([
      {"colorSpace", "srgb"},
      {"components", Enum.map([r, g, b], &Float.round(&1 / 255, 6))},
      {"hex", color}
    ])
  end

  defp color_value(color) do
    {l, c, h} = Color.channels(color)

    object([
      {"colorSpace", "oklch"},
      {"components", [Float.round(l, 5), c, h]},
      {"hex", Color.to_hex(color)}
    ])
  end

  defp shape_value("number", value), do: String.to_integer(value)

  defp shape_value("dimension", value) do
    {number, unit} = Float.parse(value)
    object([{"value", compact(number)}, {"unit", unit}])
  end

  defp font_group(fonts) do
    tokens =
      for role <- fonts.roles do
        families =
          role.family
          |> Fonts.stack(role.token)
          |> String.split(", ")
          |> Enum.map(&String.trim(&1, "\""))

        {role.token, object([{"$value", families}, {"$description", role.usage}])}
      end

    object([{"$type", "fontFamily"} | tokens])
  end

  defp typography_group(typography) do
    tokens =
      for step <- TypeScale.steps(typography) do
        role = if step.heading?, do: "display", else: "sans"

        value =
          object([
            {"fontFamily", "{font.#{role}}"},
            {"fontSize", object([{"value", compact(step.size)}, {"unit", "rem"}])},
            {"fontWeight", if(step.heading?, do: 700, else: 400)},
            {"letterSpacing",
             object([
               {"value", compact(Float.round(step.tracking * step.size, 4))},
               {"unit", "rem"}
             ])},
            {"lineHeight", step.line_height}
          ])

        {"text-#{step.name}", token(value)}
      end

    object([{"$type", "typography"} | tokens])
  end

  defp read(data) do
    settings = get(data, ["$extensions", @extension])
    themes = data |> get(["themes"]) |> pairs("themes")
    check(length(themes) in 1..Model.max_themes(), "themes")

    themes = Enum.map(themes, fn {name, group} -> read_theme(name, group) end)
    check(Enum.count(themes, & &1.default) == 1, "themes (um tema padrão)")
    check(Enum.count(themes, & &1.prefersdark) <= 1, "themes (um tema escuro preferido)")

    %Model{
      themes: themes,
      fonts: read_fonts(settings),
      typography: read_typography(get(settings, ["typography"])),
      logo: read_logo(settings["logo"])
    }
  end

  defp read_theme(name, group) do
    path = "themes.#{name}"
    check(Theme.valid_name?(name), path)
    meta = get(group, ["$extensions", @extension])
    scheme = meta["colorScheme"]
    check(scheme in ~w(light dark), path <> ".colorScheme")

    theme =
      Enum.reduce(Theme.colors(), Theme.new(name, scheme), fn color, theme ->
        value = read_color(get(group, ["color", color, "$value"]), "#{path}.color.#{color}")
        put_in(theme.vars["--color-" <> color], value)
      end)

    theme =
      Enum.reduce(@shape, theme, fn {key, type, tokens}, theme ->
        Enum.reduce(tokens, theme, fn {name, variable}, theme ->
          value = read_shape(type, get(group, [key, name, "$value"]))
          check(value in Theme.options(variable), "#{path}.#{key}.#{name}")
          put_in(theme.vars["--" <> variable], value)
        end)
      end)

    %{theme | default: meta["default"] == true, prefersdark: meta["prefersDark"] == true}
  end

  defp read_color(value, path) do
    color = value && color_string(value["colorSpace"], value["components"], path)

    case color && Color.normalize(color) do
      {:ok, color} -> color
      _ -> throw({:invalid, path})
    end
  end

  defp color_string("srgb", [r, g, b] = channels, path) do
    check(Enum.all?(channels, &(is_number(&1) and &1 >= 0 and &1 <= 1)), path)
    "#" <> Base.encode16(:binary.list_to_bin(Enum.map([r, g, b], &round(&1 * 255))), case: :lower)
  end

  defp color_string("oklch", [l, c, h] = channels, path) do
    check(Enum.all?(channels, &(is_number(&1) and &1 >= 0)), path)
    Color.oklch(l, c, h)
  end

  defp color_string(_space, _components, _path), do: nil

  defp read_shape("number", value) when is_integer(value), do: Integer.to_string(value)

  defp read_shape("dimension", %{values: _} = value) do
    case {value["value"], value["unit"]} do
      {number, unit} when is_number(number) and unit in ~w(px rem) ->
        Color.number(number, 5) <> unit

      _ ->
        nil
    end
  end

  defp read_shape(_type, _value), do: nil

  defp read_fonts(settings) do
    families =
      for family <- list(settings["families"], "families") do
        name = Fonts.sanitize_family(family["name"])
        check(name != "" and name not in Fonts.system_families(), "families.name")
        check(family["source"] in ~w(upload google), "families.source")

        faces = Enum.map(list(family["faces"], "families.faces"), &read_face/1)
        %{name: name, source: family["source"], faces: faces}
      end

    fonts =
      Enum.reduce(families, Fonts.default(), fn family, fonts ->
        Enum.reduce(family.faces, fonts, &Fonts.add_face(&2, family.name, family.source, &1))
      end)

    roles =
      for role <- list(settings["roles"], "roles") do
        check(Fonts.valid_token?(role["token"]), "roles.token")
        check(Fonts.known?(fonts, role["family"]), "roles.family")
        Fonts.role(role["token"], role["family"], role["usage"])
      end

    tokens = Enum.map(roles, & &1.token)
    check(Enum.take(tokens, 3) == Fonts.fixed_tokens() and tokens == Enum.uniq(tokens), "roles")

    %{fonts | roles: roles}
  end

  defp read_face(face) do
    file = face["file"]
    weight = face["weight"]
    range = face["unicodeRange"]
    check(Fonts.valid_file?(file), "faces.file")
    check(is_binary(weight) and weight =~ ~r/\A[1-9]\d{0,2}( [1-9]\d{0,2})?\z/, "faces.weight")
    check(face["style"] in ~w(normal italic), "faces.style")
    check(range == nil or range =~ ~r/\A[Uu0-9A-Fa-f+?, -]+\z/, "faces.unicodeRange")

    %{file: file, weight: weight, style: face["style"], range: range}
  end

  defp read_typography(data) do
    default = TypeScale.default()

    typography =
      default
      |> TypeScale.put(:base, data["base"])
      |> TypeScale.put(:scale, data["scale"])
      |> TypeScale.put(:line_height, data["lineHeight"])
      |> TypeScale.put(:tracking, data["headingTracking"])

    written =
      object([
        {"base", typography.base},
        {"scale", typography.scale},
        {"lineHeight", typography.line_height},
        {"headingTracking", typography.tracking}
      ])

    check(Enum.all?(written, fn {key, value} -> data[key] == value end), "typography")
    typography
  end

  defp read_logo(nil), do: nil

  defp read_logo(logo) do
    with "logo-projeto." <> ext <- logo["file"],
         true <- ext in Logo.extensions(),
         digest when is_binary(digest) <- logo["sha256"],
         true <- digest =~ ~r/\A[0-9a-f]{64}\z/ do
      %{ext: ext, digest: digest}
    else
      _ -> throw({:invalid, "logo"})
    end
  end

  defp object(pairs), do: Jason.OrderedObject.new(pairs)
  defp token(value), do: object([{"$value", value}])

  defp compact(number) do
    if number == trunc(number), do: trunc(number), else: number
  end

  defp get(data, keys) do
    Enum.reduce(keys, data, fn
      key, %Jason.OrderedObject{} = data ->
        data[key] || throw({:invalid, Enum.join(keys, ".")})

      _key, _data ->
        throw({:invalid, Enum.join(keys, ".")})
    end)
  end

  defp pairs(%Jason.OrderedObject{values: values}, _path), do: values
  defp pairs(_data, path), do: throw({:invalid, path})

  defp list(value, path) do
    check(is_list(value) and length(value) <= 60, path)
    check(Enum.all?(value, &match?(%Jason.OrderedObject{}, &1)), path)
    value
  end

  defp check(true, _path), do: :ok
  defp check(_, path), do: throw({:invalid, path})
end
