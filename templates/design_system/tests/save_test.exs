defmodule __APP_WEB_MODULE__.DesignSystem.SaveTest do
  use ExUnit.Case, async: true

  alias __APP_WEB_MODULE__.DesignSystem.Documents
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Logo
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.Save
  alias __APP_WEB_MODULE__.DesignSystem.Theme

  @theme_css """
  @font-face {
    font-family: "Lato";
    src: url("/fonts/lato-400.woff2") format("woff2");
    font-weight: 400;
    font-style: normal;
  }

  @theme static {
    --font-display: "Lato", ui-sans-serif, system-ui, sans-serif;
  }

  @plugin "daisyui/packages/bundle/daisyui-theme" {
    name: "light";
    default: true;
    prefersdark: false;
    color-scheme: "light";
    --color-base-100: #ffffff;
    --color-base-content: #111111;
    --color-primary: #3b2f91;
    --color-primary-content: #ffffff;
  }

  @plugin "daisyui/packages/bundle/daisyui-theme" {
    name: "dark";
    default: false;
    prefersdark: true;
    color-scheme: "dark";
    --color-base-100: #111111;
    --color-base-content: #eeeeee;
  }
  """

  @app_css """
  @import "tailwindcss" source(none);
  /* design-system:inicio (trecho do /design-system: não edite) */
  @import "./theme.css";
  /* design-system:fim */
  @source "../css";

  .mine { color: inherit; }
  """

  @png <<0x89, "PNG\r\n", 0x1A, "\n", "logo bytes">>

  @moduletag :tmp_dir

  setup %{tmp_dir: root} do
    for {path, content} <- [
          {"assets/css/theme.css", @theme_css},
          {"assets/css/app.css", @app_css},
          {"priv/static/fonts/lato-400.woff2", "wOF2 lato"},
          {"priv/static/fonts/Lato-OFL.txt", "license"},
          {"AGENTS.md", "# Projeto\n\nRegras do projeto.\n"}
        ] do
      write(root, path, content)
    end

    {:ok, model} = Model.load(root)
    %{root: root, model: model}
  end

  defp write(root, path, content) do
    full = Path.join(root, path)
    File.mkdir_p!(Path.dirname(full))
    File.write!(full, content)
  end

  defp read(root, path), do: File.read!(Path.join(root, path))

  defp save(model, root) do
    {:ok, changes} = Save.plan(model, root)
    :ok = Save.apply_changes(changes, root, fn _ -> :ok end)
    changes
  end

  test "writes the design system and the files for the AI", %{root: root, model: model} do
    paths = model |> save(root) |> Enum.map(& &1.path)

    for path <- ~w(design/tokens.json assets/css/theme.css design/DESIGN.md design/DECISOES.md
                   design/componentes/button.md design/padroes/login.md AGENTS.md) do
      assert path in paths
    end

    assert read(root, "AGENTS.md") =~ "Regras do projeto."
    # the AI reads the code of the example screen of the pattern
    assert read(root, "design/padroes/login.md") =~ "```heex"
    assert read(root, "design/padroes/login.md") =~ "<.card"
    # and what changes when it goes into the application
    assert read(root, "design/padroes/login.md") =~
             ~s(width="sm" header={false}>`, que já dá a largura)

    # what phx.gen.auth already has, so the AI does not build it again
    assert read(root, "design/padroes/login.md") =~ "não gera recuperação de senha"
    assert read(root, "design/padroes/login-cadastro.md") =~ "`register`"
    assert read(root, "design/padroes/login-recuperacao.md") =~ "exista ou não a conta"
    assert read(root, "design/padroes/login-confira-email.md") =~ "`resend-link`"
    assert read(root, "design/padroes/lista.md") =~ "`export-csv`, `export-pdf`, `search`, `page`"
    assert read(root, "design/padroes/lista-sem-resultado.md") =~ "## Ao copiar"
    assert read(root, "design/padroes/vazio.md") =~ "no slot `:empty` dela"
    assert read(root, "design/padroes/sucesso.md") =~ "Nunca o `id` do banco"
    assert read(root, "design/componentes/error-summary.md") =~ "<.error_summary"

    for pattern <- ~w(formulario etapas-erro) do
      document = read(root, "design/padroes/#{pattern}.md")
      assert document =~ "<.error_summary"
      assert document =~ "`@submitted?` começa `false`"
    end
    selection = read(root, "design/padroes/lista-selecao.md")
    assert selection =~ "`select-row`, `select-all`, `clear-selection`"
    assert selection =~ "`push_hide_modal/2`"
    detail = read(root, "design/padroes/detalhe.md")
    # the e-mail of the customer is not an assign
    refute detail =~ "`@example`"
    assert detail =~ "`@items`"
    assert detail =~ "`handle_params/3`"
    assert detail =~ "`push_hide_modal/2`"
    assert detail =~ ~s|<.table :if={@tab == "itens"}|
    assert read(root, "design/padroes/detalhe-nao-encontrado.md") =~ "<.header>Pedido</.header>"
    assert read(root, "design/padroes/erro.md") =~ "design/padroes/detalhe-nao-encontrado.md"
    assert read(root, "design/padroes/sem-permissao.md") =~ "<.header>Pedidos</.header>"
    assert read(root, "design/padroes/landing.md") =~ "layout sem cabeçalho"
    assert read(root, "design/padroes/modal-exclusao.md") =~ "`delete-address`"
    assert read(root, "design/padroes/etapas-revisao.md") =~ "design/padroes/sucesso.md"
    step = read(root, "design/padroes/etapas-itens.md")
    assert step =~ "`validate`, `next`, `remove-item`, `add-item`"
    assert step =~ "<.inputs_for"
    attachment = read(root, "design/padroes/formulario-arquivo.md")
    assert attachment =~ "`validate`, `save`, `remove-upload`"
    assert attachment =~ "`consume_uploaded_entries/3`"
    choice = read(root, "design/padroes/formulario-escolha.md")
    assert choice =~ "`search-customers`, `validate`, `save`"
    assert read(root, "design/componentes/select.md") =~ "formulario-escolha.md"
    assert read(root, "design/componentes/radio.md") =~ "formulario-escolha.md"

    rows = read(root, "design/padroes/formulario-itens.md")
    assert rows =~ "`validate`, `save`, `remove-item`, `add-item`"
    assert rows =~ "<.inputs_for"
    assert rows =~ "`@invalid?`"
    assert rows =~ "sem as chaves dos campos (`%{}`)"
    assert rows =~ ~s|to_form(linha, as: "order[items][\#{i}]"|

    assert read(root, "AGENTS.md") =~
             "<!-- design-system:inicio -->\n" <>
               Documents.interface() <> "<!-- design-system:fim -->"

    assert read(root, "AGENTS.md") =~ "DEVE ligar toda tela nova do app"
    assert read(root, "assets/css/app.css") == @app_css
    assert read(root, "design/DESIGN.md") =~ "[button](componentes/button.md)"
    assert read(root, "design/componentes/button.md") =~ "| `variant` |"
    assert read(root, "design/componentes/button.md") =~ "passe os textos por `gettext`"
    assert read(root, "design/DECISOES.md") =~ "Tema padrão: light"
  end

  test "saves twice without changes and reopens with the same values", %{
    root: root,
    model: model
  } do
    name = "light"
    model = Model.update_theme(model, name, &Theme.put_shape(&1, "radius-box", "2rem"))
    model = %{model | typography: %{model.typography | base: 18}}
    save(model, root)

    assert {:ok, loaded} = Model.load(root)
    assert loaded == model
    assert Save.plan(loaded, root) == {:ok, []}
  end

  test "keeps what was written by hand around the generated sections", %{
    root: root,
    model: model
  } do
    save(model, root)

    write(
      root,
      "design/DECISOES.md",
      "Nota minha.\n\n" <> read(root, "design/DECISOES.md") <> "\nOutra.\n"
    )

    write(root, "design/componentes/preco.md", "# Preço\n")
    model = Model.update_theme(model, "light", &Theme.put_shape(&1, "border", "2px"))
    save(model, root)

    decisions = read(root, "design/DECISOES.md")
    assert String.starts_with?(decisions, "Nota minha.")
    assert decisions =~ "Outra."
    assert read(root, "design/componentes/preco.md") == "# Preço\n"
    assert read(root, "design/DESIGN.md") =~ "[preco](componentes/preco.md)"
  end

  test "records the contrast alerts", %{root: root, model: model} do
    model = Model.update_theme(model, "light", &Theme.put_color(&1, "primary-content", "#444444"))
    save(model, root)

    assert read(root, "design/DECISOES.md") =~ "light: `primary-content` sobre `primary`"
  end

  test "tells the AI which colors are not readable as text, and where not to use them", %{
    root: root,
    model: model
  } do
    model = Model.update_theme(model, "light", &Theme.put_color(&1, "primary", "#ffd000"))
    model = Model.update_theme(model, "light", &Theme.put_color(&1, "primary-content", "#000000"))
    save(model, root)

    assert "primary" in Documents.not_text_colors(model)
    design = read(root, "design/DESIGN.md")
    assert design =~ ~r/Não use como texto: [^\n]*`text-primary`/
    assert design =~ "`soft`, `outline`"
    assert design =~ ~s(`<.button variant="link">`)
    assert design =~ "`neutral` é cor de superfície"
    assert read(root, "design/DECISOES.md") =~ "light: `primary` como texto"
  end

  test "tells the AI which button, confirmation, steps, success and page top to use", %{
    root: root,
    model: model
  } do
    save(model, root)

    design = read(root, "design/DESIGN.md")

    for heading <- ["Botões", "Confirmação e modal", "Etapas", "Sucesso", "Topo e largura"] do
      assert design =~ "\n## Qual usar\n" and design =~ "\n### #{heading}\n"
    end

    assert design =~ ~s(Ação secundária não é `variant="secondary"`)
    assert design =~ "Nunca: `data-confirm`"
    assert design =~ "`secondary` | Segunda cor da marca"
    assert design =~ "Valor em reais como R$ 1.234,56"
    assert design =~ "Data na tela como dd/mm/aaaa"
    assert design =~ "dd/mm/aaaa HH:MM"

    for {component, rule} <- [
          {"button", "`ghost` é para cancelar"},
          {"badge", "ao lado do título"},
          {"modal", "Se dá para desfazer, não confirme"},
          {"steps", "Cada etapa tem URL"},
          {"flash", "pede uma tela de sucesso"},
          {"header", "Toda tela do app começa com ele"},
          {"tab", "Ficam abaixo do `header`"},
          {"toggle", "vale ao salvar"}
        ] do
      assert read(root, "design/componentes/#{component}.md") =~ rule, component
    end
  end

  test "leaves the header out of every log in screen, saying where a session brings it back", %{
    root: root,
    model: model
  } do
    save(model, root)

    variants = Enum.map(Patterns.get("login").variants, & &1.id)

    for name <- ["login" | Enum.map(variants, &"login-#{&1}")] do
      doc = read(root, "design/padroes/#{name}.md")
      assert doc =~ ~s(width="sm" header={false}>`), name

      # only the screens to log in (the confirmation is told in login.md) open with a session
      assert doc =~ "`header={!!@current_scope}`" == name in ~w(login login-erro), name
    end
  end

  test "tells the AI the same widths the screen patterns have", %{root: root, model: model} do
    save(model, root)

    # "login `sm`, formulário, etapas e sucesso `xl`, ...", up to the ";" of the other screens
    [_, rule] = Regex.run(~r/- Larguras[^:]*: ([^;]+);/u, read(root, "design/DESIGN.md"))

    cited =
      for [_, names, width] <- Regex.scan(~r/([^`]+) `(\w+)`/u, rule),
          name <- names |> String.split(~r/,|\se\s/u) |> Enum.map(&String.trim/1),
          name != "",
          into: %{},
          do: {name, width}

    # the rule names each pattern by the first word of its title
    expected =
      for %{width: width, title: title} when width != nil <- Patterns.all(), into: %{} do
        {title |> String.split() |> hd() |> String.downcase(), width}
      end

    assert cited == expected
  end

  test "maps every screen pattern in AGENTS.md, citing only files it writes", %{
    root: root,
    model: model
  } do
    save(model, root)

    cited = Regex.scan(~r{design/padroes/[a-z-]+\.md}, read(root, "AGENTS.md")) |> List.flatten()

    for id <- Patterns.ids(), do: assert("design/padroes/#{id}.md" in cited, id)
    for path <- cited, do: assert(File.exists?(Path.join(root, path)), path)
  end

  test "restores every file when the CSS does not compile", %{root: root, model: model} do
    model = Model.update_theme(model, "light", &Theme.put_shape(&1, "border", "2px"))
    {:ok, changes} = Save.plan(model, root)

    assert Save.apply_changes(changes, root, fn _ -> {:error, "boom"} end) == {:error, "boom"}
    assert read(root, "assets/css/theme.css") == @theme_css
    assert read(root, "AGENTS.md") == "# Projeto\n\nRegras do projeto.\n"
    refute File.exists?(Path.join(root, "design/tokens.json"))
  end

  test "ships only the fonts in use and keeps the others to choose again", %{
    root: root,
    model: model
  } do
    save(model, root)
    assert read(root, "priv/static/fonts/lato-400.woff2") == "wOF2 lato"

    fonts = Fonts.put_role(model.fonts, "display", "System serif", "Títulos")
    changes = save(%{model | fonts: fonts}, root)

    assert %{path: "priv/static/fonts/lato-400.woff2", action: :delete, content: nil} in changes
    refute File.exists?(Path.join(root, "priv/static/fonts/lato-400.woff2"))
    assert read(root, "priv/static/fonts/Lato-OFL.txt") == "license"
    assert read(root, "tmp/design_system/fonts/lato-400.woff2") == "wOF2 lato"
  end

  test "writes the logo byte for byte and removes it when it is removed", %{
    root: root,
    model: model
  } do
    write(root, "upload.png", @png)
    {:ok, logo} = Logo.store(root, Path.join(root, "upload.png"))

    save(%{model | logo: logo}, root)
    assert read(root, "priv/static/images/logo-projeto.png") == @png
    assert {:ok, %{logo: ^logo}} = Model.load(root)

    save(model, root)
    refute File.exists?(Path.join(root, "priv/static/images/logo-projeto.png"))
  end

  test "refuses a theme written outside theme.css", %{root: root, model: model} do
    write(root, "assets/css/app.css", @app_css <> ~s(\n@plugin "daisyui/theme" { name: "x"; }\n))

    assert {:error, message} = Save.plan(model, root)
    assert message =~ "app.css"
  end

  test "refuses a value that is not valid", %{root: root, model: model} do
    model = Model.update_theme(model, "light", &put_in(&1.vars["--color-primary"], "red; }"))

    assert {:error, message} = Save.plan(model, root)
    assert message =~ "inválido"
  end

  # needs the Tailwind binary, which `mix setup` installs
  @tag skip: !File.exists?(Tailwind.bin_path())
  test "compiles with the project's Tailwind, and reports when it cannot", %{
    root: root,
    model: model
  } do
    File.cp_r!("assets/css", Path.join(root, "assets/css"))
    File.cp_r!("assets/vendor", Path.join(root, "assets/vendor"))
    File.ln_s!(Path.expand("deps"), Path.join(root, "deps"))

    {:ok, changes} = Save.plan(model, root)
    assert Save.apply_changes(changes, root) == :ok

    write(root, "assets/css/theme.css", "@theme {")
    assert {:error, output} = Save.compile(root)
    assert output != ""
  end
end
