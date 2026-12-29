defmodule __APP_WEB_MODULE__.DesignSystem.Live do
  @moduledoc """
  The design system creator at `/design-system`, in dev only. The side menu shows one section
  at a time; colors, fonts, shape and logo are edited next to live examples, and "Salvar"
  writes them to the project. What changes the design system is in `DesignSystem.Editing`.
  """
  use __APP_WEB_MODULE__, :live_view

  alias __APP_WEB_MODULE__.DesignSystem.CSS
  alias __APP_WEB_MODULE__.DesignSystem.Dialogs
  alias __APP_WEB_MODULE__.DesignSystem.Editing
  alias __APP_WEB_MODULE__.DesignSystem.Editor
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Foundations
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.PreviewFrames
  alias __APP_WEB_MODULE__.DesignSystem.Reference
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.Toolbar
  alias __APP_WEB_MODULE__.DesignSystem.Typography

  # id, label and icon of each section, by group
  @navigation [
    {"Fundamentos",
     [
       {"colors", "Cores", "lucide-palette"},
       {"typography", "Tipografia", "lucide-type"},
       {"shape", "Forma e espaço", "lucide-square-round-corner"},
       {"logo", "Logo", "lucide-image"},
       {"icons", "Ícones", "lucide-shapes"}
     ]},
    {"Componentes",
     [
       {"actions", "Ações", "lucide-mouse-pointer-click"},
       {"inputs", "Entrada", "lucide-text-cursor-input"},
       {"data", "Exibição de dados", "lucide-table-2"},
       {"feedback", "Retorno", "lucide-bell"},
       {"navigation", "Navegação", "lucide-compass"},
       {"layout", "Layout", "lucide-layout-dashboard"},
       {"mockups", "Mockups", "lucide-app-window"}
     ]},
    {"Padrões", [{"screens", "Telas e estados", "lucide-panels-top-left"}]}
  ]

  @sections for {_, links} <- @navigation, {id, label, _} <- links, do: {id, label}

  @editing Editing.events()

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> Editing.mount()
     |> assign(shape_all: true, section: nil)
     # the Google font chosen for a use and not confirmed, and the one on its way
     |> assign(font_choice: nil, font_applying: nil)
     # the examples
     |> assign(month: brasilia_today(), selected_date: brasilia_today(), page: 2)
     |> allow_upload(:example,
       accept: ~w(.pdf .png .jpg),
       max_entries: 2,
       max_file_size: 2_000_000
     )}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    section = known(params["section"], Enum.map(@sections, &elem(&1, 0)), "colors")
    screen = known(params["screen"], Patterns.ids(), "login")
    {_, label} = List.keyfind(@sections, section, 0)
    variant = known(params["variant"], Enum.map(Patterns.get(screen).variants, & &1.id), nil)
    changed? = socket.assigns.section not in [nil, section]

    socket =
      socket
      |> assign(section: section, screen: screen, variant: variant)
      |> assign(page_title: "#{label} · Design system")
      |> assign(width: known(params["width"], PreviewFrames.widths(), "fit"))
      |> assign(compare: params["compare"] == "1")
      # the color picker and the font waiting for confirmation belong to their sections
      |> then(&if(changed?, do: assign(&1, dialog: nil, font_choice: nil), else: &1))
      |> then(&if(changed?, do: push_event(&1, "design-system:section", %{}), else: &1))

    {:noreply, socket}
  end

  @impl true
  def handle_event("toggle-shape-all", _params, socket),
    do: {:noreply, assign(socket, shape_all: not socket.assigns.shape_all)}

  # one radius, size or effect for every theme, as a single step of the history
  def handle_event(
        "shape",
        %{"name" => name, "option" => option},
        %{assigns: %{shape_all: true}} = socket
      ) do
    fun = fn model ->
      %{model | themes: Enum.map(model.themes, &Theme.put_shape(&1, name, option))}
    end

    {:noreply, Editing.change(socket, fun)}
  end

  # the width and the comparison of the example screens, kept in the address
  def handle_event("width", %{"width" => width}, socket) do
    if width in PreviewFrames.widths(),
      do: {:noreply, patch(socket, width: width)},
      else: {:noreply, socket}
  end

  def handle_event("compare", _params, socket),
    do: {:noreply, patch(socket, compare: not socket.assigns.compare)}

  # a list with no option selected sends no family: there is nothing to change
  def handle_event("role", params, socket) when not is_map_key(params, "family"),
    do: {:noreply, socket}

  # a Google font chosen for a use is downloaded only when confirmed: arrowing through the
  # list changes its value at every key
  def handle_event("role", %{"token" => token, "family" => "google:" <> family} = params, socket) do
    case role(socket, token) do
      nil ->
        {:noreply, socket}

      role ->
        {:noreply, socket} =
          Editing.handle_event("role", %{params | "family" => role.family}, socket)

        {:noreply, assign(socket, font_choice: {token, family})}
    end
  end

  def handle_event("role", %{"token" => token} = params, socket) do
    socket =
      if match?({^token, _}, socket.assigns.font_choice),
        do: assign(socket, font_choice: nil),
        else: socket

    Editing.handle_event("role", params, socket)
  end

  def handle_event(
        "use-google-font",
        _params,
        %{assigns: %{font_choice: {_, family} = choice, downloading: false}} = socket
      ) do
    params = %{"family" => family, "weights" => Typography.weights()}
    {:noreply, socket} = Editing.handle_event("google", params, socket)

    {:noreply, assign(socket, font_choice: nil, font_applying: choice)}
  end

  def handle_event("cancel-google-font", _params, socket),
    do: {:noreply, assign(socket, font_choice: nil)}

  def handle_event(event, params, socket) when event in @editing,
    do: Editing.handle_event(event, params, socket)

  # the examples
  def handle_event("page", %{"page" => page}, socket) do
    case Integer.parse(page) do
      {number, ""} when number > 0 -> {:noreply, assign(socket, page: number)}
      _ -> {:noreply, socket}
    end
  end

  def handle_event("select-date", %{"date" => date}, socket),
    do: {:noreply, assign(socket, selected_date: date(date, socket.assigns.selected_date))}

  def handle_event("show-month", %{"date" => date}, socket),
    do: {:noreply, assign(socket, month: date(date, socket.assigns.month))}

  def handle_event("remove-upload", %{"ref" => ref}, socket),
    do: {:noreply, cancel_upload(socket, :example, ref)}

  def handle_event("save-demo-modal", _params, socket),
    do: {:noreply, push_hide_modal(socket, "demo-modal-form")}

  # the other forms and buttons of the examples do nothing
  def handle_event(_event, _params, socket), do: {:noreply, socket}

  @impl true
  def handle_async(:google, result, socket) do
    applying = socket.assigns.font_applying
    {:noreply, socket} = Editing.handle_async(:google, result, socket)
    socket = assign(socket, font_applying: nil)

    case {applying, result} do
      {{token, family}, {:ok, {:ok, _, _}}} -> {:noreply, apply_font(socket, token, family)}
      _ -> {:noreply, socket}
    end
  end

  # part of the step of the history that added the files: one undo takes both back
  defp apply_font(socket, token, family) do
    case role(socket, token) do
      nil ->
        socket

      role ->
        model = socket.assigns.model
        fonts = Fonts.put_role(model.fonts, token, family, role.usage)

        socket
        |> assign(model: %{model | fonts: fonts})
        |> put_flash(:info, "#{family} aplicada em #{Fonts.label(token)}.")
    end
  end

  defp role(socket, token),
    do: Enum.find(socket.assigns.model.fonts.roles, &(&1.token == token))

  defp known(value, values, default), do: if(value in values, do: value, else: default)

  defp date(value, fallback) do
    case Date.from_iso8601(value) do
      {:ok, date} -> date
      {:error, _} -> fallback
    end
  end

  # the fonts that are not saved yet, for the examples; no family name can close the element
  defp font_faces(model) do
    model.fonts.families
    |> Fonts.face_css(&"/design-system/files/fonts/#{&1}")
    |> String.replace("<", "")
    |> Phoenix.HTML.raw()
  end

  # the variables of the theme under edit, on the root of the page. The selector weighs more
  # than the ones of the saved themes
  defp page_style(model, theme) do
    declarations =
      for {name, value} <- CSS.variables(model, theme), do: "#{name}: #{value};"

    "html:has(#design-system) { #{Enum.join(declarations, " ")} }"
    |> String.replace("<", "")
    |> Phoenix.HTML.raw()
  end

  defp patch(socket, changes),
    do: push_patch(socket, to: address(socket.assigns, changes), replace: true)

  # the address of the example screens as they are shown, without the defaults
  defp address(view, changes) do
    view = Map.merge(Map.take(view, [:screen, :variant, :width, :compare]), Map.new(changes))

    params =
      Enum.filter(
        [
          section: "screens",
          screen: view.screen != "login" && view.screen,
          variant: view.variant,
          width: view.width != "fit" && view.width,
          compare: view.compare && "1"
        ],
        fn {_, value} -> value end
      )

    ~p"/design-system?#{params}"
  end

  @impl true
  def render(assigns) do
    theme = Model.theme(assigns.model, assigns.selected) || hd(assigns.model.themes)

    assigns =
      assign(assigns,
        theme: theme,
        navigation: @navigation,
        status: Editing.save_status(assigns),
        unsaved: assigns.model != assigns.baseline,
        modal: assigns.dialog != nil and not match?({:color, _}, assigns.dialog),
        logo: Editing.logo_url(assigns.model.logo),
        palette: Editing.colors_of_logo(assigns),
        screen_links: Map.new(Patterns.ids(), &{&1, address(assigns, screen: &1, variant: nil)}),
        variant_links:
          Map.new(
            [nil | Enum.map(Patterns.get(assigns.screen).variants, & &1.id)],
            &{&1, address(assigns, variant: &1)}
          )
      )

    ~H"""
    <div
      id="design-system"
      phx-hook=".Page"
      data-unsaved={@unsaved}
      data-theme-name={@theme.name}
      class="flex min-h-screen flex-col bg-base-100 text-base-content lg:h-screen lg:overflow-hidden"
    >
      <style id="design-system-fonts">
        <%= font_faces(@model) %>
      </style>
      <%!-- the whole page is shown in the design system being edited, not only the examples --%>
      <style id="design-system-theme">
        <%= page_style(@model, @theme) %>
      </style>

      <%!-- at lg the page is the height of the screen and only <main> scrolls: it gets the room that an
      open flash asks for (app.css). The body gives its own up, as there it only added a second scroll
      bar, except on a short screen: only the page scroll lifts what is in a sticky preview. Below lg
      the page scrolls, and the end of <main> tops up the 6.5rem of the body to those 11.5rem --%>
      <style>
        @media (min-width: 64rem) {
          html:has(#flash-group .toast:not([hidden], [style*="display: none"])) {
            #main-content { scroll-padding-bottom: 11.5rem; }
            /* on a short screen the body keeps its 6.5rem: this tops it up to 11.5rem */
            #main-content > div { padding-bottom: 5rem; }
          }
        }
        @media (min-width: 64rem) and (min-height: 40rem) {
          html:has(#flash-group .toast:not([hidden], [style*="display: none"])) {
            body { padding-bottom: 0; }
            #main-content > div { padding-bottom: 11.5rem; }
          }
        }
        @media (width < 64rem) {
          html:has(#flash-group .toast:not([hidden], [style*="display: none"])) {
            #main-content > div { padding-bottom: 5rem; }
          }
        }
      </style>

      <header class="flex flex-wrap items-center gap-x-4 gap-y-2 border-b border-base-300 px-4 py-2">
        <a href={~p"/"} class="min-w-0 truncate" aria-label="Página inicial"><.logo /></a>
        <span class="hidden border-l border-base-300 pl-4 text-sm font-semibold md:block">
          Design system
        </span>
        <div class="flex flex-wrap items-center gap-2">
          <Editor.theme_menu
            themes={@model.themes}
            selected={@theme.name}
            theme={@theme}
            presets={@presets}
            name_error={@name_error}
          />
          <Toolbar.history history={@history} />
        </div>
        <div class="ml-auto flex items-center gap-3">
          <Toolbar.status status={@status} />
          <Toolbar.save_button />
        </div>
      </header>

      <div class="flex min-h-0 flex-1 flex-col lg:flex-row">
        <nav
          id="sidenav"
          aria-label="Seções"
          class="relative flex shrink-0 gap-1 overflow-x-auto border-b border-base-300 p-2 lg:w-60 lg:flex-col lg:gap-5 lg:overflow-x-hidden lg:overflow-y-auto lg:border-b-0 lg:border-r lg:p-3"
        >
          <div :for={{group, links} <- @navigation} class="shrink-0">
            <p class="hidden px-3 pb-1 text-xs font-semibold text-base-content/70 lg:block">
              {group}
            </p>
            <ul class="flex gap-1 lg:flex-col lg:gap-0.5">
              <li :for={{id, label, icon} <- links}>
                <.link
                  id={"nav-#{id}"}
                  patch={~p"/design-system?section=#{id}"}
                  aria-current={id == @section && "page"}
                  class={[
                    "flex min-h-9 items-center gap-2.5 whitespace-nowrap rounded-field px-3 text-sm",
                    (id == @section && "bg-neutral font-semibold text-neutral-content") ||
                      "hover:bg-base-200"
                  ]}
                >
                  <.icon name={icon} class="size-4" /> {label}
                </.link>
              </li>
            </ul>
          </div>
          <button
            type="button"
            id="show-css"
            phx-click={JS.push_focus() |> JS.push("dialog", value: %{name: "css"})}
            class="flex min-h-9 shrink-0 cursor-pointer items-center gap-2.5 whitespace-nowrap rounded-field px-3 text-sm hover:bg-base-200 lg:mt-auto"
          >
            <.icon name="lucide-braces" class="size-4" /> Ver CSS
          </button>
        </nav>

        <main
          id="main-content"
          data-no-header
          tabindex="-1"
          class="relative min-w-0 flex-1 lg:overflow-y-auto lg:overscroll-contain"
        >
          <div class="mx-auto max-w-7xl p-4 sm:p-6 lg:p-8">
            <div :if={@load_error} role="alert" class="alert alert-error mb-4 text-sm">
              {@load_error}. A página abriu com o CSS atual.
            </div>

            <%= case @section do %>
              <% "colors" -> %>
                <Foundations.colors
                  model={@model}
                  theme={@theme}
                  dialog={@dialog}
                  typed={@typed_color}
                  logo={@logo}
                  logo_colors={@palette}
                  logo_text={@logo_text}
                  logo_all_themes={@logo_all_themes}
                />
              <% "typography" -> %>
                <Typography.typography
                  model={@model}
                  theme={@theme}
                  upload={@uploads.font}
                  error={@role_error}
                  downloading={@downloading}
                  choice={@font_choice}
                  applying={@font_applying}
                />
              <% "shape" -> %>
                <Foundations.shape model={@model} theme={@theme} all_themes={@shape_all} />
              <% "logo" -> %>
                <Foundations.logo model={@model} logo={@logo} upload={@uploads.logo} />
              <% "icons" -> %>
                <Foundations.icons model={@model} theme={@theme} />
              <% "screens" -> %>
                <Reference.screens
                  screen={@screen}
                  variant={@variant}
                  model={@model}
                  theme={@theme}
                  links={@screen_links}
                  variant_links={@variant_links}
                  width={@width}
                  compare={@compare}
                  connected={connected?(@socket)}
                />
              <% section -> %>
                <Reference.components
                  section={section}
                  model={@model}
                  theme={@theme}
                  month={@month}
                  selected_date={@selected_date}
                  page={@page}
                  upload={@uploads.example}
                />
            <% end %>
          </div>
        </main>
      </div>

      <%!-- at the top: the flash sits at the bottom and would cover it --%>
      <div
        id="copy-status"
        class="toast toast-top toast-center z-50"
        aria-live="polite"
        phx-update="ignore"
      >
        <span data-copy-message class="alert hidden shadow-md"></span>
      </div>

      <%!-- what a reconnection gets back --%>
      <form id="state" class="hidden" phx-change="noop" phx-auto-recover="recover">
        <input type="hidden" name="state" value={Editing.recovery(assigns)} />
      </form>

      <Dialogs.help :if={@dialog == "help"} flash={@flash} />
      <Dialogs.remove_theme :if={@dialog == "remove"} theme={@theme} flash={@flash} />
      <Dialogs.css :if={@dialog == "css"} css={CSS.theme_css(@model)} flash={@flash} />
      <Dialogs.import_theme
        :if={@dialog == "import"}
        css={@import_css}
        error={@import_error}
        flash={@flash}
      />
      <Dialogs.files
        :if={@dialog == "files"}
        families={@model.fonts.families}
        applied={Editing.applied_files(@root)}
        flash={@flash}
      />
      <Dialogs.save
        :if={match?({:save, _, _, _}, @dialog)}
        changes={elem(@dialog, 1)}
        failures={elem(@dialog, 2)}
        not_text={elem(@dialog, 3)}
        flash={@flash}
      />
      <Dialogs.compile_error
        :if={match?({:compile_error, _}, @dialog)}
        output={elem(@dialog, 1)}
        flash={@flash}
      />

      <Layouts.flash_group flash={if @modal, do: %{}, else: @flash} />
    </div>

    <script :type={Phoenix.LiveView.ColocatedHook} name=".Page">
      // copies values, keeps the examples from leaving the page, warns before losing changes,
      // saves, undoes and redoes from the keyboard as /design-system does, and names the theme
      // being edited on the root of the page
      export default {
        mounted() {
          this.onClick = event => {
            const button = event.target.closest("[data-copy]")
            if (button) return this.copy(button.dataset.copy, button.dataset.copyWhat)
            const link = event.target.closest("[data-canvas] a[href]")
            if (link && !link.getAttribute("href").startsWith("#")) {
              event.preventDefault()
              event.stopPropagation()
            }
          }
          this.el.addEventListener("click", this.onClick, true)
          this.onSubmit = event => {
            const form = event.target
            if (form.closest("[data-canvas]") && !form.hasAttribute("phx-submit")) {
              event.preventDefault()
            }
          }
          this.el.addEventListener("submit", this.onSubmit)

          this.warn = event => {
            if (!this.el.hasAttribute("data-unsaved")) return
            if (this.el.querySelector("#save-form.phx-submit-loading")) return
            event.preventDefault()
            event.returnValue = ""
          }
          window.addEventListener("beforeunload", this.warn)
          this.shortcuts = event => {
            if (!(event.ctrlKey || event.metaKey) || event.altKey) return
            const key = event.key.toLowerCase()
            if (key === "s" && !event.shiftKey) {
              event.preventDefault()
              if (this.el.querySelector("dialog:modal")) return
              // the focus leaves the field being typed in, which applies what it holds
              const save = this.el.querySelector("#save")
              save.focus()
              save.click()
              return
            }
            const redo = event.shiftKey ? key === "z" : key === "y"
            if (!redo && !(key === "z" && !event.shiftKey)) return
            const typing = event.composedPath()[0].matches?.(
              "textarea, [contenteditable], input:not([type=checkbox], [type=range], [type=color])"
            )
            if (typing || this.el.querySelector("dialog:modal")) return
            event.preventDefault()
            this.pushEvent(redo ? "redo" : "undo", {})
          }
          window.addEventListener("keydown", this.shortcuts)

          // a new section starts at its top, or at the component the link asked for
          this.handleEvent("design-system:section", () => requestAnimationFrame(() => {
            const target = location.hash && document.getElementById(location.hash.slice(1))
            if (target) return target.scrollIntoView()
            this.el.querySelector("#main-content").scrollTo(0, 0)
            window.scrollTo(0, 0)
            this.el.querySelector("#section-title")?.focus({preventScroll: true})
          }))
          this.showCurrent()

          // the theme switcher script of the root layout follows the system: paint over it
          this.observer = new MutationObserver(() => this.paint())
          this.observer.observe(document.documentElement, {attributeFilter: ["data-theme"]})
          this.paint()
        },

        beforeUpdate() {
          this.focused = document.activeElement
          this.next = this.focused?.dataset.next
          this.section = this.current()?.id
        },

        updated() {
          // a list or slider with the focus keeps its own value: show what the page says
          for (const field of this.el.querySelectorAll("[data-sync]")) {
            if (!field.matches(":active")) field.value = field.dataset.sync
          }
          // a control that is removed or disabled hands the focus to the one in its data-next
          const control = this.focused
          const usable = control?.isConnected && !control.disabled && control.checkVisibility()
          if (control && !usable) document.getElementById(this.next)?.focus()
          if (this.current()?.id !== this.section) this.showCurrent()
          this.paint()
        },

        destroyed() {
          window.removeEventListener("beforeunload", this.warn)
          window.removeEventListener("keydown", this.shortcuts)
          clearTimeout(this.timer)
          this.observer.disconnect()
        },

        // the variables come from the style of the page; the name is for what selects by it
        paint() {
          const root = document.documentElement
          const name = this.el.dataset.themeName
          if (root.getAttribute("data-theme") !== name) root.setAttribute("data-theme", name)
        },

        current() {
          return this.el.querySelector("#sidenav [aria-current=page]")
        },

        // on narrow screens the menu is a row: keeps the current section in sight
        showCurrent() {
          const row = this.el.querySelector("#sidenav")
          const link = this.current()
          if (!link || row.scrollWidth <= row.clientWidth) return
          const offset = link.getBoundingClientRect().left - row.getBoundingClientRect().left
          row.scrollLeft += offset - (row.clientWidth - link.clientWidth) / 2
        },

        async copy(text, what) {
          let message
          try {
            await navigator.clipboard.writeText(text)
            message = `Copiado: ${what || text}`
          } catch {
            message = "Não foi possível copiar. Selecione o texto e copie manualmente."
          }
          const output = this.el.querySelector("[data-copy-message]")
          output.textContent = message
          output.classList.remove("hidden")
          clearTimeout(this.timer)
          this.timer = setTimeout(() => {
            output.classList.add("hidden")
            output.textContent = ""
          }, 2500)
        },
      }
    </script>
    """
  end
end
