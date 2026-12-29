defmodule __APP_WEB_MODULE__.DesignSystem.LiveTest do
  # the page reads and writes the project named by an application variable
  use __APP_WEB_MODULE__.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias __APP_WEB_MODULE__.DesignSystem.Catalog
  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.Screens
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

  @sections ~w(colors typography shape logo icons actions inputs data feedback navigation layout
               mockups screens)

  defp open(conn, section \\ "colors"), do: live(conn, ~p"/design-system?section=#{section}")

  defp go(view, section), do: view |> element("#nav-#{section}") |> render_click()

  # the style of the examples, where the variables being edited are
  defp style(view, selector), do: view |> attributes(selector, "style") |> hd()

  defp upload(view, input, name, content, type) do
    view
    |> file_input("##{input}-upload", input, [%{name: name, content: content, type: type}])
    |> render_upload(name)
  end

  defp theme(view, name), do: Enum.find(editing(view).themes, &(&1.name == name))

  defp attributes(view, selector, name) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(selector)
    |> LazyHTML.attribute(name)
  end

  test "opens with the themes of the application, on the colors", %{conn: conn} do
    {:ok, view, html} = open(conn)

    assert html =~ "Ainda não salvo"
    assert Enum.map(editing(view).themes, & &1.name) == ["light", "dark"]
    assert has_element?(view, "h1", "Cores")
    assert has_element?(view, "#swatch-primary")
  end

  test "shows one section at a time, chosen in the side menu", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    for section <- @sections do
      assert has_element?(view, "#sidenav a#nav-#{section} span[class*='lucide-']")
    end

    go(view, "logo")

    assert_patch(view, ~p"/design-system?section=logo")
    assert has_element?(view, "h1", "Logo")
    refute has_element?(view, "#swatch-primary")
    assert has_element?(view, "#nav-logo[aria-current=page]")

    {:ok, unknown, _html} = open(build_conn(), "nope")
    assert has_element?(unknown, "h1", "Cores")
  end

  # the link of the root layout, before the account menu of phx.gen.auth
  test "the skip link is the first focus and reaches the content", %{conn: conn} do
    page = conn |> get(~p"/design-system") |> html_response(200) |> LazyHTML.from_document()
    first = LazyHTML.query(page, "body > :first-child")

    assert LazyHTML.attribute(first, "href") == ["#main-content"]
    assert page |> LazyHTML.query("main#main-content") |> Enum.count() == 1
    assert page |> LazyHTML.query("a[href^='#main'], a[href='#content']") |> Enum.count() == 1
  end

  test "the page goes without the header of the application", %{conn: conn} do
    page = conn |> get(~p"/design-system") |> html_response(200) |> LazyHTML.from_document()

    assert page |> LazyHTML.query("main#main-content[data-no-header]") |> Enum.count() == 1
  end

  test "Salvar keeps its icon while it checks", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    # phx-disable-with rewrites the text of the button and drops the icon
    refute has_element?(view, "#save[phx-disable-with]")
    assert has_element?(view, "#save .lucide-save")

    view |> element("#save") |> render_click()
    refute has_element?(view, "#confirm-save[phx-disable-with]")
    assert has_element?(view, "#confirm-save .lucide-save")
  end

  test "removing a theme asks in a dialog of the editor", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    refute has_element?(view, "#remove-theme[data-confirm]")
    view |> element("#remove-theme") |> render_click()
    assert has_element?(view, "#remove-dialog h2", "Remover o tema light?")
    assert theme(view, "light")

    view |> element("#confirm-remove") |> render_click()
    refute theme(view, "light")
    refute has_element?(view, "#remove-dialog")
  end

  test "creates, renames, duplicates and removes themes, with undo and redo", %{conn: conn} do
    {:ok, view, _html} = open(conn)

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

  test "shows the whole page in the theme under edit, before saving", %{conn: conn} do
    {:ok, view, _html} = open(conn)
    page = fn -> view |> element("#design-system-theme") |> render() end
    assert page.() =~ "color-scheme: light;"

    view |> element("#theme-dark") |> render_click()
    assert attributes(view, "#design-system", "data-theme-name") == ["dark"]
    assert page.() =~ "color-scheme: dark;"

    go(view, "shape")
    view |> element("#radius-field-2rem") |> render_click()
    assert page.() =~ "--radius-field: 2rem;"

    go(view, "typography")
    view |> element("#role-sans") |> render_change(%{"family" => "System serif"})
    assert page.() =~ "--font-sans: ui-serif, Georgia, serif;"
  end

  test "changes colors, shape, flags and typography", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    view |> element("#swatch-primary") |> render_click()
    render_hook(view, "color", %{"value" => "#ff0000"})
    assert theme(view, "light").vars["--color-primary"] == "#ff0000"
    assert style(view, "#colors-preview") =~ "--color-primary: #ff0000"

    assert render_hook(view, "color", %{"value" => "red; } body {"}) =~ "OKLCH"
    assert theme(view, "light").vars["--color-primary"] == "#ff0000"

    # the options of the theme are in its menu
    view |> element("#flag-scheme") |> render_click()
    assert theme(view, "light").scheme == "dark"
    view |> element("#theme-dark") |> render_click()
    view |> element("#flag-default") |> render_click()
    assert theme(view, "dark").default

    go(view, "shape")
    render_hook(view, "shape", %{"name" => "radius-box", "option" => "3rem"})
    view |> element("#border-2px") |> render_click()
    assert %{"--border" => "2px"} = theme(view, "light").vars
    refute theme(view, "light").vars["--radius-box"] == "3rem"

    go(view, "typography")
    render_change(element(view, "#typography"), %{"base" => "18", "scale" => "1.25"})
    assert %{base: 18, scale: "1.25"} = editing(view).typography
  end

  test "shows the page at the base size, before and after saving it", %{conn: conn} do
    {:ok, view, _html} = open(conn, "typography")
    page = fn -> view |> element("#design-system-theme") |> render() end

    render_change(element(view, "#typography"), %{"base" => "18"})
    assert page.() =~ "font-size: 112.5%;"

    view |> element("#save") |> render_click()
    view |> element("#save-form") |> render_submit(%{"accept" => "true"})
    assert page.() =~ "font-size: 112.5%;"
  end

  test "applies a radius to every theme, or only to the selected one", %{conn: conn} do
    {:ok, view, _html} = open(conn, "shape")

    view |> element("#radius-box-2rem") |> render_click()
    assert theme(view, "dark").vars["--radius-box"] == "2rem"

    view |> element("#shape-all") |> render_click()
    view |> element("#radius-box-1rem") |> render_click()
    assert theme(view, "light").vars["--radius-box"] == "1rem"
    assert theme(view, "dark").vars["--radius-box"] == "2rem"
  end

  test "picks a color beside the preview, and closes the picker with the section", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    view |> element("#swatch-primary") |> render_click()
    assert has_element?(view, ~s(#color-dialog[aria-modal="false"]))

    view |> element(~s(#color-dialog button[aria-label="Fechar"])) |> render_click()
    refute has_element?(view, "#color-dialog")

    view |> element("#swatch-primary") |> render_click()
    go(view, "logo")
    go(view, "colors")
    refute has_element?(view, "#color-dialog")
  end

  test "suggests a readable color and changes it only when accepted", %{conn: conn} do
    {:ok, view, _html} = open(conn)
    before = theme(view, "light").vars["--color-primary-content"]

    assert has_element?(view, "#suggest-primary-content-on-primary-100")
    assert theme(view, "light").vars["--color-primary-content"] == before

    view |> element("#suggest-primary-content-on-primary-100") |> render_click()
    refute theme(view, "light").vars["--color-primary-content"] == before
    refute has_element?(view, "#suggest-primary-content-on-primary-100")
  end

  test "shows each color as text and names the ones the AI will not use", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    view |> element("#swatch-secondary") |> render_click()
    render_hook(view, "color", %{"value" => "#ffd000"})

    # the card says nothing about a use that is not made; the picker lists it, closed
    assert has_element?(view, "#optional-checks-secondary summary", "Não é usada como texto")
    assert has_element?(view, "#suggest-secondary-on-base-100-100")
    refute has_element?(view, "#swatch-secondary ~ * button", "Corrigir como texto")

    for on <- ~w(base-100 base-200 tint) do
      assert has_element?(view, "#check-secondary-on-base-100-100-#{on}", "Não usada")
    end

    view |> element("#save") |> render_click()
    assert view |> element("#save-not-text") |> render() =~ "secondary"

    view |> element(~s(#save-dialog button[aria-label="Fechar"])) |> render_click()
    view |> element("#swatch-secondary") |> render_click()
    view |> element("#suggest-secondary-on-base-100-100") |> render_click()
    refute has_element?(view, "#suggest-secondary-on-base-100-100")
  end

  test "starts from a daisyUI theme and imports another", %{conn: conn} do
    {:ok, view, _html} = open(conn)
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

  test "lists the font of the titles before the one of the text", %{conn: conn} do
    {:ok, view, _html} = open(conn, "typography")

    assert view |> attributes(~s(li[id^="use-"]), "id") |> Enum.take(3) ==
             ~w(use-display use-sans use-mono)
  end

  test "adds and removes font roles", %{conn: conn} do
    {:ok, view, _html} = open(conn, "typography")

    view |> form("#add-role", %{"name" => "preco"}) |> render_submit()
    assert "preco" in Enum.map(editing(view).fonts.roles, & &1.token)

    render_hook(view, "remove-role", %{"token" => "preco"})
    refute "preco" in Enum.map(editing(view).fonts.roles, & &1.token)

    render_hook(view, "remove-role", %{"token" => "sans"})
    assert "sans" in Enum.map(editing(view).fonts.roles, & &1.token)
  end

  test "keeps an uploaded WOFF2 and logo as they were sent", %{conn: conn, tmp_dir: root} do
    {:ok, view, _html} = open(conn, "typography")
    upload(view, :font, "Marca-Bold.woff2", "wOF2 font", "font/woff2")

    assert [%{name: "Marca", faces: [%{weight: "700", file: file}]}] =
             editing(view).fonts.families

    assert File.read!(Path.join([root, "tmp/design_system/fonts", file])) == "wOF2 font"

    go(view, "logo")
    upload(view, :logo, "minha marca.png", @png, "image/png")
    assert %{ext: "png", digest: digest} = editing(view).logo
    assert File.read!(Path.join([root, "tmp/design_system/logo", digest <> ".png"])) == @png

    conn = get(build_conn(), ~p"/design-system/files/logo/#{digest <> ".png"}")
    assert response(conn, 200) == @png

    view |> element("#remove-logo") |> render_click()
    refute editing(view).logo
  end

  test "offers the colors of the logo and applies an alternative", %{conn: conn} do
    {:ok, view, _html} = open(conn)
    assert render(view) =~ "Envie um logo"

    go(view, "logo")
    upload(view, :logo, "marca.png", @png, "image/png")
    view |> element("#use-logo-colors") |> render_click()
    [src] = attributes(view, "#logo-reader", "data-src")

    # what the browser counts
    samples = [["#1d3a8a", 300], ["#f59e0b", 120]]
    render_hook(view, "logo-colors", %{"src" => "/outro.png", "samples" => samples})
    refute has_element?(view, "#logo-palette-faithful")

    render_hook(view, "logo-colors", %{"src" => src, "samples" => samples})
    assert has_element?(view, "#logo-palette-faithful")

    view |> form("#logo-options", %{"text" => "logo"}) |> render_change()
    view |> element("#logo-palette-faithful") |> render_click()

    assert %{"--color-primary" => "#1d3a8a", "--color-secondary" => "#f59e0b"} =
             theme(view, "light").vars

    assert theme(view, "light").vars["--color-secondary-content"] == "#1d3a8a"
    refute theme(view, "dark").vars["--color-primary"] == "#1d3a8a"

    render_hook(view, "undo", %{})
    assert theme(view, "light").vars["--color-primary"] == "#3b2f91"

    view |> form("#logo-options", %{"all_themes" => "true"}) |> render_change()
    view |> element("#logo-palette-faithful") |> render_click()
    assert theme(view, "dark").vars["--color-primary"] == "#1d3a8a"

    view |> element("#swatch-accent") |> render_click()
    view |> element("#logo-swatches button[title='#f59e0b']") |> render_click()
    assert theme(view, "light").vars["--color-accent"] == "#f59e0b"
  end

  test "uses an uploaded TTF and saves it", %{conn: conn, tmp_dir: root} do
    {:ok, view, _html} = open(conn, "typography")
    content = <<0, 1, 0, 0, "glyphs">>

    upload(view, :font, "Marca-Bold.ttf", content, "font/ttf")
    view |> element("#role-sans") |> render_change(%{"family" => "Marca"})

    view |> element("#save") |> render_click()
    view |> element("#save-form") |> render_submit(%{"accept" => "true"})

    assert File.read!(Path.join(root, "priv/static/fonts/marca-bold.ttf")) == content

    assert File.read!(Path.join(root, "assets/css/theme.css")) =~
             ~s|url("/fonts/marca-bold.ttf") format("truetype")|
  end

  test "refuses a logo with script", %{conn: conn} do
    {:ok, view, _html} = open(conn, "logo")
    content = ~s|<svg xmlns="http://www.w3.org/2000/svg" onload="alert(1)"></svg>|

    assert upload(view, :logo, "x.svg", content, "image/svg+xml") =~ "script"
    refute editing(view).logo
  end

  test "shows the Phoenix logo while no logo is uploaded", %{conn: conn} do
    {:ok, view, _html} = open(conn, "logo")

    assert has_element?(view, "#logo-on-light img[src^='/images/phoenix-logo']")
    refute render(view) =~ ">__APP_TITLE__<"
  end

  describe "Google fonts" do
    setup do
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
    end

    defp choose(view, family),
      do: view |> element("#role-sans") |> render_change(%{"family" => family})

    test "are downloaded by name", %{conn: conn} do
      {:ok, view, _html} = open(conn, "typography")

      view
      |> form("#google-font", %{"family" => "Inter", "weights" => ["400"]})
      |> render_submit()

      assert render_async(view) =~ "Inter baixada"
      assert [%{name: "Inter", source: "google"}] = editing(view).fonts.families
    end

    test "chosen for a use are applied once confirmed, in one step to undo", %{conn: conn} do
      {:ok, view, _html} = open(conn, "typography")

      choose(view, "google:Inter")
      assert has_element?(view, "#google-choice-sans", "Inter ainda não está no projeto")
      refute has_element?(view, "#role-sans-family optgroup[label='Do projeto']")

      view |> element("#use-google-sans") |> render_click()
      assert render_async(view) =~ "Inter aplicada em Texto"
      assert has_element?(view, "#role-sans-family option[selected][value='Inter']")

      view |> element("#undo") |> render_click()
      assert has_element?(view, "#role-sans-family option[selected][value='System sans']")
      refute has_element?(view, "#role-sans-family option[value='Inter']")
    end

    test "chosen for a use and cancelled keep the current font", %{conn: conn} do
      {:ok, view, _html} = open(conn, "typography")

      choose(view, "google:Inter")
      view |> element("button[phx-click=cancel-google-font]") |> render_click()

      refute has_element?(view, "#google-choice-sans")
      assert has_element?(view, "#role-sans-family option[selected][value='System sans']")
    end
  end

  test "recovers the edits after a reconnection", %{conn: conn} do
    {:ok, view, _html} = open(conn, "shape")
    render_hook(view, "shape", %{"name" => "radius-box", "option" => "2rem"})

    state =
      view |> render() |> LazyHTML.from_fragment() |> LazyHTML.query("#state input")

    [value] = LazyHTML.attribute(state, "value")

    {:ok, fresh, _html} = live(build_conn(), ~p"/design-system")
    render_hook(fresh, "recover", %{"state" => value})
    assert theme(fresh, "light").vars["--radius-box"] == "2rem"
  end

  test "keeps the families that are not used yet through a reconnection", %{conn: conn} do
    {:ok, view, _html} = open(conn, "typography")
    upload(view, :font, "Marca-Bold.woff2", "wOF2 font", "font/woff2")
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
    {:ok, view, _html} = open(conn)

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

    {:ok, view, _html} = open(conn)

    view |> element("#save") |> render_click()
    view |> element("#save-form") |> render_submit(%{"accept" => "true"})

    assert view |> element("#compile-dialog") |> render() =~ "erro de teste"
    refute File.exists?(Path.join(root, "design/tokens.json"))
  end

  test "the preview shows the values of a theme that is not saved yet", %{conn: conn} do
    {:ok, view, _html} = open(conn)
    view |> element("#new-theme") |> render_click()
    view |> element("#swatch-primary") |> render_click()
    render_hook(view, "color", %{"value" => "#ff0000"})
    go(view, "screens")

    [data] = attributes(view, "#preview", "data-preview")
    assert Jason.decode!(data)["themes"]["tema"] |> Enum.member?(["--color-primary", "#ff0000"])
    assert attributes(view, "#preview-frame-0", "data-theme") == ["tema"]

    [src] = attributes(view, "#preview-frame-0", "data-src")
    {:ok, preview, _html} = live(build_conn(), src)
    assert has_element?(preview, "h1", "Entrar")
  end

  test "compares the theme under edit with one of the other color scheme", %{conn: conn} do
    {:ok, view, _html} = open(conn)
    view |> element("#new-theme") |> render_click()
    go(view, "screens")
    view |> element("#compare") |> render_click()

    assert attributes(view, "#preview iframe", "data-theme") == ["tema", "dark"]
    assert view |> element("#preview p", "em edição") |> render() =~ "tema"

    view |> element("#theme-dark") |> render_click()
    assert attributes(view, "#preview iframe", "data-theme") == ["light", "dark"]
    assert view |> element("#preview p", "em edição") |> render() =~ "dark"
  end

  test "warns before leaving only while a reload would lose changes", %{conn: conn} do
    {:ok, view, _html} = open(conn)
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
    {:ok, view, _html} = open(conn)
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
    {:ok, view, _html} = open(conn)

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
    {:ok, view, _html} = open(conn)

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
    {:ok, view, _html} = open(conn)
    view |> element("#swatch-primary") |> render_click()

    view |> form("#color-form") |> render_change(%{"value" => "azul"})
    assert attributes(view, "#color-form [name=value]", "value") == ["azul"]
    assert has_element?(view, "#color-error")

    view |> form("#color-form") |> render_change(%{"value" => "#ff0000"})
    assert attributes(view, "#color-form [name=value]", "value") == ["#ff0000"]
    refute has_element?(view, "#color-error")
  end

  test "a message goes away with the next action", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    assert render_hook(view, "copied", %{"ok" => true}) =~ "CSS copiado."
    refute view |> element("#new-theme") |> render_click() =~ "CSS copiado."
  end

  test "a modal dialog shows its own messages", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    view |> element("#show-css") |> render_click()
    assert has_element?(view, "dialog#css-dialog")

    render_hook(view, "copied", %{"ok" => true})
    assert has_element?(view, "#css-dialog [aria-live=polite]:not([role]) p", "CSS copiado.")
    refute has_element?(view, "#flash-group #flash-info")
  end

  test "Tab enters the color grid once, at the current color", %{conn: conn} do
    {:ok, view, _html} = open(conn)
    view |> element("#swatch-primary") |> render_click()
    assert attributes(view, "#color-grid button[tabindex='0']", "aria-label") == ["slate-50"]

    view |> element(~s(#color-grid button[aria-label="red-500"])) |> render_click()
    assert attributes(view, "#color-grid button[tabindex='0']", "aria-label") == ["red-500"]
  end

  test "keeps the screens as they are shown in the address, to reload or share", %{conn: conn} do
    {:ok, view, _html} = open(conn, "screens")

    view |> element("#screen-painel") |> render_click()
    view |> element("#width-320") |> render_click()
    view |> element("#compare") |> render_click()

    # the parameters are written in alphabetical order
    address = ~p"/design-system?compare=1&screen=painel&section=screens&width=320"
    assert_patch(view, address)

    {:ok, fresh, _html} = live(build_conn(), address)
    assert has_element?(fresh, ~s(#screen-painel[aria-current="page"]))
    assert has_element?(fresh, ~s(#width-320[aria-pressed="true"]))
    assert has_element?(fresh, ~s(#compare[aria-pressed="true"]))
    assert has_element?(fresh, ~s(#preview[data-width="320"]))

    {:ok, unknown, _html} =
      live(build_conn(), ~p"/design-system?section=screens&screen=x&width=9")

    assert has_element?(unknown, ~s(#screen-login[aria-current="page"]))
    assert has_element?(unknown, ~s(#width-fit[aria-pressed="true"]))
  end

  test "Restaurar says what it did and how to get the changes back", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    assert view |> element("#revert") |> render_click() =~ "Nada a restaurar"

    render_hook(view, "shape", %{"name" => "radius-box", "option" => "2rem"})
    assert view |> element("#revert") |> render_click() =~ "Desfazer (Ctrl+Z) traz"

    render_hook(view, "undo", %{})
    assert theme(view, "light").vars["--radius-box"] == "2rem"
  end

  test "writes measures with a decimal comma and keeps the point in the values", %{conn: conn} do
    {:ok, view, _html} = open(conn)
    assert view |> element("#suggest-primary-content-on-primary-100") |> render() =~ ~r/\d,\d\d:1/

    go(view, "typography")
    assert has_element?(view, "#line-height-value", "1,50")
    refute Enum.any?(attributes(view, "#typography input", "value"), &(&1 =~ ","))
  end

  test "adjusts the sizes and goes back to the default", %{conn: conn} do
    {:ok, view, _html} = open(conn, "typography")

    assert has_element?(view, "#reset-typography[disabled]")
    view |> element("#typography") |> render_change(%{"line_height" => "1.7"})

    assert style(view, "#type-preview") =~ "--text-base--line-height: 1.7"
    assert has_element?(view, "#line-height-value", "1,70")

    view |> element("#reset-typography") |> render_click()
    assert style(view, "#type-preview") =~ "--text-base--line-height: 1.5"
  end

  test "tells the WCAG level of each use of a color", %{conn: conn} do
    {:ok, view, _html} = open(conn)

    # black on white
    assert has_element?(view, "dd", "AAA")
    view |> element("#swatch-primary") |> render_click()
    render_hook(view, "color", %{"value" => "#ffd400"})

    # yellow as text is a use the color does not have: nothing is said about it
    refute has_element?(view, "dd", "Não passa")

    view |> element(~s(button[phx-value-color="primary-content"])) |> render_click()
    render_hook(view, "color", %{"value" => "#ffd400"})
    assert has_element?(view, "dd", "Não passa")
    assert has_element?(view, "#wcag-summary", "no nível AA")
  end

  test "every example screen is one click away, with its code", %{conn: conn} do
    assert Enum.sort(Enum.flat_map(Patterns.groups(), &elem(&1, 1))) ==
             Enum.sort(Patterns.ids())

    {:ok, view, _html} = open(conn, "screens")
    refute has_element?(view, "select[name=screen]")

    for id <- Patterns.ids() do
      view |> element("#screen-#{id}") |> render_click()

      assert has_element?(view, ~s(#screen-#{id}[aria-current="page"]))
      assert has_element?(view, "#screen-code-#{id} pre")
      assert Screens.source(id) =~ "<"
      assert [src] = attributes(view, "#preview-frame-0", "data-src")
      assert src =~ "/design-system/preview/#{id}?"
    end
  end

  test "shows the code marked in the structure of a pattern as code", %{conn: conn} do
    {:ok, view, _html} = open(conn, "screens")

    for {id, code} <- [{"vazio", "<.table>"}, {"etapas", "steps"}] do
      view |> element("#screen-#{id}") |> render_click()

      assert has_element?(view, "li code", code)
      refute has_element?(view, "li", "`")
    end
  end

  test "leaves the tables of the model screens without a second frame", %{conn: conn} do
    for {path, id} <- [
          {~p"/design-system/preview/painel", "dashboard-orders"},
          {~p"/design-system/preview/etapas?variant=revisao", "review-items"}
        ] do
      {:ok, view, _html} = live(conn, path)

      assert has_element?(view, "##{id}")
      refute has_element?(view, ".card ##{id}")
    end
  end

  test "loads the content with skeletons only, and says so to screen readers", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system/preview/carregando")

    assert has_element?(view, ".skeleton")
    assert has_element?(view, ~s|p.sr-only[aria-live="polite"]:not([role])|, "Carregando os pedidos")
    refute has_element?(view, ".loading")
  end

  test "every variant of a screen is one click away, with its code", %{conn: conn} do
    {:ok, view, _html} = open(conn, "screens")

    for pattern <- Patterns.all() do
      view |> element("#screen-#{pattern.id}") |> render_click()
      assert has_element?(view, "#variants") == (pattern.variants != []), pattern.id

      for %{id: variant} <- pattern.variants do
        view |> element("#variant-#{variant}") |> render_click()

        # login is the screen shown without `?screen=`
        screen = if pattern.id != "login", do: pattern.id
        params = [section: "screens", screen: screen, variant: variant]
        assert_patched(view, ~p"/design-system?#{Enum.filter(params, &elem(&1, 1))}")

        assert has_element?(view, ~s(#variant-#{variant}[aria-current="true"]))
        assert has_element?(view, "#screen-code-#{pattern.id}-#{variant} pre")
        assert has_element?(view, ~s(iframe[data-src*="variant=#{variant}"]))
        assert Screens.source(pattern.id, variant) != Screens.source(pattern.id)

        view |> element("#variant-padrao") |> render_click()
        assert has_element?(view, "#screen-code-#{pattern.id} pre")
      end
    end
  end

  test "shows every component of the catalog, with its code", %{conn: conn} do
    sections = ~w(actions inputs data feedback navigation layout mockups)

    shown =
      for section <- sections, reduce: [] do
        shown ->
          {:ok, view, _html} = open(conn, section)
          ids = attributes(view, "article[id^=component-]", "id")

          for "component-" <> id <- ids do
            assert has_element?(view, "#code-#{id} pre")
          end

          shown ++ ids
      end

    assert Enum.sort(shown) ==
             Enum.sort(for component <- Catalog.all(), do: "component-#{component.id}")
  end

  test "closes the modal of the form example from the server", %{conn: conn} do
    {:ok, view, _html} = open(conn, "actions")

    view |> form("#demo-modal-save", %{note: "ok"}) |> render_submit()

    assert_push_event(view, "ui:hide-modal", %{id: "demo-modal-form"})
  end

  test "sends a file to the upload example and removes it", %{conn: conn} do
    {:ok, view, _html} = open(conn, "inputs")

    view
    |> file_input("#demo-upload-form", :example, [
      %{name: "nota.pdf", content: "%PDF", type: "application/pdf"}
    ])
    |> render_upload("nota.pdf")

    assert has_element?(view, "#component-upload p[aria-live=polite]:not([role])", "Enviado")

    view |> element("#component-upload button[aria-label='Remover nota.pdf']") |> render_click()

    refute has_element?(view, "#component-upload p[aria-live=polite]:not([role])")
  end

  test "changes the page of the pagination example", %{conn: conn} do
    {:ok, view, _html} = open(conn, "navigation")

    view |> element("#component-pagination button[aria-label='Página 3']") |> render_click()

    assert has_element?(
             view,
             "#component-pagination button[aria-label='Página 3'][aria-current=page]"
           )
  end

  test "warns about the weights a family has no file for", %{conn: conn} do
    {:ok, view, _html} = open(conn, "typography")

    for weight <- ~w(Regular Medium Black) do
      upload(view, :font, "Marca-#{weight}.woff2", "wOF2 #{weight}", "font/woff2")
    end

    refute has_element?(view, "#role-sans-weights")
    view |> form("#role-sans", %{"family" => "Marca"}) |> render_change()

    note = view |> element("#role-sans-weights") |> render()
    assert note =~ "Faltam os pesos 600 e 700: aparece o 500."
    assert note =~ "Adicione o SemiBold (600) e o Bold (700)."
  end

  test "the preview shows the logo being edited", %{conn: conn} do
    logo = String.duplicate("a", 64) <> ".png"

    {:ok, view, _html} = live(conn, "/design-system/preview/login?logo=#{logo}")
    assert has_element?(view, ~s(img[src="/design-system/files/logo/#{logo}"]))
  end

  test "each tab of the detail screen has its own address", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system/preview/detalhe")
    assert has_element?(view, "a.tab[aria-current=page]", "Dados")
    refute has_element?(view, "#order-items")

    view |> element("a.tab", "Itens") |> render_click()
    assert_patched(view, ~p"/design-system/preview/detalhe?tab=itens")
    assert has_element?(view, "a.tab[aria-current=page]", "Itens")
    assert has_element?(view, "#order-items td", "Meia esportiva")

    view |> element("a.tab", "Histórico") |> render_click()
    assert_patched(view, ~p"/design-system/preview/detalhe?tab=historico")

    # who did it, what and when, the newest first
    times =
      view
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("ul.timeline time")
      |> Enum.map(&LazyHTML.text/1)

    assert times == ["15/10/2026 08:40", "14/10/2026 09:20", "14/10/2026 09:12"]
    assert has_element?(view, "ul.timeline li strong", "Rafael Nunes")

    # the dangerous action is on every tab
    assert has_element?(view, "#cancel-order")

    {:ok, view, _html} = live(conn, ~p"/design-system/preview/detalhe?tab=nada")
    assert has_element?(view, "a.tab[aria-current=page]", "Dados")
  end

  test "each tab of the settings screen has its own content", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system/preview/configuracoes")
    assert has_element?(view, "#profile-form")

    view |> element("a.tab", "Segurança") |> render_click()
    assert_patched(view, ~p"/design-system/preview/configuracoes?tab=seguranca")
    assert has_element?(view, "#password-form input[type=password]")
    refute has_element?(view, "#profile-form")

    view |> element("a.tab", "Cobrança") |> render_click()
    assert_patched(view, ~p"/design-system/preview/configuracoes?tab=cobranca")
    assert has_element?(view, "#invoices td", "R$ 49,00")
    refute has_element?(view, "#password-form")
  end

  test "confirming in the examples closes the confirmation and says it worked", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system/preview/lista?variant=selecao")
    view |> element("#cancel-orders button", "Cancelar pedidos") |> render_click()
    assert_push_event(view, "ui:hide-modal", %{id: "cancel-orders"})
    assert has_element?(view, "#flash-info", "2 pedidos cancelados.")
    refute has_element?(view, "input[type=checkbox][checked]")

    {:ok, view, _html} = live(conn, ~p"/design-system/preview/detalhe")
    view |> element("#cancel-order button", "Cancelar pedido") |> render_click()
    assert_push_event(view, "ui:hide-modal", %{id: "cancel-order"})
    assert has_element?(view, "#flash-info", "Pedido 1042 cancelado.")
  end

  test "the form with an upload shows the progress, the file sent and the one refused", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/design-system/preview/formulario?variant=arquivo")
    assert has_element?(view, "#expense-form button[phx-disable-with='Salvando…']")
    refute has_element?(view, "#expense-form ul")

    view |> form("#expense-form", %{expense: %{description: "Hotel"}}) |> render_change()
    receipt = receipt(view, "nota.pdf", "application/pdf")

    render_upload(receipt, "nota.pdf", 50)
    assert has_element?(view, "#expense-form progress[value='50']")
    render_upload(receipt, "nota.pdf", 50)
    assert has_element?(view, "#expense-form p[aria-live=polite]:not([role])", "Enviado")
    refute has_element?(view, "#expense-form progress")
    # what was typed survives the render of the upload
    assert has_element?(view, "#expense_description[value='Hotel']")

    view |> element("button[aria-label='Remover nota.pdf']") |> render_click()
    refute has_element?(view, "#expense-form ul")

    refused = receipt(view, "nota.exe", "application/x-msdownload")
    assert {:error, [[_ref, :not_accepted]]} = render_upload(refused, "nota.exe")
    assert has_element?(view, "#expense-form [role=alert]", "Este tipo de arquivo não é aceito")
    refute has_element?(view, "#expense-form progress")
  end

  test "the form that picks a record searches, keeps the choice and does not move it", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/design-system/preview/formulario?variant=escolha")

    radios = fn -> view |> render() |> String.split(~s(type="radio")) |> length() |> Kernel.-(1) end
    status = fn -> view |> element("p[aria-live=polite]") |> render() end

    assert radios.() == 5
    assert status.() =~ "12 clientes encontrados"
    # Enter in the search field submits its own form, not the one that saves
    assert has_element?(view, "#customer-search[phx-submit=search-customers] input[type=search]")
    refute has_element?(view, "#purchase-form input[type=search]")

    # saved without a customer: the summary on top and the error below the options
    refute has_element?(view, "[data-error-summary]", "Corrija")
    view |> form("#purchase-form") |> render_submit()
    assert has_element?(view, "[data-error-summary]", "Corrija 1 campo para salvar")
    assert has_element?(view, "#purchase-form fieldset", "escolha um cliente")

    view |> form("#customer-search", %{"q" => "marcos"}) |> render_change()
    assert radios.() == 1
    assert status.() =~ "1 cliente encontrado"

    render_change(view, "validate", %{"purchase" => %{"customer_id" => "12"}})
    assert has_element?(view, "input[type=radio][value='12'][checked]")
    refute has_element?(view, "#purchase-form fieldset", "escolha um cliente")
    refute has_element?(view, "[data-error-summary]", "Corrija")

    # the chosen one stays in sight under a search that does not match it
    view |> form("#customer-search", %{"q" => "ana"}) |> render_change()
    assert has_element?(view, "input[type=radio][value='12'][checked]")
    assert radios.() == 3

    # choosing another one does not search again, so the options stay where they are
    render_change(view, "validate", %{"purchase" => %{"customer_id" => "1"}})
    assert has_element?(view, "input[type=radio][value='12']")
    assert has_element?(view, "input[type=radio][value='1'][checked]")

    view |> form("#customer-search", %{"q" => "zz"}) |> render_change()
    assert status.() =~ "Nenhum cliente encontrado"
    assert radios.() == 1
  end

  test "the step of the items has its rows, and the review goes back to it", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system/preview/etapas?variant=revisao")
    view |> element("a", "os itens") |> render_click()
    assert_patch(view, ~p"/design-system/preview/etapas?variant=itens")

    # the same items as the review, with nothing to fix
    assert has_element?(view, "#items-step input[name='order[items][1][product]']")
    assert has_element?(view, "#items-step input[name='order[items][1][quantity]'][value='2']")
    refute render(view) =~ "Há itens para corrigir"
    view |> element("button", "Adicionar item") |> render_click()
    assert has_element?(view, "#items-step input[name='order[items][2][product]']")
    view |> element("button[aria-label='Remover o item 3']") |> render_click()
    refute has_element?(view, "#items-step input[name='order[items][2][product]']")
  end

  test "the form with repeated rows adds, removes and shows the error of each row", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/design-system/preview/formulario?variant=itens")
    assert has_element?(view, "input[name='order[items][0][product]'][value='Tênis de caminhada']")
    assert has_element?(view, "#order-form", "precisa ser maior que zero")
    refute has_element?(view, "#order-form", "escolha um produto")

    # the price is typed with a comma, in a text input
    price = "input[name='order[items][0][price]'][inputmode='decimal'][value='199,90']"
    assert has_element?(view, price)
    refute has_element?(view, "#order-form", "escreva um valor")

    items = %{"0" => %{"_persistent_id" => "0", "price" => "doze"}}
    render_change(view, "validate", %{"order" => %{"items" => items}})
    assert has_element?(view, "#order-form", "escreva um valor, como 12,50")

    {:ok, view, _html} = live(conn, ~p"/design-system/preview/formulario?variant=itens")

    # a sample row keeps its error while the person changes another field
    meia = %{"_persistent_id" => "1", "quantity" => "0", "_unused_quantity" => ""}
    tenis = %{"_persistent_id" => "0", "product" => "Tênis de caminhada", "quantity" => "1"}
    items = %{"0" => tenis, "1" => Map.put(meia, "product", "Meia esportiva")}
    render_change(view, "validate", %{"order" => %{"items" => items}})
    assert has_element?(view, "#order-form", "precisa ser maior que zero")

    view |> element("button", "Adicionar item") |> render_click()
    assert has_element?(view, "input[name='order[items][2][product]']")
    # a row just added has no error
    refute has_element?(view, "#order-form", "escolha um produto")

    view
    |> form("#order-form", %{order: %{items: %{"2" => %{product: "", quantity: "3"}}}})
    |> render_change()

    assert has_element?(view, "#order-form", "escolha um produto")

    view |> element("button[aria-label='Remover o item 2']") |> render_click()
    refute has_element?(view, "input[value='Meia esportiva']")
    refute has_element?(view, "#order-form", "precisa ser maior que zero")
    # the added row is now the second, with what was typed in it
    assert has_element?(view, "input[name='order[items][1][quantity]'][value='3']")

    for _ <- 1..2 do
      view |> element("button[aria-label='Remover o item 1']") |> render_click()
    end

    refute has_element?(view, "input[name^='order[items]']")
    refute has_element?(view, "[role=alert]", "Há itens para corrigir")
  end

  defp receipt(view, name, type) do
    file_input(view, "#expense-form", :receipt, [%{name: name, content: "%PDF-1.4", type: type}])
  end

  test "the preview renders each screen and ignores unknown parameters", %{conn: conn} do
    for id <- Patterns.ids() do
      assert {:ok, _view, html} = live(conn, ~p"/design-system/preview/#{id}")
      assert html =~ "<", id
    end

    for pattern <- Patterns.all(), %{id: variant} <- pattern.variants do
      assert {:ok, _view, _html} =
               live(conn, ~p"/design-system/preview/#{pattern.id}?variant=#{variant}")
    end

    for {variant, title} <- [
          {"cadastro", "Criar conta"},
          {"recuperacao", "Recuperar senha"},
          {"confira-email", "Confira seu e-mail"}
        ] do
      {:ok, view, _html} = live(conn, ~p"/design-system/preview/login?variant=#{variant}")
      assert has_element?(view, "h1", title)
    end

    {:ok, view, _html} = live(conn, ~p"/design-system/preview/login?variant=erro")
    assert has_element?(view, "[role=alert]", "E-mail ou senha incorretos.")

    {:ok, view, _html} = live(conn, ~p"/design-system/preview/lista?variant=sem-resultado")
    # in the place of the table, so that the copy also works with a stream
    assert has_element?(view, "table + div button", "Limpar busca")

    {:ok, view, _html} =
      live(conn, ~p"/design-system/preview/detalhe?variant=nao-encontrado")

    # the top of the page stays above the empty state
    assert has_element?(view, "h1", "Pedido")
    assert has_element?(view, "[data-empty-state] h2", "Pedido não encontrado")

    {:ok, view, _html} = live(conn, ~p"/design-system/preview/sem-permissao")
    assert has_element?(view, "h1", "Pedidos")
    assert has_element?(view, "[data-empty-state] a", "Voltar ao início")

    {:ok, view, _html} = live(conn, ~p"/design-system/preview/lista?variant=selecao")
    assert has_element?(view, "p[aria-live=polite]:not([role])", "2 itens selecionados")
    view |> element("thead input[type=checkbox]") |> render_click()
    assert has_element?(view, "p[aria-live=polite]:not([role])", "4 itens selecionados")
    view |> element("input[phx-value-id='1042']") |> render_click()
    assert has_element?(view, "p[aria-live=polite]:not([role])", "3 itens selecionados")
    view |> element("button", "Limpar seleção") |> render_click()
    refute has_element?(view, "input[type=checkbox][checked]")

    {:ok, view, _html} =
      live(conn, ~p"/design-system/preview/nada?theme=nada&logo=../x&variant=nada")

    assert has_element?(view, "h1", "Entrar")
    render_hook(view, "page", %{"page" => "-1"})
    assert has_element?(view, "h1", "Entrar")
  end
end
