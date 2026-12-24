defmodule __APP_WEB_MODULE__.DesignSystem.LiveTest do
  # the page reads the project from an application variable
  use __APP_WEB_MODULE__.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.Tokens

  @theme_css """
  @plugin "daisyui/packages/bundle/daisyui-theme" {
    name: "light";
    default: true;
    prefersdark: false;
    color-scheme: "light";
    --color-base-100: #ffffff;
    --color-base-content: #111111;
    --color-primary: #3b2f91;
    --color-primary-content: #555555;
    --radius-box: 1rem;
  }

  @plugin "daisyui/packages/bundle/daisyui-theme" {
    name: "dark";
    default: false;
    prefersdark: true;
    color-scheme: "dark";
    --color-base-100: #111111;
  }
  """

  @png <<0x89, "PNG\r\n", 0x1A, "\n", "logo bytes">>

  @moduletag :tmp_dir

  setup %{tmp_dir: root} do
    File.mkdir_p!(Path.join(root, "assets/css"))
    File.write!(Path.join(root, "assets/css/theme.css"), @theme_css)
    # the daisyUI themes are read from the installed dependency
    File.ln_s!(Path.expand("deps"), Path.join(root, "deps"))
    Application.put_env(:__APP__, :design_system_root, root)

    on_exit(fn ->
      Application.delete_env(:__APP__, :design_system_root)
      Application.delete_env(:__APP__, :design_system_req_options)
      Application.delete_env(:__APP__, :design_system_compiler)
    end)

    # the CSS compile has its own test in save_test.exs
    Application.put_env(:__APP__, :design_system_compiler, fn _ -> :ok end)

    %{root: root}
  end

  # the design system being edited, as the page keeps it for a reconnection
  defp editing(view) do
    [state] =
      view
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("#state input")
      |> Enum.to_list()

    [value] = LazyHTML.attribute(state, "value")
    {:ok, model} = value |> Jason.decode!() |> Map.fetch!("tokens") |> Tokens.decode()
    model
  end

  defp theme(view, name), do: Enum.find(editing(view).themes, &(&1.name == name))

  defp attributes(view, selector, name) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(selector)
    |> LazyHTML.attribute(name)
  end

  test "opens with the themes of the application", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/design-system")

    assert html =~ "Ainda não salvo"
    assert Enum.map(editing(view).themes, & &1.name) == ["light", "dark"]
    assert has_element?(view, "#preview iframe")
  end

  test "keeps its own fonts, whatever the theme under edit uses", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    [style] =
      view
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("#design-system")
      |> LazyHTML.attribute("style")

    # --default-mono-font-family is what <code> and <pre> use
    for variable <- ~w(font-sans font-display font-mono default-mono-font-family) do
      assert style =~ "--#{variable}: ui-"
    end
  end

  test "Salvar keeps its icon while it checks", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    # phx-disable-with rewrites the text of the button and drops the icon
    refute has_element?(view, "#save[phx-disable-with]")
    assert has_element?(view, "#save .lucide-save")
  end

  test "creates, renames, duplicates and removes themes, with undo and redo", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    view |> element("#new-theme") |> render_click()
    assert Enum.map(editing(view).themes, & &1.name) == ["light", "dark", "tema"]

    render_hook(view, "rename", %{"name" => "loja"})
    assert theme(view, "loja")

    render_hook(view, "duplicate", %{})
    assert theme(view, "loja-copia")

    render_hook(view, "remove-theme", %{})
    refute theme(view, "loja-copia")

    render_hook(view, "undo", %{})
    assert theme(view, "loja-copia")

    render_hook(view, "redo", %{})
    refute theme(view, "loja-copia")

    assert render_hook(view, "rename", %{"name" => "Nome Inválido"}) =~ "light"
    refute theme(view, "Nome Inválido")
  end

  test "changes colors, shape, flags and typography", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    view |> element("#swatch-primary") |> render_click()
    render_hook(view, "color", %{"value" => "#ff0000"})
    assert theme(view, "light").vars["--color-primary"] == "#ff0000"

    assert render_hook(view, "color", %{"value" => "red; } body {"}) =~ "OKLCH"
    assert theme(view, "light").vars["--color-primary"] == "#ff0000"

    render_hook(view, "close", %{})
    render_hook(view, "shape", %{"name" => "radius-box", "option" => "2rem"})
    render_hook(view, "shape", %{"name" => "radius-box", "option" => "3rem"})
    render_hook(view, "size", %{"name" => "border", "step" => "3"})
    assert %{"--radius-box" => "2rem", "--border" => "2px"} = theme(view, "light").vars

    render_hook(view, "flag", %{"name" => "scheme"})
    assert theme(view, "light").scheme == "dark"

    render_change(element(view, "#typography"), %{"base" => "18", "scale" => "1.25"})
    assert %{base: 18, scale: "1.25"} = editing(view).typography
  end

  test "picks a color beside the preview, with Salvar still in reach", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    view |> element("#swatch-primary") |> render_click()
    assert has_element?(view, ~s(#editor #color-dialog[aria-modal="false"]))
    # Salvar, the history and the status stay out of the part that scrolls
    refute has_element?(view, "#controls #save")
    assert has_element?(view, "#save-bar #status")

    view |> element(~s(#color-dialog button[aria-label="Fechar"])) |> render_click()
    refute has_element?(view, "#color-dialog")
  end

  test "suggests a readable color and changes it only when accepted", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")
    before = theme(view, "light").vars["--color-primary-content"]

    assert has_element?(view, "#suggest-primary-content-on-primary-100")
    assert theme(view, "light").vars["--color-primary-content"] == before

    view |> element("#suggest-primary-content-on-primary-100") |> render_click()
    refute theme(view, "light").vars["--color-primary-content"] == before
    refute has_element?(view, "#suggest-primary-content-on-primary-100")
  end

  test "shows each color as text and names the ones the AI will not use", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    view |> element("#swatch-secondary") |> render_click()
    render_hook(view, "color", %{"value" => "#ffd000"})

    assert view |> element("#controls") |> render() =~ "A IA não usará como texto."
    assert has_element?(view, "#suggest-secondary-on-base-100-100")

    view |> element("#save") |> render_click()
    assert view |> element("#save-not-text") |> render() =~ "secondary"

    view |> element(~s(#save-dialog button[aria-label="Fechar"])) |> render_click()
    view |> element("#suggest-secondary-on-base-100-100") |> render_click()
    refute has_element?(view, "#suggest-secondary-on-base-100-100")
  end

  test "starts from a daisyUI theme and imports another", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")
    before = theme(view, "light").vars["--color-primary"]

    view |> element(~s(#presets button[phx-value-name="synthwave"])) |> render_click()
    refute theme(view, "light").vars["--color-primary"] == before

    render_hook(view, "dialog", %{"name" => "import"})

    css = """
    @plugin "daisyui/theme" {
      name: "marca";
      color-scheme: light;
      --color-primary: oklch(50% 0.2 30);
    }
    """

    view |> form("#import-form", %{"css" => css}) |> render_submit()
    assert theme(view, "marca").vars["--color-primary"] == "oklch(50% 0.2 30)"

    render_hook(view, "dialog", %{"name" => "css"})
    assert view |> element("#theme-css") |> render() =~ "marca"
  end

  test "adds and removes font roles", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    view |> form("#add-role", %{"name" => "preco"}) |> render_submit()
    assert "preco" in Enum.map(editing(view).fonts.roles, & &1.token)

    render_hook(view, "remove-role", %{"token" => "preco"})
    refute "preco" in Enum.map(editing(view).fonts.roles, & &1.token)

    render_hook(view, "remove-role", %{"token" => "sans"})
    assert "sans" in Enum.map(editing(view).fonts.roles, & &1.token)
  end

  test "keeps an uploaded WOFF2 and logo as they were sent", %{conn: conn, tmp_dir: root} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    font =
      file_input(view, "#font-upload", :font, [
        %{name: "Marca-Bold.woff2", content: "wOF2 font", type: "font/woff2"}
      ])

    render_upload(font, "Marca-Bold.woff2")

    assert [%{name: "Marca", faces: [%{weight: "700", file: file}]}] =
             editing(view).fonts.families

    assert File.read!(Path.join([root, "tmp/design_system/fonts", file])) == "wOF2 font"

    logo =
      file_input(view, "#logo-upload", :logo, [
        %{name: "minha marca.png", content: @png, type: "image/png"}
      ])

    render_upload(logo, "minha marca.png")
    assert %{ext: "png", digest: digest} = editing(view).logo
    assert File.read!(Path.join([root, "tmp/design_system/logo", digest <> ".png"])) == @png

    conn = get(build_conn(), ~p"/design-system/files/logo/#{digest <> ".png"}")
    assert response(conn, 200) == @png

    view |> element("#remove-logo") |> render_click()
    refute editing(view).logo
  end

  test "refuses a logo with script", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    logo =
      file_input(view, "#logo-upload", :logo, [
        %{
          name: "x.svg",
          content: ~s|<svg xmlns="http://www.w3.org/2000/svg" onload="alert(1)"></svg>|,
          type: "image/svg+xml"
        }
      ])

    assert render_upload(logo, "x.svg") =~ "script"
    refute editing(view).logo
  end

  test "downloads a Google font", %{conn: conn} do
    file = "https://fonts.gstatic.com/s/inter/v1/inter.woff2"

    css = """
    /* latin */
    @font-face {
      font-family: 'Inter';
      font-style: normal;
      font-weight: 400;
      src: url(#{file}) format('woff2');
    }
    """

    Application.put_env(:__APP__, :design_system_req_options,
      plug: fn conn ->
        body = if conn.host == "fonts.gstatic.com", do: "wOF2 inter", else: css
        Plug.Conn.send_resp(conn, 200, body)
      end
    )

    {:ok, view, _html} = live(conn, ~p"/design-system")
    view |> form("#google-font", %{"family" => "Inter", "weights" => ["400"]}) |> render_submit()
    assert render_async(view) =~ "Inter baixada"
    assert [%{name: "Inter", source: "google"}] = editing(view).fonts.families
  end

  test "recovers the edits after a reconnection", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")
    render_hook(view, "shape", %{"name" => "radius-box", "option" => "2rem"})

    state =
      view |> render() |> LazyHTML.from_fragment() |> LazyHTML.query("#state input")

    [value] = LazyHTML.attribute(state, "value")

    {:ok, fresh, _html} = live(build_conn(), ~p"/design-system")
    render_hook(fresh, "recover", %{"state" => value})
    assert theme(fresh, "light").vars["--radius-box"] == "2rem"
  end

  test "keeps the families that are not used yet through a reconnection", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    font =
      file_input(view, "#font-upload", :font, [
        %{name: "Marca-Bold.woff2", content: "wOF2 font", type: "font/woff2"}
      ])

    render_upload(font, "Marca-Bold.woff2")
    [%{faces: [%{file: file}]}] = editing(view).fonts.families
    render_hook(view, "face", %{"file" => file, "family" => "Outro Nome", "weight" => "300"})

    state = view |> render() |> LazyHTML.from_fragment() |> LazyHTML.query("#state input")
    [value] = LazyHTML.attribute(state, "value")

    {:ok, fresh, _html} = live(build_conn(), ~p"/design-system")
    render_hook(fresh, "recover", %{"state" => value})

    assert [%{name: "Outro Nome", faces: [%{weight: "300"}]}] = editing(fresh).fonts.families
  end

  test "saves after showing the files and accepting the contrast alerts", %{
    conn: conn,
    tmp_dir: root
  } do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    view |> element("#save") |> render_click()
    assert view |> element("#save-files") |> render() =~ "design/tokens.json"
    refute File.exists?(Path.join(root, "design/tokens.json"))

    # the primary content of the fixture is not readable: it needs a confirmation
    view |> element("#save-form") |> render_submit()
    refute File.exists?(Path.join(root, "design/tokens.json"))

    view |> element("#save-form") |> render_submit(%{"accept" => "true"})
    assert File.exists?(Path.join(root, "design/tokens.json"))
    assert view |> element("#status") |> render() =~ "Salvo."

    view |> element("#save") |> render_click()
    assert render(view) =~ "Nada a salvar"
  end

  test "shows the error and keeps the files when the CSS does not compile", %{
    conn: conn,
    tmp_dir: root
  } do
    Application.put_env(:__APP__, :design_system_compiler, fn _ ->
      {:error, "erro de teste"}
    end)

    {:ok, view, _html} = live(conn, ~p"/design-system")

    view |> element("#save") |> render_click()
    view |> element("#save-form") |> render_submit(%{"accept" => "true"})

    assert view |> element("#compile-dialog") |> render() =~ "erro de teste"
    refute File.exists?(Path.join(root, "design/tokens.json"))
  end

  test "the preview shows the values of a theme that is not saved yet", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")
    view |> element("#new-theme") |> render_click()
    view |> element("#swatch-primary") |> render_click()
    render_hook(view, "color", %{"value" => "#ff0000"})
    render_hook(view, "board", %{"board" => "cores"})

    [src] = attributes(view, "#preview-frame-0", "src")
    {:ok, preview, _html} = live(build_conn(), src)
    # the page answers the "ready" of the preview with the design system being edited
    render(view)

    assert render(preview) =~ "Tema tema"
    assert render(preview) =~ "#ff0000"
  end

  test "compares the theme under edit with one of the other color scheme", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")
    view |> element("#new-theme") |> render_click()
    view |> element("#compare") |> render_click()

    assert attributes(view, "#preview iframe", "data-theme") == ["tema", "dark"]
    assert view |> element("#preview p", "em edição") |> render() =~ "tema"

    render_hook(view, "select", %{"name" => "dark"})
    assert attributes(view, "#preview iframe", "data-theme") == ["light", "dark"]
    assert view |> element("#preview p", "em edição") |> render() =~ "dark"
  end

  test "warns before leaving only while a reload would lose changes", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")
    unsaved? = fn view -> has_element?(view, "#design-system[data-unsaved]") end
    refute unsaved?.(view)

    render_hook(view, "shape", %{"name" => "radius-box", "option" => "2rem"})
    assert unsaved?.(view)

    render_hook(view, "undo", %{})
    refute unsaved?.(view)

    render_hook(view, "redo", %{})
    view |> element("#save") |> render_click()
    view |> element("#save-form") |> render_submit(%{"accept" => "true"})
    refute unsaved?.(view)

    render_hook(view, "shape", %{"name" => "radius-box", "option" => "0rem"})
    assert unsaved?.(view)

    render_hook(view, "revert", %{})
    refute unsaved?.(view)
  end

  test "a reconnection keeps the warning only when there were changes", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")
    [untouched] = attributes(view, "#state input", "value")

    render_hook(view, "shape", %{"name" => "radius-box", "option" => "2rem"})
    [edited] = attributes(view, "#state input", "value")

    {:ok, fresh, _html} = live(build_conn(), ~p"/design-system")
    render_hook(fresh, "recover", %{"state" => untouched})
    refute has_element?(fresh, "#design-system[data-unsaved]")

    render_hook(fresh, "recover", %{"state" => edited})
    assert has_element?(fresh, "#design-system[data-unsaved]")
  end

  test "keeps the pasted CSS after an import error and names the ignored values", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    view |> element("#open-import") |> render_click()
    view |> form("#import-form", %{"css" => "body { color: red }"}) |> render_submit()
    assert view |> element("#import-form textarea") |> render() =~ "body { color: red }"

    # closing the dialog does not lose the text either
    view |> element("#import-dialog-close") |> render_click()
    view |> element("#open-import") |> render_click()
    assert view |> element("#import-form textarea") |> render() =~ "body { color: red }"

    css = """
    @plugin "daisyui/theme" {
      name: "marca";
      --color-primary: nada;
      --radius-box: 3rem;
    }
    """

    html = view |> form("#import-form", %{"css" => css}) |> render_submit()
    assert html =~ "Ignorados, por terem valor não aceito: --color-primary, --radius-box."

    view |> element("#open-import") |> render_click()
    # after a successful import the field starts empty
    refute view |> element("#import-form textarea") |> render() =~ "--radius-box"
  end

  test "applies a name typed without Enter and keeps what it cannot apply", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    view |> element("#rename input") |> render_blur(%{"value" => "loja"})
    assert theme(view, "loja")

    view |> element("#rename input") |> render_blur(%{"value" => "dark"})
    assert view |> element("#name-error") |> render() =~ "Já existe um tema dark."
    assert attributes(view, "#rename input", "value") == ["dark"]

    # another action does not take the message away from the field
    view |> element("#random") |> render_click()
    assert has_element?(view, "#name-error")

    view |> element("#theme-dark") |> render_click()
    refute has_element?(view, "#name-error")
    assert attributes(view, "#rename input", "value") == ["dark"]
  end

  test "keeps a value that is not a color in its field", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")
    view |> element("#swatch-primary") |> render_click()

    view |> form("#color-form") |> render_change(%{"value" => "azul"})
    assert attributes(view, "#color-form [name=value]", "value") == ["azul"]
    assert has_element?(view, "#color-error")

    view |> form("#color-form") |> render_change(%{"value" => "#ff0000"})
    assert attributes(view, "#color-form [name=value]", "value") == ["#ff0000"]
    refute has_element?(view, "#color-error")
  end

  test "a message goes away with the next action", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    assert render_hook(view, "copied", %{"ok" => true}) =~ "CSS copiado."
    refute view |> element("#new-theme") |> render_click() =~ "CSS copiado."
  end

  test "opens one tool panel at a time, collapses it and keeps the choice", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")
    assert has_element?(view, "#panel-cores:not(.hidden)")

    view |> element("#tool-fontes") |> render_click()
    assert has_element?(view, "#panel-fontes:not(.hidden)")
    assert has_element?(view, "#panel-cores.hidden")

    view |> element("#swatch-primary") |> render_click()
    view |> element("#close-panel") |> render_click()
    assert has_element?(view, "#editor.hidden")
    # the color picker goes with the panel
    refute has_element?(view, "#color-dialog")

    [state] = attributes(view, "#state input", "value")
    {:ok, fresh, _html} = live(build_conn(), ~p"/design-system")
    render_hook(fresh, "recover", %{"state" => state})
    assert has_element?(fresh, "#editor.hidden")
  end

  test "every example screen is one click away", %{conn: conn} do
    assert Enum.sort(Enum.flat_map(Patterns.groups(), &elem(&1, 1))) ==
             Enum.sort(Patterns.ids())

    {:ok, view, _html} = live(conn, ~p"/design-system")
    view |> element("#board-telas") |> render_click()

    for id <- Patterns.ids(), do: assert(has_element?(view, "#screen-#{id}"))
    refute has_element?(view, "select[name=screen]")

    view |> element("#screen-painel") |> render_click()
    assert has_element?(view, ~s(#screen-painel[aria-current="page"]))
    assert [src] = attributes(view, "#preview-frame-0", "src")
    assert src =~ "screen=painel"
  end

  test "warns about the weights a family has no file for", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system")

    for weight <- ~w(Regular Medium Black) do
      name = "Marca-#{weight}.woff2"

      view
      |> file_input("#font-upload", :font, [
        %{name: name, content: "wOF2 #{weight}", type: "font/woff2"}
      ])
      |> render_upload(name)
    end

    refute has_element?(view, "#role-sans-weights")
    view |> form("#role-sans", %{"family" => "Marca"}) |> render_change()

    note = view |> element("#role-sans-weights") |> render()
    assert note =~ "Faltam os pesos 600 e 700: aparece o 500."
    assert note =~ "Adicione o SemiBold (600) e o Bold (700)."
  end

  test "the preview shows the logo being edited", %{conn: conn} do
    logo = String.duplicate("a", 64) <> ".png"

    for path <- ["visao-geral?", "telas?screen=login&"] do
      {:ok, view, _html} = live(conn, "/design-system/preview/#{path}logo=#{logo}")
      assert has_element?(view, ~s(img[src="/design-system/files/logo/#{logo}"]))
    end
  end

  test "the preview renders each board and ignores unknown parameters", %{conn: conn} do
    for board <- ~w(visao-geral cores tipografia forma componentes telas) do
      assert {:ok, _view, html} = live(conn, ~p"/design-system/preview/#{board}")
      assert html =~ "<", board
    end

    {:ok, view, _html} =
      live(conn, ~p"/design-system/preview/telas?screen=nada&theme=nada&logo=../x")

    assert has_element?(view, "h1", "Entrar")

    {:ok, view, _html} = live(conn, ~p"/design-system/preview/visao-geral")
    render_hook(view, "select-date", %{"date" => "invalid"})
    render_hook(view, "page", %{"page" => "-1"})
    assert render(view) =~ "Criar conta"
  end
end
