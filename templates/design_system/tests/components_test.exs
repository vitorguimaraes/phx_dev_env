defmodule __APP_WEB_MODULE__.DesignSystem.ComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component, only: [sigil_H: 2]
  import Phoenix.LiveViewTest
  import __APP_WEB_MODULE__.CoreComponents, only: [button: 1]
  import __APP_WEB_MODULE__.UI.DataDisplay, only: [badge: 1]
  import __APP_WEB_MODULE__.UI.Feedback, only: [alert: 1]
  import __APP_WEB_MODULE__.UI.Navigation, only: [text_link: 1]

  alias __APP_WEB_MODULE__.DesignSystem.Boards
  alias __APP_WEB_MODULE__.DesignSystem.Catalog
  alias __APP_WEB_MODULE__.DesignSystem.Gallery
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.Screens

  # the components of daisyUI 5.5.20; review this list when the version in mix.exs changes
  @daisyui ~w(alert avatar badge breadcrumbs button calendar card carousel chat checkbox
              collapse countdown diff divider dock drawer dropdown fab fieldset fileinput filter
              footer hero hover3d hovergallery indicator input kbd label link list loading mask
              menu mockup modal navbar progress radialprogress radio range rating select skeleton
              stack stat status steps swap tab table textarea textrotate timeline toast toggle
              tooltip validator)

  @date ~D[2026-10-14]

  defp demo_assigns, do: [month: @date, selected_date: @date, page: 2]

  test "the catalog covers every daisyUI component, without repeating one" do
    ids = Enum.map(Catalog.all(), & &1.id)

    assert @daisyui -- ids == []
    assert ids == Enum.uniq(ids)
    assert Enum.all?(Catalog.all(), &List.keymember?(Catalog.groups(), &1.group, 0))
  end

  test "every component exists and every screen pattern names components of the catalog" do
    for component <- Catalog.all(), function <- component.functions do
      assert function_exported?(Code.ensure_loaded!(component.module), function, 1),
             "#{component.id}: #{inspect(component.module)}.#{function}/1"
    end

    ids = Enum.map(Catalog.all(), & &1.id)

    for pattern <- Patterns.all() do
      assert pattern.components -- ids == [], "#{pattern.id}"
    end
  end

  test "every example of the catalog compiles without warnings and renders" do
    for {component, index} <- Enum.with_index(Catalog.all()) do
      module = "#{inspect(__MODULE__)}.Example#{index}"

      code = """
      defmodule #{module} do
        use __APP_WEB_MODULE__, :html

        def example(assigns) do
          ~H\"""
          #{String.replace(String.trim(component.example), "\n", "\n    ")}
          \"""
        end
      end
      """

      {[{compiled, _}], diagnostics} =
        Code.with_diagnostics(fn -> Code.compile_string(code) end)

      assert diagnostics == [], "#{component.id}: #{inspect(diagnostics)}"

      assigns = [
        rows: [%{name: "Ana", total: "R$ 1,00"}],
        form: Phoenix.Component.to_form(%{}, as: "example"),
        today: @date,
        flash: %{}
      ]

      assert render_component(&compiled.example/1, assigns) =~ "<", component.id
    end
  end

  test "every component has a demo" do
    for component <- Catalog.all() do
      html = render_component(&Gallery.demo/1, [{:id, component.id} | demo_assigns()])
      assert html =~ "<", component.id
    end
  end

  # soft, outline and dash of daisyUI paint the text with the color, and a theme may not have it
  # readable: the default variants must be readable with any theme
  test "the default components do not depend on a color being readable as text" do
    assigns = %{}

    alert =
      rendered_to_string(~H"""
      <.alert kind="warning">Estoque baixo.</.alert>
      """)

    assert alert =~ "alert-soft text-base-content"
    assert alert =~ "text-warning"

    button =
      rendered_to_string(~H"""
      <.button>Cancelar</.button>
      """)

    refute button =~ "btn-primary"

    neutral =
      rendered_to_string(~H"""
      <.badge color="neutral" variant="soft">Rascunho</.badge>
      <.text_link color="neutral" navigate="/">Ajuda</.text_link>
      """)

    refute neutral =~ "badge-neutral"
    refute neutral =~ "link-neutral"
  end

  test "every screen and board renders" do
    {:ok, model} = Model.load(File.cwd!())

    for id <- Patterns.ids() do
      assert render_component(&Screens.screen/1, id: id, page: 1) =~ "<", id
    end

    for {board, _title} <- Boards.all(), theme <- model.themes do
      assigns = [name: board, model: model, theme: theme, screen: "login", logo: nil]
      assert render_component(&Boards.board/1, assigns ++ demo_assigns()) =~ "<", board
    end
  end
end
