defmodule __APP_WEB_MODULE__.DesignSystem.Model do
  @moduledoc """
  The design system being edited: the themes, the fonts, the typography and the logo. There is
  no database: it is read from `design/tokens.json` and, before the first save, from the CSS
  that `run.sh` wrote.
  """
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Logo
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.Tokens
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale

  defstruct themes: [], fonts: nil, typography: nil, logo: nil

  @max_themes 20

  def max_themes, do: @max_themes

  @doc """
  The folder of the project; the tests point it to a temporary one.
  """
  def root, do: Application.get_env(:__APP__, :design_system_root) || File.cwd!()

  @doc """
  The saved design system, `{:ok, model}`. A `tokens.json` that cannot be read gives
  `{:error, message, model_from_css}`.
  """
  def load(root) do
    case File.read(Path.join(root, "design/tokens.json")) do
      {:ok, json} ->
        case Tokens.decode(json) do
          {:ok, model} -> {:ok, complete(model, root)}
          {:error, reason} -> {:error, "design/tokens.json: #{reason}", from_css(root)}
        end

      {:error, _} ->
        {:ok, from_css(root)}
    end
  end

  @doc """
  The themes and fonts of `theme.css` (or of `app.css`).
  """
  def from_css(root) do
    css =
      ["assets/css/theme.css", "assets/css/app.css"]
      |> Enum.map(&Path.join(root, &1))
      |> Enum.find_value("", fn path -> File.exists?(path) && File.read!(path) end)

    themes =
      for %{meta: meta, variables: variables} <- Theme.blocks(css),
          Theme.valid_name?(meta["name"]) do
        theme =
          Theme.put_variables(
            Theme.new(meta["name"], scheme(meta)),
            variables,
            scheme(meta)
          )

        %{theme | default: meta["default"] == "true", prefersdark: meta["prefersdark"] == "true"}
      end

    themes =
      case themes do
        [] ->
          [
            %{Theme.new("light") | default: true},
            %{Theme.new("dark", "dark") | prefersdark: true}
          ]

        themes ->
          Enum.sort_by(themes, &(not &1.default))
      end

    fonts = Fonts.from_css(css, &(Fonts.locate(root, &1) != nil))

    complete(
      %__MODULE__{themes: flags(themes), fonts: fonts, typography: TypeScale.default()},
      root
    )
  end

  @doc """
  Drops the files that are gone and lists the uploads that are waiting, so they can still be
  chosen.
  """
  def complete(model, root) do
    fonts =
      Enum.reduce(Enum.flat_map(model.fonts.families, & &1.faces), model.fonts, fn face, fonts ->
        if Fonts.locate(root, face.file), do: fonts, else: Fonts.delete_face(fonts, face.file)
      end)

    logo = if Logo.locate(root, model.logo), do: model.logo

    %{model | fonts: add_staged(fonts, root), logo: logo}
  end

  def theme(model, name), do: Enum.find(model.themes, &(&1.name == name))

  def update_theme(model, name, fun),
    do: %{model | themes: Enum.map(model.themes, &if(&1.name == name, do: fun.(&1), else: &1))}

  @doc """
  A new theme copied from another.
  """
  def add_theme(model, name, from) do
    with :ok <- free_name(model, name),
         true <- length(model.themes) < @max_themes do
      source = theme(model, from) || hd(model.themes)
      copy = %{source | name: name, default: false, prefersdark: false}
      {:ok, %{model | themes: model.themes ++ [copy]}}
    else
      false -> {:error, "Limite de #{@max_themes} temas."}
      error -> error
    end
  end

  @doc """
  The first free name of the form `name`, `name-2`, `name-3`...
  """
  def next_name(model, name) do
    Stream.iterate(2, &(&1 + 1))
    |> Stream.map(&"#{String.slice(name, 0, 26)}-#{&1}")
    |> then(&Stream.concat([name], &1))
    |> Enum.find(&(theme(model, &1) == nil))
  end

  def rename_theme(model, name, name), do: {:ok, model}

  def rename_theme(model, old, new) do
    with :ok <- free_name(model, new) do
      {:ok, update_theme(model, old, &%{&1 | name: new})}
    end
  end

  def remove_theme(%{themes: [_]}, _name), do: {:error, "O último tema não pode ser removido."}

  def remove_theme(model, name),
    do: {:ok, %{model | themes: flags(Enum.reject(model.themes, &(&1.name == name)))}}

  @doc """
  There is exactly one default theme, and at most one preferred dark theme.
  """
  def set_default(model, name) do
    if theme(model, name),
      do: %{model | themes: Enum.map(model.themes, &%{&1 | default: &1.name == name})},
      else: model
  end

  def set_prefersdark(model, name, on?) do
    if theme(model, name) do
      themes =
        Enum.map(model.themes, fn
          %{name: ^name} = theme -> %{theme | prefersdark: on?}
          theme -> %{theme | prefersdark: theme.prefersdark and not on?}
        end)

      %{model | themes: themes}
    else
      model
    end
  end

  def set_scheme(model, name, scheme) when scheme in ~w(light dark),
    do: update_theme(model, name, &%{&1 | scheme: scheme})

  def set_scheme(model, _name, _scheme), do: model

  @doc """
  The themes of the light and dark buttons of the application's theme switcher.
  """
  def light_theme(model) do
    default = Enum.find(model.themes, hd(model.themes), & &1.default)

    if default.scheme == "light",
      do: default,
      else: Enum.find(model.themes, default, &(&1.scheme == "light"))
  end

  def dark_theme(model) do
    Enum.find(model.themes, & &1.prefersdark) ||
      Enum.find(model.themes, &(&1.scheme == "dark")) ||
      Enum.find(model.themes, hd(model.themes), & &1.default)
  end

  @doc """
  The theme to compare `theme` with: the application's theme of the other color scheme, or `nil`
  when no theme has it.
  """
  def counterpart(model, %{scheme: scheme}) do
    {other, app_theme} =
      if scheme == "light",
        do: {"dark", dark_theme(model)},
        else: {"light", light_theme(model)}

    # a light theme can be the preferred dark one, which would compare two of a kind
    if app_theme.scheme == other,
      do: app_theme,
      else: Enum.find(model.themes, &(&1.scheme == other))
  end

  @doc """
  Adds or updates the themes of an exported daisyUI CSS.
  """
  def import_css(model, css) do
    case Theme.blocks(css) do
      [] ->
        {:error, "Nenhum bloco @plugin \"daisyui/theme\" { ... } encontrado."}

      blocks ->
        Enum.reduce_while(blocks, {:ok, model, []}, &import_block/2)
    end
  end

  @doc """
  The text pairs below 4.5:1 of every theme, as `{theme_name, pair}`. The `required` ones are
  the ones the components always use as text.
  """
  def failures(model, required? \\ true) do
    for theme <- model.themes,
        pair <- Theme.contrasts(theme),
        not pair.pass and pair.required == required?,
        do: {theme.name, pair}
  end

  defp import_block(%{meta: meta, variables: variables}, {:ok, model, names}) do
    name = meta["name"]

    result =
      cond do
        not Theme.valid_name?(name) ->
          {:error, "Nome de tema inválido: #{inspect(name)}. Use minúsculas, números e hífen."}

        theme(model, name) ->
          {:ok, model}

        true ->
          add_theme(model, name, hd(model.themes).name)
      end

    case result do
      {:ok, model} -> {:cont, {:ok, apply_block(model, meta, variables), names ++ [name]}}
      error -> {:halt, error}
    end
  end

  defp apply_block(model, %{"name" => name} = meta, variables) do
    model = update_theme(model, name, &Theme.put_variables(&1, variables, meta["color-scheme"]))
    model = if meta["default"] == "true", do: set_default(model, name), else: model

    if meta["prefersdark"] == "true", do: set_prefersdark(model, name, true), else: model
  end

  defp free_name(model, name) do
    cond do
      not Theme.valid_name?(name) ->
        {:error, "Use até 30 letras minúsculas, números e hífen, começando por uma letra."}

      theme(model, name) ->
        {:error, "Já existe um tema #{name}."}

      true ->
        :ok
    end
  end

  # one default and at most one preferred dark theme
  defp flags(themes) do
    default = Enum.find(themes, hd(themes), & &1.default).name
    dark = Enum.find_value(themes, &(&1.prefersdark && &1.name))

    Enum.map(themes, &%{&1 | default: &1.name == default, prefersdark: &1.name == dark})
  end

  defp scheme(meta), do: if(meta["color-scheme"] == "dark", do: "dark", else: "light")

  # uploads not yet saved
  defp add_staged(fonts, root) do
    listed = for family <- fonts.families, face <- family.faces, into: MapSet.new(), do: face.file

    case File.ls(Fonts.staging_dir(root)) do
      {:ok, files} ->
        files
        |> Enum.sort()
        |> Enum.filter(&(Fonts.valid_file?(&1) and &1 not in listed))
        |> Enum.reduce(fonts, fn file, fonts ->
          info = Fonts.infer(file)
          face = %{file: file, weight: info.weight, style: info.style, range: nil}
          Fonts.add_face(fonts, info.family, "upload", face)
        end)

      {:error, _} ->
        fonts
    end
  end
end
