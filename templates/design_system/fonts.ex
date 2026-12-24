defmodule __APP_WEB_MODULE__.DesignSystem.Fonts do
  @moduledoc """
  The fonts of the design system: the `roles`, each a `--font-<token>` of Tailwind (the
  `font-<token>` class) with its family and when to use it, and the `families` with files,
  uploaded or downloaded from Google Fonts. System families need no file.

  New files wait in `tmp/design_system/fonts/` until "Salvar" copies the ones in use to
  `priv/static/fonts/`.
  """

  # the roles every design system has: token, label and when to use it
  @fixed [
    {"sans", "Texto", "Interface e texto corrido: parágrafos, campos, botões e tabelas"},
    {"display", "Títulos", "Títulos de página e de seção"},
    {"mono", "Código", "Código, identificadores e valores que precisam alinhar"}
  ]

  # families of the operating system, with no file to download
  @system [
    {"System sans", "ui-sans-serif, system-ui, sans-serif"},
    {"System serif", "ui-serif, Georgia, serif"},
    {"System mono", "ui-monospace, SFMono-Regular, Menlo, monospace"}
  ]

  # suggestions of the Google Fonts field; any other family name can be typed
  @suggestions [
    "Inter",
    "Roboto",
    "Open Sans",
    "Lato",
    "Montserrat",
    "Poppins",
    "Source Sans 3",
    "Noto Sans",
    "Nunito",
    "Work Sans",
    "DM Sans",
    "Manrope",
    "Figtree",
    "Plus Jakarta Sans",
    "IBM Plex Sans",
    "Raleway",
    "Space Grotesk",
    "Outfit",
    "Merriweather",
    "Playfair Display",
    "Lora",
    "Source Serif 4",
    "Libre Baskerville",
    "JetBrains Mono",
    "Fira Code",
    "Source Code Pro",
    "IBM Plex Mono",
    "Roboto Mono"
  ]

  @weight_options [100, 200, 300, 400, 500, 600, 700, 800, 900]
  # the weights that the components ask for: 600 (buttons, titles) and 700 (table headers)
  @component_weights [600, 700]

  # names taken by the fixed roles and by Tailwind's font weight classes (font-bold, ...)
  @reserved ~w(sans display mono thin extralight light normal medium semibold bold extrabold black)

  @weights %{
    "thin" => "100",
    "hairline" => "100",
    "extralight" => "200",
    "ultralight" => "200",
    "light" => "300",
    "regular" => "400",
    "normal" => "400",
    "book" => "400",
    "medium" => "500",
    "semibold" => "600",
    "demibold" => "600",
    "bold" => "700",
    "extrabold" => "800",
    "ultrabold" => "800",
    "black" => "900",
    "heavy" => "900"
  }

  # longest first: "extrabold" also contains "bold"
  @weight_names @weights |> Map.keys() |> Enum.sort_by(&(-String.length(&1)))

  # a word of a file name that is not part of the family
  @marker ~r/\A(thin|hairline|extra|ultra|light|regular|normal|book|medium|semi|demi|bold|black|heavy|italic|variable|vf\z|wght|opsz|latin|roman|[1-9]00)/

  @file_name ~r/\A[a-z0-9][a-z0-9-]{0,100}\.(woff2|woff|ttf|otf)\z/
  @formats %{"woff2" => "woff2", "woff" => "woff", "ttf" => "truetype", "otf" => "opentype"}
  @max_bytes 5_000_000

  @google_css "https://fonts.googleapis.com/css2"
  @google_files "https://fonts.gstatic.com/"
  # Google answers with WOFF2 only to browsers that read it
  @user_agent "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36"

  # `--font-<token>: <value>;`, with the comment just before it
  @declaration ~r/(?:\/\*\s*((?:(?!\*\/).)*?)\s*\*\/\s*)?(?<![\w-])--font-([a-z0-9]+(?:-[a-z0-9]+)*)\s*:\s*([^;]+);/s

  def fixed_tokens, do: Enum.map(@fixed, &elem(&1, 0))
  def system_families, do: Enum.map(@system, &elem(&1, 0))
  def suggestions, do: @suggestions
  def weight_options, do: @weight_options
  def max_bytes, do: @max_bytes
  def valid_file?(file), do: is_binary(file) and file =~ @file_name

  def label(token) do
    case List.keyfind(@fixed, token, 0) do
      {_, label, _} -> label
      nil -> token |> String.replace("-", " ") |> String.capitalize()
    end
  end

  def default_usage(token) do
    case List.keyfind(@fixed, token, 0) do
      {_, _, usage} -> usage
      nil -> ""
    end
  end

  @doc """
  The three fixed roles, all with system families.
  """
  def default do
    %{
      roles: for(token <- fixed_tokens(), do: role(token, default_family(token), "")),
      families: []
    }
  end

  def role(token, family, usage) do
    usage = sanitize_usage(usage)

    %{
      token: token,
      family: family,
      usage: if(usage == "", do: default_usage(token), else: usage)
    }
  end

  def family(fonts, name), do: Enum.find(fonts.families, &(&1.name == name))

  @doc """
  The families a role can use: the ones with files, then the ones of the system.
  """
  def options(fonts), do: Enum.map(fonts.families, & &1.name) ++ system_families()

  def known?(fonts, name), do: name in options(fonts)

  @doc """
  The value of `--font-<token>` for a family, with a system fallback.
  """
  def stack(family, token) do
    case List.keyfind(@system, family, 0) do
      {_, stack} ->
        stack

      nil ->
        {_, stack} = List.keyfind(@system, default_family(token), 0)
        "\"#{family}\", #{stack}"
    end
  end

  def put_role(fonts, token, family, usage) do
    roles =
      Enum.map(fonts.roles, fn
        %{token: ^token} = current ->
          family = if known?(fonts, family), do: family, else: current.family
          role(token, family, usage)

        current ->
          current
      end)

    %{fonts | roles: roles}
  end

  @doc """
  Adds a role, e.g. "Assinatura" becomes `--font-assinatura` and the `font-assinatura` class.
  """
  def add_role(fonts, name) do
    token = name |> slug() |> String.slice(0, 30) |> String.trim("-")

    cond do
      not valid_token?(token) ->
        {:error, "Dê um nome que comece com uma letra."}

      token in @reserved or Enum.any?(fonts.roles, &(&1.token == token)) ->
        {:error, "O nome \"#{token}\" já está em uso."}

      true ->
        {:ok, %{fonts | roles: fonts.roles ++ [role(token, "System sans", "")]}}
    end
  end

  def valid_token?(token), do: is_binary(token) and token =~ ~r/\A[a-z][a-z0-9-]{0,29}\z/

  def remove_role(fonts, token) do
    if token in fixed_tokens(),
      do: fonts,
      else: %{fonts | roles: Enum.reject(fonts.roles, &(&1.token == token))}
  end

  @doc """
  Adds or replaces the face of a file in a family.
  """
  def add_face(fonts, family_name, source, face) do
    fonts = delete_face(fonts, face.file, keep_roles: true)

    families =
      case family(fonts, family_name) do
        nil ->
          [%{name: family_name, source: source, faces: [face]} | fonts.families]

        found ->
          updated = %{found | faces: [face | found.faces]}
          Enum.map(fonts.families, &if(&1.name == family_name, do: updated, else: &1))
      end

    %{fonts | families: sort(families)}
  end

  @doc """
  Removes the face of a file. A family left with no face goes, and its roles go back to a
  system family.
  """
  def delete_face(fonts, file, options \\ []) do
    families =
      Enum.map(fonts.families, fn family ->
        %{family | faces: Enum.reject(family.faces, &(&1.file == file))}
      end)

    {empty, families} = Enum.split_with(families, &(&1.faces == []))
    fonts = %{fonts | families: families}

    if options[:keep_roles],
      do: fonts,
      else: Enum.reduce(empty, fonts, &reset_roles(&2, &1.name))
  end

  @doc """
  Corrects the family, weight or style read from the name of an uploaded file.
  """
  def put_face(fonts, file, params) do
    case Enum.find(fonts.families, &Enum.any?(&1.faces, fn face -> face.file == file end)) do
      nil -> fonts
      family -> update_face(fonts, family, Enum.find(family.faces, &(&1.file == file)), params)
    end
  end

  defp update_face(fonts, family, face, params) do
    name = present(sanitize_family(params["family"]), family.name)
    name = if name in system_families(), do: family.name, else: name

    face = %{
      face
      | weight: valid(params["weight"], ~r/\A[1-9]\d{0,2}( [1-9]\d{0,2})?\z/, face.weight),
        style: valid(params["style"], ~r/\A(normal|italic)\z/, face.style)
    }

    fonts |> add_face(name, family.source, face) |> follow_rename(family.name, name)
  end

  @doc """
  The families with files used by a role: the ones the application ships.
  """
  def used(fonts) do
    names = MapSet.new(fonts.roles, & &1.family)
    Enum.filter(fonts.families, &(&1.name in names))
  end

  def used_files(fonts), do: for(family <- used(fonts), face <- family.faces, do: face.file)

  @doc """
  The weights that the components ask for and the family has no file for, as
  `{weight, how, used}`, with the weight that shows instead:

    * `:stand_in` - a medium or semibold file takes the place of the extra bold or black one
      that the browser would pick (see `face_css/2`)
    * `:shows` - the browser picks that file
    * `:faux` - there is no file that bold: the browser thickens a lighter one
  """
  def missing_weights(%{faces: faces}) do
    faces =
      case Enum.filter(faces, &(&1.style == "normal")) do
        [] -> faces
        normal -> normal
      end

    for weight <- @component_weights,
        {how, used} <- [substitute(faces, weight)],
        do: {weight, how, used}
  end

  @doc """
  The `@font-face` rules of the families, with the URL of each file given by `url`. A family with
  no semibold or bold file gets one more rule, so that a heavy file is not used in their place.
  """
  def face_css(families, url \\ &"/fonts/#{&1}") do
    Enum.map_join(
      for(family <- families, face <- family.faces ++ stand_ins(family), do: {family.name, face}),
      "\n",
      fn {name, face} ->
        format = Map.fetch!(@formats, face.file |> Path.extname() |> String.trim_leading("."))
        range = if face.range, do: "  unicode-range: #{face.range};\n", else: ""

        """
        @font-face {
          font-family: "#{name}";
          src: url("#{url.(face.file)}") format("#{format}");
          font-weight: #{face.weight};
          font-style: #{face.style};
          font-display: swap;
        #{range}}
        """
      end
    )
  end

  @doc """
  The fonts of a CSS source, such as the `theme.css` written by `run.sh`; only the files that
  `exists?` finds are kept.
  """
  def from_css(css, exists?) do
    faces =
      for [_, body] <- Regex.scan(~r/@font-face\s*\{([^}]*)\}/, css),
          {name, face} <- [css_face(body)],
          valid_file?(face.file) and exists?.(face.file),
          do: {name, face}

    fonts =
      faces
      # a file is listed again for the weights it stands in for: its first rule is its own
      |> Enum.uniq_by(fn {_name, face} -> face.file end)
      |> Enum.reduce(default(), fn {name, face}, fonts ->
        add_face(fonts, name, "upload", face)
      end)

    declared =
      for [_, block] <- Regex.scan(~r/@theme[^{;]*\{([^}]*)\}/, css),
          [_, usage, token, value] <- Regex.scan(@declaration, block),
          valid_token?(token) and not String.starts_with?(token, ["weight-", "feature-"]),
          do: {token, family_of(value), usage}

    Enum.reduce(declared, fonts, fn {token, family, usage}, fonts ->
      family = if known?(fonts, family), do: family, else: default_family(token)

      if Enum.any?(fonts.roles, &(&1.token == token)),
        do: put_role(fonts, token, family, usage),
        else: %{fonts | roles: fonts.roles ++ [role(token, family, usage)]}
    end)
  end

  def staging_dir(root), do: Path.join(root, "tmp/design_system/fonts")
  def saved_dir(root), do: Path.join(root, "priv/static/fonts")

  @doc """
  Where a font file is: waiting to be saved, or already in the application.
  """
  def locate(root, file) do
    cond do
      not valid_file?(file) -> nil
      File.regular?(Path.join(staging_dir(root), file)) -> Path.join(staging_dir(root), file)
      File.regular?(Path.join(saved_dir(root), file)) -> Path.join(saved_dir(root), file)
      true -> nil
    end
  end

  @doc """
  Keeps an uploaded file, only if its content is WOFF2 or TTF: the extension follows the
  content, not the name it came with. Returns the family and face read from its name.
  """
  def store(root, client_name, source) do
    content = File.read!(source)
    type = font_type(content)

    if type && byte_size(content) <= @max_bytes do
      name = client_name |> Path.basename() |> Path.rootname() |> slug() |> present("font")
      file = stage(root, String.slice(name, 0, 60), type, content)
      info = infer(client_name)
      {:ok, info.family, %{file: file, weight: info.weight, style: info.style, range: nil}}
    else
      {:error, "#{client_name} não é uma fonte WOFF2 ou TTF de até 5 MB."}
    end
  end

  # the first bytes of a WOFF2 and of the two kinds of TrueType header
  defp font_type("wOF2" <> _), do: "woff2"
  defp font_type(<<0, 1, 0, 0, _::binary>>), do: "ttf"
  defp font_type("true" <> _), do: "ttf"
  defp font_type(_content), do: nil

  @doc """
  Downloads the Latin subsets of a Google Fonts family. `request` are extra options of `Req`.
  """
  def google(root, family, weights, italic?, request \\ []) do
    family = String.trim(family)
    weights = weights |> Enum.filter(&(&1 in @weight_options)) |> Enum.sort()

    cond do
      not (family =~ ~r/\A[A-Za-z0-9][A-Za-z0-9 ]{0,40}\z/) ->
        {:error, "Nome de fonte inválido: use letras, números e espaços."}

      family in system_families() ->
        {:error, "Esse nome é de uma fonte do sistema."}

      weights == [] ->
        {:error, "Escolha pelo menos um peso."}

      true ->
        download_family(root, family, weights, italic?, request)
    end
  end

  @doc """
  Family, weight and style from a file name such as `PlayfairDisplay-BoldItalic.woff2`.
  """
  def infer(file) do
    [first | rest] =
      case file
           |> Path.basename()
           |> Path.rootname()
           |> String.split(~r/[^\p{L}\p{N}]+/u, trim: true) do
        [] -> ["Font"]
        words -> words
      end

    {family, markers} = Enum.split_while(rest, &(not (String.downcase(&1) =~ @marker)))
    markers = markers |> Enum.join() |> String.downcase()

    %{
      family: [first | family] |> Enum.map_join(" ", &spaced/1) |> sanitize_family(),
      weight: weight(markers),
      style: if(markers =~ "italic", do: "italic", else: "normal")
    }
  end

  @doc """
  A family name that can go into a CSS string.
  """
  def sanitize_family(family) when is_binary(family),
    do:
      family |> String.replace(~r/[^\p{L}\p{N} _.-]/u, "") |> String.trim() |> String.slice(0, 60)

  def sanitize_family(_family), do: ""

  # it goes into a CSS comment and into Markdown
  def sanitize_usage(usage) when is_binary(usage) do
    usage
    |> String.replace(~r/[{}<>|`\r\n]|\*\/|\/\*/, " ")
    |> String.replace("--", "—")
    |> String.trim()
    |> String.slice(0, 200)
  end

  def sanitize_usage(_usage), do: ""

  # the copies of the faces that answer for the semibold and bold weights the family lacks
  defp stand_ins(%{faces: faces}) do
    faces
    |> Enum.group_by(& &1.style)
    |> Enum.sort()
    |> Enum.flat_map(fn {_style, faces} -> style_stand_ins(faces) end)
  end

  defp style_stand_ins(faces) do
    missing =
      for weight <- @component_weights,
          {:stand_in, used} <- [substitute(faces, weight)],
          do: {used, weight}

    missing
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
    |> Enum.flat_map(&copies(faces, &1))
  end

  defp copies(faces, {used, weights}) do
    range = weights |> Enum.min_max() |> weight_range()
    for face <- faces, elem(bounds(face), 1) == used, do: %{face | weight: range}
  end

  # what shows when `weight` is asked for and no face has it, or nil. It follows the font matching
  # of CSS above 500: the next heavier face, else the next lighter one
  defp substitute(faces, weight) do
    bounds = Enum.map(faces, &bounds/1)
    heavier = Enum.min(for({min, _} <- bounds, min > weight, do: min), fn -> nil end)
    lighter = Enum.max(for({_, max} <- bounds, max < weight, do: max), fn -> nil end)

    if Enum.any?(bounds, fn {min, max} -> weight >= min and weight <= max end),
      do: nil,
      else: fallback(heavier, lighter)
  end

  # an extra bold or black file gives way to a medium or semibold one
  defp fallback(heavier, lighter)
       when is_integer(heavier) and heavier >= 800 and is_integer(lighter) and lighter >= 500,
       do: {:stand_in, lighter}

  defp fallback(nil, lighter) when lighter >= 600, do: {:shows, lighter}
  defp fallback(nil, lighter), do: {:faux, lighter}
  defp fallback(heavier, _lighter), do: {:shows, heavier}

  defp bounds(face) do
    case face.weight |> String.split() |> Enum.map(&String.to_integer/1) do
      [weight] -> {weight, weight}
      [min, max] -> {min, max}
    end
  end

  defp weight_range({weight, weight}), do: "#{weight}"
  defp weight_range({min, max}), do: "#{min} #{max}"

  defp download_family(root, family, weights, italic?, request) do
    axis =
      if italic? do
        "ital,wght@" <> Enum.map_join(for(i <- [0, 1], w <- weights, do: "#{i},#{w}"), ";", & &1)
      else
        "wght@" <> Enum.join(weights, ";")
      end

    url = "#{@google_css}?family=#{String.replace(family, " ", "+")}:#{axis}&display=swap"

    with {:ok, css} <- get(url, request),
         [_ | _] = faces <- google_faces(css),
         {:ok, faces} <- download_faces(root, family, faces, request) do
      {:ok, family, faces}
    else
      [] -> {:error, "O Google Fonts não devolveu arquivos para #{family}."}
      {:error, reason} -> {:error, "#{family}: #{reason}"}
    end
  end

  # one face per file: a variable font repeats the same file for each weight
  defp google_faces(css) do
    blocks = Regex.scan(~r/\/\*\s*([a-z-]+)\s*\*\/\s*@font-face\s*\{([^}]*)\}/, css)

    faces =
      for [_, subset, body] <- blocks,
          subset in ~w(latin latin-ext),
          [_, url] <- [Regex.run(~r/url\(([^)\s]+\.woff2)\)/, body)],
          String.starts_with?(url, @google_files),
          weight = descriptor(body, "font-weight") || "400",
          style = descriptor(body, "font-style") || "normal",
          weight =~ ~r/\A\d{1,3}( \d{1,3})?\z/ and style in ~w(normal italic) do
        %{url: url, subset: subset, weight: weight, style: style, range: range(body)}
      end

    faces
    |> Enum.group_by(& &1.url)
    |> Enum.map(fn {_url, [first | _] = same} ->
      weights = same |> Enum.flat_map(&String.split(&1.weight)) |> Enum.map(&String.to_integer/1)
      {min, max} = Enum.min_max(weights)
      %{first | weight: if(min == max, do: "#{min}", else: "#{min} #{max}")}
    end)
    |> Enum.sort_by(&{&1.style, &1.weight, &1.subset})
  end

  defp download_faces(root, family, faces, request) do
    Enum.reduce_while(faces, {:ok, []}, fn face, {:ok, done} ->
      case get(face.url, request) do
        {:ok, "wOF2" <> _ = content} when byte_size(content) <= @max_bytes ->
          weight = String.replace(face.weight, " ", "-")
          name = "#{slug(family)}-#{face.subset}-#{weight}-#{face.style}"
          file = stage(root, name, "woff2", content)
          stored = %{file: file, weight: face.weight, style: face.style, range: face.range}
          {:cont, {:ok, done ++ [stored]}}

        {:ok, _} ->
          {:halt, {:error, "o arquivo baixado não é WOFF2."}}

        error ->
          {:halt, error}
      end
    end)
  end

  defp get(url, request) do
    options =
      [headers: [{"user-agent", @user_agent}], decode_body: false, retry: false] ++ request

    case Req.get(url, options) do
      {:ok, %{status: 200, body: body}} when is_binary(body) ->
        {:ok, body}

      {:ok, %{status: status}} ->
        {:error,
         "o Google Fonts respondeu #{status}. Confira o nome e se a família tem os pesos pedidos."}

      {:error, exception} ->
        {:error, "falha na conexão: #{Exception.message(exception)}"}
    end
  end

  # the same content keeps its name; another file with the name gets a number
  # the name is a slug and the folder is fixed
  # sobelow_skip ["Traversal.FileModule"]
  defp stage(root, name, type, content, number \\ 1) do
    suffix = if number == 1, do: "", else: "-#{number}"
    file = "#{name}#{suffix}.#{type}"

    case locate(root, file) do
      nil ->
        File.mkdir_p!(staging_dir(root))
        File.write!(Path.join(staging_dir(root), file), content)
        file

      path ->
        if File.read!(path) == content,
          do: file,
          else: stage(root, name, type, content, number + 1)
    end
  end

  defp css_face(body) do
    with [_, family] <- Regex.run(~r/font-family\s*:\s*["']?([^"';]+)/, body),
         [_, file] <- Regex.run(~r/url\(\s*["']?\/fonts\/([a-z0-9.-]+)/, body) do
      face = %{
        file: file,
        weight:
          valid(descriptor(body, "font-weight"), ~r/\A[1-9]\d{0,2}( [1-9]\d{0,2})?\z/, "400"),
        style: valid(descriptor(body, "font-style"), ~r/\A(normal|italic)\z/, "normal"),
        range: range(body)
      }

      {sanitize_family(family), face}
    else
      nil -> {"", %{file: "", weight: "400", style: "normal", range: nil}}
    end
  end

  defp descriptor(body, name) do
    case Regex.run(Regex.compile!("#{name}\\s*:\\s*([^;}]+)"), body) do
      [_, value] -> String.trim(value)
      nil -> nil
    end
  end

  defp range(body), do: valid(descriptor(body, "unicode-range"), ~r/\A[Uu0-9A-Fa-f+?, -]+\z/, nil)

  defp sort(families) do
    families
    |> Enum.map(fn family ->
      %{family | faces: Enum.sort_by(family.faces, &{&1.style != "normal", &1.weight, &1.file})}
    end)
    |> Enum.sort_by(& &1.name)
  end

  defp default_family("mono"), do: "System mono"
  defp default_family(_token), do: "System sans"

  # the first family of a font list
  defp family_of(value) do
    first =
      value |> String.split(",") |> hd() |> String.trim() |> String.trim("\"") |> String.trim("'")

    case first do
      generic when generic in ~w(ui-sans-serif system-ui sans-serif) -> "System sans"
      generic when generic in ~w(ui-serif serif) -> "System serif"
      generic when generic in ~w(ui-monospace monospace) -> "System mono"
      family -> family
    end
  end

  # the roles of a family that no longer has files follow its new name
  defp follow_rename(fonts, old, new) do
    if old != new and family(fonts, old) == nil do
      roles = Enum.map(fonts.roles, &if(&1.family == old, do: %{&1 | family: new}, else: &1))
      %{fonts | roles: roles}
    else
      fonts
    end
  end

  defp reset_roles(fonts, family) do
    roles =
      Enum.map(fonts.roles, fn
        %{family: ^family, token: token} = role -> %{role | family: default_family(token)}
        role -> role
      end)

    %{fonts | roles: roles}
  end

  defp slug(text) do
    text
    |> String.downcase()
    |> String.normalize(:nfd)
    |> String.replace(~r/\p{Mn}/u, "")
    |> String.replace(~r/[^a-z0-9]+/, "-")
    |> String.trim("-")
    |> String.slice(0, 60)
    |> String.trim("-")
  end

  # "PlayfairDisplay" to "Playfair Display", "lato" to "Lato"
  defp spaced(word) do
    word = String.replace(word, ~r/(\p{Ll})(\p{Lu})/u, "\\1 \\2")
    if word == String.downcase(word), do: String.capitalize(word), else: word
  end

  defp weight(markers) do
    cond do
      markers =~ "variable" or markers =~ "wght" -> "100 900"
      match = Regex.run(~r/[1-9]00/, markers) -> hd(match)
      name = Enum.find(@weight_names, &(markers =~ &1)) -> @weights[name]
      true -> "400"
    end
  end

  defp valid(value, pattern, default),
    do: if(is_binary(value) and value =~ pattern, do: value, else: default)

  defp present("", default), do: default
  defp present(value, _default), do: value
end
