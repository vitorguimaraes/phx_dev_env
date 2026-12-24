defmodule __APP_WEB_MODULE__.DesignSystem.PreviewLive do
  @moduledoc """
  The page inside the preview frame of `/design-system`: one board rendered with the
  application's components. The theme being edited arrives as CSS variables, set on this
  document by the parent page, and as the model, for the boards that show values.
  """
  use __APP_WEB_MODULE__, :live_view

  alias __APP_WEB_MODULE__.DesignSystem.Boards
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.Endpoint

  @impl true
  def mount(%{"board" => board} = params, _session, socket) do
    session = params["s"]

    if connected?(socket) and is_binary(session) and session =~ ~r/\A[\w-]{12}\z/ do
      Endpoint.subscribe("design_system:" <> session)
      Endpoint.broadcast("design_system_parent:" <> session, "ready", %{})
    end

    model =
      case Model.load(Model.root()) do
        {:ok, model} -> model
        {:error, _, model} -> model
      end

    {:ok,
     assign(socket,
       page_title: "Prévia",
       board: board,
       model: model,
       theme_name: theme_name(params["theme"]),
       screen: screen(params["screen"]),
       logo: logo_url(params["logo"]),
       month: Date.utc_today(),
       selected_date: Date.utc_today(),
       page: 2
     )}
  end

  # the tabs of the examples patch this page
  @impl true
  def handle_params(params, _uri, socket),
    do: {:noreply, assign(socket, screen: screen(params["screen"]))}

  @impl true
  def handle_info(%{event: "model", payload: %{model: model}}, socket),
    do: {:noreply, assign(socket, model: model)}

  @impl true
  def handle_event("select-date", %{"date" => date}, socket),
    do: {:noreply, assign(socket, selected_date: date(date, socket.assigns.selected_date))}

  def handle_event("show-month", %{"date" => date}, socket),
    do: {:noreply, assign(socket, month: date(date, socket.assigns.month))}

  def handle_event("page", %{"page" => page}, socket) do
    case Integer.parse(page) do
      {number, ""} when number > 0 -> {:noreply, assign(socket, page: number)}
      _ -> {:noreply, socket}
    end
  end

  # the other forms and buttons of the examples do nothing
  def handle_event(_event, _params, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns,
        theme: Model.theme(assigns.model, assigns.theme_name) || hd(assigns.model.themes)
      )

    ~H"""
    <Boards.board
      name={@board}
      model={@model}
      theme={@theme}
      screen={@screen}
      logo={@logo}
      month={@month}
      selected_date={@selected_date}
      page={@page}
    />
    """
  end

  defp screen(id), do: if(id in Patterns.ids(), do: id, else: "login")

  defp date(value, fallback) do
    case Date.from_iso8601(value) do
      {:ok, date} -> date
      {:error, _} -> fallback
    end
  end

  # the theme asked for may not be saved yet (new, duplicated or renamed): it only arrives with
  # the model of the parent page, so the name is kept and looked up on each render
  defp theme_name(name), do: if(is_binary(name) and Theme.valid_name?(name), do: name)

  defp logo_url(name) do
    if is_binary(name) and name =~ ~r/\A[0-9a-f]{64}\.(svg|png|jpg|webp)\z/,
      do: ~p"/design-system/files/logo/#{name}"
  end
end

defmodule __APP_WEB_MODULE__.DesignSystem.PreviewLayout do
  @moduledoc """
  The document of the preview frame: the application's CSS and JavaScript, without the theme
  switcher, so only the parent page sets the theme.
  """
  use __APP_WEB_MODULE__, :html

  def root(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="pt-BR" data-theme={assigns[:theme_name]}>
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <meta name="csrf-token" content={get_csrf_token()} />
        <title>Prévia do design system</title>
        <link phx-track-static rel="stylesheet" href={~p"/assets/css/app.css"} />
        <script defer phx-track-static type="text/javascript" src={~p"/assets/js/app.js"}>
        </script>
      </head>
      <body class="bg-base-100 text-base-content">
        {@inner_content}
      </body>
    </html>
    """
  end
end
