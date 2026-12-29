defmodule __APP_WEB_MODULE__.DesignSystem.PreviewFrames do
  @moduledoc """
  The frames that show an example screen at `/design-system`, at a chosen width and, to compare,
  once for each color scheme. A hook sets the variables of the theme being edited on their
  documents, so nothing is compiled or reloaded.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.CSS
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Model

  @widths ~w(fit 320 768 1280)

  @doc "The widths a screen can be shown at."
  def widths, do: @widths

  attr :screen, :string, required: true
  attr :variant, :string, required: true
  attr :model, :map, required: true
  attr :theme, :map, required: true, doc: "the theme under edit"
  attr :width, :string, required: true
  attr :compare, :boolean, required: true
  attr :connected, :boolean, required: true

  def frames(assigns) do
    assigns = assign(assigns, shown: shown(assigns.model, assigns.theme, assigns.compare))

    ~H"""
    <div
      id="preview"
      phx-hook=".Preview"
      data-preview={data(@model, @shown)}
      data-width={@width}
      class="flex h-[70dvh] min-h-112 gap-3"
    >
      <p :if={!@connected} aria-live="polite" class="m-auto text-sm text-base-content/70">
        Carregando a prévia…
      </p>
      <div
        :for={{theme, index} <- Enum.with_index(@shown)}
        :if={@connected}
        data-frame
        class="flex min-w-0 flex-1 flex-col"
      >
        <p :if={@compare} class="mb-1 flex text-xs font-medium">
          <span translate="no" class="truncate">{theme.name}</span>
          <span :if={theme.name == @theme.name} class="shrink-0">&nbsp;· em edição</span>
          <span :if={length(@shown) == 1} class="shrink-0 text-base-content/70">
            &nbsp;· nenhum tema {other_scheme(theme.scheme)} para comparar
          </span>
        </p>
        <div data-box class="min-h-0 flex-1 overflow-hidden rounded-box border border-base-300">
          <iframe
            id={"preview-frame-#{index}"}
            phx-update="ignore"
            data-theme={theme.name}
            data-src={src(@screen, @variant, theme, @model.logo)}
            title={"Prévia do tema #{theme.name}"}
            class="block h-full w-full bg-base-100"
          ></iframe>
        </div>
      </div>
    </div>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".Preview">
      // applies the variables of the theme to the document of each preview frame, without
      // reloading it or recompiling any CSS, and fits the frames to the chosen width
      export default {
        mounted() {
          this.onLoad = event => this.apply(event.target)
          this.observer = new ResizeObserver(() => this.layout())
          this.observer.observe(this.el)
          this.updated()
        },
        updated() {
          this.el.querySelectorAll("iframe").forEach(frame => {
            if (!frame.watched) {
              frame.watched = true
              frame.addEventListener("load", this.onLoad)
            }
            this.show(frame)
            this.apply(frame)
          })
          this.layout()
        },
        destroyed() {
          this.observer.disconnect()
        },
        // another screen or variant is reached by the LiveView inside the frame: loading its
        // document again would blank it on every click
        show(frame) {
          frame.title = `Prévia do tema ${frame.dataset.theme}`
          const url = frame.dataset.src
          if (frame.shown === url) return
          frame.shown = url
          const socket = frame.contentWindow?.liveSocket
          if (socket?.isConnected()) socket.js().navigate(url, {replace: true})
          else frame.src = url
        },
        apply(frame) {
          const doc = frame.contentDocument
          if (!doc || !doc.head || doc.URL === "about:blank") return
          this.listen(doc)
          const data = JSON.parse(this.el.dataset.preview)
          const variables = data.themes[frame.dataset.theme]
          if (!variables) return
          const root = doc.documentElement
          root.setAttribute("data-theme", frame.dataset.theme)
          variables.forEach(([name, value]) => root.style.setProperty(name, value))
          let fonts = doc.getElementById("ds-fonts")
          if (!fonts) {
            fonts = doc.createElement("style")
            fonts.id = "ds-fonts"
            doc.head.appendChild(fonts)
          }
          if (fonts.textContent !== data.fonts) fonts.textContent = data.fonts
        },
        listen(doc) {
          if (doc.listened) return
          doc.listened = true
          // the shortcuts of the page work with the focus here too, except in its fields
          doc.addEventListener("keydown", event => {
            if (!(event.ctrlKey || event.metaKey)) return
            const field = event.target.closest("input, textarea, select, [contenteditable]")
            if (field && event.key.toLowerCase() !== "s") return
            if (!this.el.dispatchEvent(new KeyboardEvent("keydown", event))) {
              event.preventDefault()
            }
          })
          // the links of the examples must not take the frame elsewhere: only a patch of the
          // same screen, as of its tabs, goes through
          doc.addEventListener("click", event => {
            const link = event.target.closest("a[href]")
            if (!link || link.getAttribute("href").startsWith("#")) return
            if (link.dataset.phxLink === "patch" && link.pathname === doc.location.pathname) return
            event.preventDefault()
            event.stopPropagation()
          }, true)
        },
        layout() {
          const width = parseInt(this.el.dataset.width, 10)
          this.el.querySelectorAll("[data-box]").forEach(box => {
            const frame = box.querySelector("iframe")
            if (!width) {
              frame.style.cssText = ""
              return
            }
            const scale = Math.min(1, box.clientWidth / width)
            const left = Math.max(0, (box.clientWidth - width * scale) / 2)
            frame.style.cssText =
              `width:${width}px;max-width:none;height:${box.clientHeight / scale}px;` +
              `margin-left:${left}px;transform:scale(${scale});transform-origin:top left;` +
              "box-shadow:0 0 0 1px var(--color-base-300)"
          })
        }
      }
    </script>
    """
  end

  # in the comparison, the theme being edited and one of the other color scheme, light first
  defp shown(model, theme, true) do
    [theme, Model.counterpart(model, theme)]
    |> Enum.reject(&is_nil/1)
    |> Enum.sort_by(&(&1.scheme != "light"))
  end

  defp shown(_model, theme, false), do: [theme]

  defp data(model, themes) do
    Jason.encode!(%{
      themes:
        Map.new(themes, fn theme ->
          {theme.name, Enum.map(CSS.variables(model, theme), &Tuple.to_list/1)}
        end),
      fonts: Fonts.face_css(model.fonts.families, &"/design-system/files/fonts/#{&1}")
    })
  end

  defp src(screen, variant, theme, logo) do
    logo = if logo, do: [logo: "#{logo.digest}.#{logo.ext}"], else: []
    variant = if variant, do: [variant: variant], else: []

    ~p"/design-system/preview/#{screen}?#{[theme: theme.name] ++ variant ++ logo}"
  end

  defp other_scheme("light"), do: "escuro"
  defp other_scheme("dark"), do: "claro"
end

defmodule __APP_WEB_MODULE__.DesignSystem.PreviewLive do
  @moduledoc """
  The page inside a preview frame of `/design-system`: one example screen rendered with the
  application's components. The parent page sets the theme being edited on this document.
  """
  use __APP_WEB_MODULE__, :live_view

  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.Screens
  alias __APP_WEB_MODULE__.DesignSystem.Theme

  @impl true
  def mount(params, _session, socket) do
    {:ok,
     socket
     |> assign(
       page_title: "Prévia",
       theme_name: theme_name(params["theme"]),
       logo: logo_url(params["logo"]),
       page: 2,
       selected: ["1042", "1041"],
       expense: Screens.new_expense(),
       choice: Screens.new_choice(),
       account: %{"name" => ""}
     )
     |> allow_upload(:receipt, Screens.upload_options())}
  end

  # the tabs of the examples patch this page
  @impl true
  def handle_params(params, _uri, socket) do
    screen = screen(params["screen"])

    # what was typed in the rows stays between the variants of a screen
    socket =
      if screen == socket.assigns[:screen],
        do: socket,
        else: assign(socket, order: sample_order(screen))

    {:noreply,
     assign(socket,
       screen: screen,
       variant: variant(screen, params["variant"]),
       tab: tab(screen, params["tab"])
     )}
  end

  @impl true
  def handle_event("page", %{"page" => page}, socket) do
    case Integer.parse(page) do
      {number, ""} when number > 0 -> {:noreply, assign(socket, page: number)}
      _ -> {:noreply, socket}
    end
  end

  # the selection of the list
  def handle_event("select-row", %{"id" => id}, socket) do
    selected = socket.assigns.selected

    selected =
      cond do
        id in selected -> List.delete(selected, id)
        id in order_ids() -> [id | selected]
        true -> selected
      end

    {:noreply, assign(socket, selected: selected)}
  end

  def handle_event("select-all", _params, socket) do
    all? = Enum.all?(order_ids(), &(&1 in socket.assigns.selected))
    {:noreply, assign(socket, selected: if(all?, do: [], else: order_ids()))}
  end

  def handle_event("clear-selection", _params, socket),
    do: {:noreply, assign(socket, selected: [])}

  # what was typed is kept in the forms whose screen changes: by the upload and by the rows
  def handle_event("validate", %{"expense" => expense}, socket),
    do: {:noreply, assign(socket, expense: expense)}

  def handle_event("validate", %{"account" => account}, socket),
    do: {:noreply, assign(socket, account: account)}

  def handle_event("validate", %{"order" => order}, socket) do
    rows =
      order
      |> Map.get("items", %{})
      |> Enum.sort_by(fn {index, _row} -> String.to_integer(index) end)
      |> Enum.map(fn {_index, row} -> sample_as_sent(row) end)

    {:noreply, assign(socket, order: Map.put(order, "items", rows))}
  end

  # the search and the choice of a customer
  def handle_event("search-customers", %{"q" => term}, socket),
    do: {:noreply, assign(socket, choice: Screens.search_customers(socket.assigns.choice, term))}

  def handle_event("validate", %{"purchase" => params}, socket),
    do: {:noreply, assign(socket, choice: %{socket.assigns.choice | params: params})}

  # a row without fields, so no error shows before it is used, and with an id of its own, so it
  # does not take the inputs of a removed one
  def handle_event("add-item", _params, socket) do
    row = %{"_persistent_id" => "new-#{System.unique_integer([:positive])}"}
    {:noreply, update_rows(socket, &(&1 ++ [row]))}
  end

  def handle_event("remove-item", %{"index" => index}, socket) do
    case Integer.parse(index) do
      {number, ""} when number >= 0 -> {:noreply, update_rows(socket, &List.delete_at(&1, number))}
      _ -> {:noreply, socket}
    end
  end

  # the file of the form with an upload: it is sent, and never read
  def handle_event("remove-upload", %{"ref" => ref}, socket),
    do: {:noreply, cancel_upload(socket, :receipt, ref)}

  # saving without a customer shows what is missing
  def handle_event("save", %{"purchase" => params}, socket) do
    Process.sleep(1_000)
    choice = %{socket.assigns.choice | params: params, submitted?: true}
    {:noreply, assign(socket, choice: choice)}
  end

  # long enough to see the button say "Salvando…"; the modal of an edit closes once it is saved
  def handle_event("save", _params, socket) do
    Process.sleep(1_000)
    {:noreply, push_hide_modal(socket, "edit-delivery")}
  end

  def handle_event(event, _params, socket) when event in ["save-profile", "save-password", "add-to-cart"] do
    Process.sleep(1_000)
    {:noreply, socket}
  end

  # a confirmation closes once it is done, and says so; the one of the list also empties it
  def handle_event("cancel-selected", _params, socket) do
    Process.sleep(1_000)

    message =
      case length(socket.assigns.selected) do
        1 -> "1 pedido cancelado."
        count -> "#{count} pedidos cancelados."
      end

    socket = assign(socket, selected: [])
    {:noreply, socket |> push_hide_modal("cancel-orders") |> put_flash(:info, message)}
  end

  def handle_event("cancel-order", _params, socket) do
    Process.sleep(1_000)
    socket = push_hide_modal(socket, "cancel-order")
    {:noreply, put_flash(socket, :info, "Pedido 1042 cancelado.")}
  end

  # the other forms and buttons of the examples do nothing
  def handle_event(_event, _params, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    ~H"""
    <div class="p-4 sm:p-6">
      <Screens.screen
        id={@screen}
        variant={@variant}
        page={@page}
        tab={@tab}
        selected={@selected}
        logo={@logo}
        expense={@expense}
        order={@order}
        choice={@choice}
        upload={@uploads.receipt}
        account={@account}
      />
    </div>
    <Layouts.flash_group flash={@flash} />
    """
  end

  # the two sample rows stand for a form already sent: their errors stay as other fields change
  defp sample_as_sent(%{"_persistent_id" => id} = row) when id in ["0", "1"],
    do: Map.reject(row, fn {key, _value} -> String.starts_with?(key, "_unused_") end)

  defp sample_as_sent(row), do: row

  defp sample_order("etapas"), do: Screens.new_step_order()
  defp sample_order(_screen), do: Screens.new_order()

  defp update_rows(socket, fun),
    do: assign(socket, order: Map.update!(socket.assigns.order, "items", fun))

  defp order_ids, do: Enum.map(Screens.orders(), & &1.id)

  defp screen(id), do: if(id in Patterns.ids(), do: id, else: "login")

  defp variant(screen, id), do: Enum.find_value(Patterns.get(screen).variants, &(&1.id == id && id))

  defp tab(screen, id) do
    tabs = Screens.screen_tabs(screen)
    if id in tabs, do: id, else: hd(tabs)
  end

  # the theme may not be saved yet (new, duplicated or renamed): the parent page sets its colors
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
