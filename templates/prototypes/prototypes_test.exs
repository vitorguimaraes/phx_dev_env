defmodule __APP_WEB_MODULE__.PrototypesTest do
  use __APP_WEB_MODULE__.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias __APP_WEB_MODULE__.Prototypes

  defmodule Named do
    @moduledoc false
    def __prototype__, do: %{name: "Lista de pedidos"}
  end

  test "lists the prototypes", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/dev/prototypes")

    for prototype <- Prototypes.list() do
      assert html =~ prototype.name
    end
  end

  test "renders every state and variant of every prototype", %{conn: conn} do
    for prototype <- Prototypes.list(),
        state <- prototype.states,
        variant <- if(prototype.variants == [], do: [nil], else: prototype.variants) do
      path = Prototypes.prototype_path(prototype.path, state, variant)

      assert {:ok, _view, _html} = live(conn, path), "#{path} does not render"
    end
  end

  test "names the tab after the prototype, unless the screen has a title of its own" do
    socket = %Phoenix.LiveView.Socket{}
    titled = Phoenix.Component.assign(socket, :page_title, "Pedidos")
    url = "http://localhost/dev/prototypes/orders"

    assert Prototypes.assign_prototype(socket, Named, %{}, url).assigns.page_title ==
             "Lista de pedidos"

    assert Prototypes.assign_prototype(titled, Named, %{}, url).assigns.page_title == "Pedidos"
  end

  test "shows a prototype in the mobile and desktop frames", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/dev/prototypes/frame?#{[path: "/dev/prototypes/orders"]}")

    assert html =~ ~s(src="/dev/prototypes/orders?embed=1")
  end

  test "frames only the prototypes", %{conn: conn} do
    assert {:error, {:live_redirect, %{to: "/dev/prototypes"}}} =
             live(conn, ~p"/dev/prototypes/frame?#{[path: "https://example.com"]}")
  end
end
