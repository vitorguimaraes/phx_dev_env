defmodule __APP_WEB_MODULE__.DesignSystem.Save do
  @moduledoc """
  "Salvar": writes the design system to the project. `plan/2` says which files would change and
  `apply_changes/3` writes them, restoring everything when the CSS does not compile.

  Paths are built from fixed folders and validated names, never from what was typed.
  """
  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.CSS
  alias __APP_WEB_MODULE__.DesignSystem.Documents
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Logo
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.Tokens

  @css_section {"/* design-system:inicio (trecho do /design-system: não edite) */",
                "/* design-system:fim */"}
  @markdown_section {"<!-- design-system:inicio -->", "<!-- design-system:fim -->"}

  # a theme written outside theme.css would override the saved one
  @theme_plugin ~r/@plugin\s+"[^"]*daisyui(?:-|\/)theme"/

  @doc """
  The files that "Salvar" would create, change or delete, or why it cannot save.
  """
  def plan(model, root) do
    with :ok <- check_values(model),
         tokens = Tokens.encode(model),
         :ok <- check_tokens(tokens),
         {:ok, app_css} <- app_css(root),
         {:ok, fonts} <- fonts(model, root),
         {:ok, logo} <- logo(model, root) do
      files =
        [
          {"design/tokens.json", tokens},
          {"assets/css/theme.css", CSS.theme_css(model)},
          {"assets/css/app.css", app_css}
        ] ++
          fonts ++
          logo ++
          Documents.files(model, written_by_hand(root)) ++
          [
            {"design/DECISOES.md", decisions(model, root)},
            {"AGENTS.md", agents(root)}
          ]

      {:ok, Enum.flat_map(files, &change(&1, root))}
    end
  end

  @doc """
  Writes the changes. When the CSS changed, `compiler.(root)` must return `:ok`; otherwise the
  previous files come back and the result is `{:error, output}`.
  """
  # sobelow_skip ["Traversal.FileModule"]
  def apply_changes(changes, root, compiler \\ &compile/1) do
    before = Map.new(changes, &{&1.path, read(root, &1.path)})
    Enum.each(changes, &stash(&1, root, before))
    Enum.each(changes, &write(root, &1.path, &1.content))

    css? = Enum.any?(changes, &String.starts_with?(&1.path, "assets/css/"))

    case (css? && compiler.(root)) || :ok do
      :ok ->
        :ok

      {:error, output} ->
        Enum.each(before, fn {path, content} -> write(root, path, content) end)
        {:error, output}
    end
  end

  @doc """
  Compiles the application's CSS with its Tailwind configuration, to a temporary file.
  """
  # sobelow_skip ["CI.System", "Traversal.FileModule"]
  def compile(root) do
    config = Application.get_env(:tailwind, :__APP__, [])

    env =
      for {name, value} <- config[:env] || %{}, do: {name, value |> List.wrap() |> Enum.join(":")}

    File.mkdir_p!(Path.join(root, "tmp/design_system"))
    args = ["--input=assets/css/app.css", "--output=tmp/design_system/check.css"]

    case System.cmd(Tailwind.bin_path(), args, cd: root, env: env, stderr_to_stdout: true) do
      {_output, 0} -> :ok
      {output, _} -> {:error, output}
    end
  rescue
    error -> {:error, "Não foi possível rodar o Tailwind: " <> Exception.message(error)}
  end

  # only names, colors and options that can go into the CSS as they are
  defp check_values(model) do
    invalid =
      for theme <- model.themes,
          color <- Theme.colors(),
          Color.normalize(theme.vars["--color-" <> color]) == :error,
          do: "#{theme.name}, #{color}"

    invalid =
      invalid ++
        for theme <- model.themes,
            name <- Theme.shape_names(),
            theme.vars["--" <> name] not in Theme.options(name),
            do: "#{theme.name}, #{name}"

    case invalid do
      [] -> :ok
      [first | _] -> {:error, "Há um valor inválido em #{first}."}
    end
  end

  # the file must read back, which validates the rest
  defp check_tokens(tokens) do
    case Tokens.decode(tokens) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, "Há um valor inválido: #{reason}."}
    end
  end

  defp app_css(root) do
    css = read(root, "assets/css/app.css") || ""
    {first, last} = @css_section
    section = "#{first}\n@import \"./theme.css\";\n#{last}"

    updated =
      case replace_section(css, @css_section, section) do
        nil -> insert_after_imports(css, section)
        updated -> updated
      end

    if String.replace(updated, section, "") =~ @theme_plugin,
      do:
        {:error,
         "assets/css/app.css tem um tema daisyUI fora do trecho do gerador. Apague o bloco " <>
           "@plugin \"daisyui/theme\" antes de salvar."},
      else: {:ok, updated}
  end

  defp insert_after_imports(css, section) do
    lines = String.split(css, "\n")

    last_import =
      lines
      |> Enum.with_index()
      |> Enum.filter(fn {line, _} -> String.starts_with?(line, "@import") end)
      |> List.last()

    index = if last_import, do: elem(last_import, 1) + 1, else: 0

    lines |> List.insert_at(index, section) |> Enum.join("\n")
  end

  # the files of the fonts in use, and the ones of the fonts that are not used anymore
  defp fonts(model, root) do
    used = Fonts.used_files(model.fonts)

    result =
      Enum.reduce_while(used, {:ok, []}, fn file, {:ok, files} ->
        case Fonts.locate(root, file) do
          nil -> {:halt, {:error, "Falta o arquivo da fonte #{file}: envie de novo."}}
          path -> {:cont, {:ok, [{"priv/static/fonts/#{file}", File.read!(path)} | files]}}
        end
      end)

    with {:ok, files} <- result do
      removed = for file <- previous_files(root) -- used, do: {"priv/static/fonts/#{file}", nil}
      {:ok, Enum.reverse(files) ++ removed}
    end
  end

  # only the files that the saved theme.css loads were written by the generator
  defp previous_files(root) do
    css = read(root, "assets/css/theme.css") || ""

    ~r/url\("\/fonts\/([^"]+)"\)/
    |> Regex.scan(css, capture: :all_but_first)
    |> List.flatten()
    |> Enum.filter(&Fonts.valid_file?/1)
    |> Enum.uniq()
  end

  defp logo(%{logo: nil}, root), do: {:ok, other_logos(root, nil)}

  defp logo(%{logo: logo}, root) do
    case Logo.locate(root, logo) do
      nil ->
        {:error, "Falta o arquivo do logo: envie de novo."}

      path ->
        name = Logo.file_name(logo)
        {:ok, [{"priv/static/images/#{name}", File.read!(path)} | other_logos(root, name)]}
    end
  end

  defp other_logos(root, keep) do
    for ext <- Logo.extensions(),
        name = "logo-projeto.#{ext}",
        name != keep and File.exists?(Path.join(root, "priv/static/images/#{name}")),
        do: {"priv/static/images/#{name}", nil}
  end

  # component files that the generator did not write
  # sobelow_skip ["Traversal.FileModule"]
  defp written_by_hand(root) do
    known = MapSet.new(__APP_WEB_MODULE__.DesignSystem.Catalog.all(), & &1.id)

    case File.ls(Path.join(root, "design/componentes")) do
      {:ok, files} ->
        files
        |> Enum.filter(&(Path.extname(&1) == ".md"))
        |> Enum.map(&Path.rootname/1)
        |> Enum.reject(&(&1 in known))
        |> Enum.sort()

      {:error, _} ->
        []
    end
  end

  defp decisions(model, root) do
    {first, last} = @markdown_section
    section = "#{first}\n#{Documents.decisions(model)}#{last}"

    case read(root, "design/DECISOES.md") do
      nil ->
        "# Decisões do design system\n\n" <>
          "Anote as suas fora do trecho entre os marcadores, que o /design-system reescreve.\n\n" <>
          section <> "\n"

      text ->
        replace_section(text, @markdown_section, section) || append(text, section)
    end
  end

  defp agents(root) do
    {first, last} = @markdown_section
    section = "#{first}\n#{Documents.interface()}#{last}"
    text = read(root, "AGENTS.md") || ""

    replace_section(text, @markdown_section, section) || append(text, section)
  end

  defp append("", section), do: section <> "\n"
  defp append(text, section), do: String.trim_trailing(text) <> "\n\n" <> section <> "\n"

  # nil when the text has no section
  defp replace_section(text, {first, last}, section) do
    with [before, rest] <- String.split(text, first, parts: 2),
         [_old, after_] <- String.split(rest, last, parts: 2) do
      before <> section <> after_
    else
      _ -> nil
    end
  end

  defp change({path, content}, root) do
    case {read(root, path), content} do
      {same, same} -> []
      {nil, content} -> [%{path: path, action: :create, content: content}]
      {_, nil} -> [%{path: path, action: :delete, content: nil}]
      {_, content} -> [%{path: path, action: :change, content: content}]
    end
  end

  # a font that leaves the application stays available in the generator
  # sobelow_skip ["Traversal.FileModule"]
  defp stash(%{action: :delete, path: "priv/static/fonts/" <> file = path}, root, before) do
    File.mkdir_p!(Fonts.staging_dir(root))
    File.write!(Path.join(Fonts.staging_dir(root), file), Map.fetch!(before, path))
  end

  defp stash(_change, _root, _before), do: :ok

  # sobelow_skip ["Traversal.FileModule"]
  defp read(root, path) do
    case File.read(Path.join(root, path)) do
      {:ok, content} -> content
      {:error, _} -> nil
    end
  end

  # sobelow_skip ["Traversal.FileModule"]
  defp write(root, path, nil), do: File.rm(Path.join(root, path))

  # sobelow_skip ["Traversal.FileModule"]
  defp write(root, path, content) do
    full = Path.join(root, path)
    File.mkdir_p!(Path.dirname(full))
    File.write!(full, content)
  end
end
