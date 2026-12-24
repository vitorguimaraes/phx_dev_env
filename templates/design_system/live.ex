defmodule __APP_WEB_MODULE__.DesignSystem.Live do
  @moduledoc """
  The design system generator at `/design-system`, in dev only: the controls on one side and,
  in an iframe of the same origin, the preview that a hook restyles on every change.
  """
  use __APP_WEB_MODULE__, :live_view

  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.CSS
  alias __APP_WEB_MODULE__.DesignSystem.Dialogs
  alias __APP_WEB_MODULE__.DesignSystem.Documents
  alias __APP_WEB_MODULE__.DesignSystem.Editor
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.History
  alias __APP_WEB_MODULE__.DesignSystem.Logo
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.Save
  alias __APP_WEB_MODULE__.DesignSystem.Tokens
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale
  alias __APP_WEB_MODULE__.Endpoint

  @boards [
    {"visao-geral", "Visão geral"},
    {"cores", "Cores"},
    {"tipografia", "Tipografia"},
    {"forma", "Forma e espaço"},
    {"componentes", "Componentes"},
    {"telas", "Telas"}
  ]

  @widths [{"fit", "Ajustar"}, {"320", "320"}, {"768", "768"}, {"1280", "1280"}]

  @colors Theme.colors()

  # the panel keeps its own look, whatever theme is being edited or is saved
  @panel "color-scheme: light; --color-base-100: oklch(100% 0 0); --color-base-200: oklch(97% 0.002 265); --color-base-300: oklch(91% 0.004 265); --color-base-content: oklch(24% 0.01 265); --color-primary: oklch(48% 0.2 265); --color-primary-content: oklch(98% 0.01 265); --color-secondary: oklch(50% 0.03 265); --color-secondary-content: oklch(98% 0 0); --color-accent: oklch(50% 0.2 320); --color-accent-content: oklch(98% 0 0); --color-neutral: oklch(27% 0.02 265); --color-neutral-content: oklch(98% 0 0); --color-info: oklch(48% 0.14 245); --color-info-content: oklch(98% 0 0); --color-success: oklch(48% 0.12 150); --color-success-content: oklch(98% 0 0); --color-warning: oklch(80% 0.15 80); --color-warning-content: oklch(22% 0.04 80); --color-error: oklch(50% 0.2 25); --color-error-content: oklch(98% 0 0); --radius-box: 0.5rem; --radius-field: 0.25rem; --radius-selector: 0.25rem; --size-field: 0.25rem; --size-selector: 0.25rem; --border: 1px; --depth: 0; --noise: 0; --font-sans: ui-sans-serif, system-ui, sans-serif; --font-display: ui-sans-serif, system-ui, sans-serif; --font-mono: ui-monospace, SFMono-Regular, Menlo, monospace; --default-mono-font-family: ui-monospace, SFMono-Regular, Menlo, monospace; --heading-tracking: 0em; --text-xs: 0.75rem; --text-xs--line-height: 1.34; --text-sm: 0.875rem; --text-sm--line-height: 1.43; --text-base: 1rem; --text-base--line-height: 1.5; --text-lg: 1.125rem; --text-lg--line-height: 1.55; --text-xl: 1.25rem; --text-xl--line-height: 1.4; font-family: var(--font-sans); font-size: 1rem; line-height: 1.5"

  # daisyUI draws fields at 1.5:1; here their borders reach 3:1 and the placeholders 4.5:1
  @fields [
    "[&_:is(.input,.select,.textarea):not(:focus,:focus-within,:user-invalid,.input-error)]:[--input-color:color-mix(in_oklab,var(--color-base-content)_50%,transparent)]",
    "[&_.checkbox:not(:checked)]:[--input-color:color-mix(in_oklab,var(--color-base-content)_50%,transparent)]",
    "[&_::placeholder]:text-base-content/70"
  ]

  def boards, do: @boards

  @impl true
  def mount(_params, _session, socket) do
    root = Model.root()

    {model, load_error} =
      case Model.load(root) do
        {:ok, model} -> {model, nil}
        {:error, message, model} -> {model, message}
      end

    session = 9 |> :crypto.strong_rand_bytes() |> Base.url_encode64(padding: false)
    if connected?(socket), do: Endpoint.subscribe("design_system_parent:" <> session)

    {:ok,
     socket
     |> assign(page_title: "Design system", session: session, root: root, model: model)
     |> assign(history: %History{}, selected: hd(model.themes).name, saved: saved(root))
     # what a reload of the page would bring back
     |> assign(baseline: model)
     |> assign(board: "visao-geral", screen: "login", width: "fit", compare: false)
     |> assign(dialog: nil, load_error: load_error, role_error: nil)
     # what was typed and not accepted stays in its field, to be corrected
     |> assign(typed_color: nil, name_error: nil, import_css: "", import_error: nil)
     |> assign(downloading: false, presets: Theme.presets(root))
     |> attach_hook(:clear_flash, :handle_event, &clear_old_flash/3)
     |> allow_upload(:font,
       accept: ~w(.woff2),
       max_entries: 12,
       max_file_size: Fonts.max_bytes(),
       auto_upload: true,
       progress: &handle_progress/3
     )
     |> allow_upload(:logo,
       accept: ~w(.svg .png .jpg .jpeg .webp),
       max_entries: 1,
       max_file_size: Logo.max_bytes(),
       auto_upload: true,
       progress: &handle_progress/3
     )}
  end

  # themes

  @impl true
  def handle_event("select", %{"name" => name}, socket) do
    if Model.theme(socket.assigns.model, name),
      do: {:noreply, socket |> assign(selected: name, name_error: nil) |> publish()},
      else: {:noreply, socket}
  end

  def handle_event("new-theme", _params, socket),
    do: {:noreply, copy_theme(socket, "tema")}

  def handle_event("duplicate", _params, socket),
    do: {:noreply, copy_theme(socket, String.slice(socket.assigns.selected, 0, 20) <> "-copia")}

  # a name typed and left without Enter is applied, not dropped
  def handle_event("rename", %{"value" => name}, socket),
    do: handle_event("rename", %{"name" => name}, socket)

  def handle_event("rename", %{"name" => name}, socket) do
    case Model.rename_theme(socket.assigns.model, socket.assigns.selected, String.trim(name)) do
      {:ok, model} ->
        {:noreply,
         socket
         |> change(fn _ -> model end)
         |> assign(selected: String.trim(name), name_error: nil)
         |> publish()}

      {:error, message} ->
        {:noreply, assign(socket, name_error: {name, message})}
    end
  end

  def handle_event("remove-theme", _params, socket) do
    case Model.remove_theme(socket.assigns.model, socket.assigns.selected) do
      {:ok, model} -> {:noreply, socket |> assign(name_error: nil) |> change(fn _ -> model end)}
      {:error, message} -> {:noreply, put_flash(socket, :error, message)}
    end
  end

  def handle_event("preset", %{"name" => name}, socket) do
    case Enum.find(socket.assigns.presets, &(&1.name == name)) do
      nil ->
        {:noreply, socket}

      preset ->
        {:noreply,
         change_theme(socket, &Theme.put_variables(&1, preset.variables, preset.scheme))}
    end
  end

  def handle_event("flag", %{"name" => flag}, socket) do
    name = socket.assigns.selected
    theme = Model.theme(socket.assigns.model, name)

    fun =
      case flag do
        "default" -> &Model.set_default(&1, name)
        "prefersdark" -> &Model.set_prefersdark(&1, name, not theme.prefersdark)
        "scheme" -> &Model.set_scheme(&1, name, other_scheme(theme.scheme))
        _ -> & &1
      end

    {:noreply, change(socket, fun)}
  end

  def handle_event("random", _params, socket),
    do: {:noreply, change_theme(socket, &Theme.randomize/1)}

  # colors and shape

  def handle_event("pick", %{"color" => color}, socket) when color in @colors,
    do: {:noreply, assign(socket, dialog: {:color, color}, typed_color: nil)}

  def handle_event("swatch", %{"option" => value}, socket),
    do: {:noreply, set_color(socket, value)}

  def handle_event("color", %{"_target" => ["picker"], "picker" => value}, socket),
    do: {:noreply, set_color(socket, value)}

  def handle_event("color", %{"value" => value}, socket) do
    typed = if Color.normalize(value) == :error, do: value
    {:noreply, socket |> set_color(value) |> assign(typed_color: typed)}
  end

  def handle_event("suggest", %{"pair" => id}, socket) do
    theme = Model.theme(socket.assigns.model, socket.assigns.selected)

    with %{pass: false} = pair <- Enum.find(Theme.contrasts(theme), &(&1.id == id)),
         %{} = changes <- Theme.suggestion(theme, pair) do
      {:noreply,
       change_theme(socket, fn theme ->
         Enum.reduce(changes, theme, fn {color, value}, theme ->
           Theme.put_color(theme, color, value)
         end)
       end)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("shape", %{"name" => name, "option" => option}, socket),
    do: {:noreply, change_theme(socket, &Theme.put_shape(&1, name, option))}

  # a slider sends the position of the option
  def handle_event("size", %{"name" => name, "step" => step}, socket)
      when name in ~w(size-field size-selector border) do
    with {index, ""} when index >= 0 <- Integer.parse(step),
         option when is_binary(option) <- Enum.at(Theme.options(name), index) do
      {:noreply, change_theme(socket, &Theme.put_shape(&1, name, option), name)}
    else
      _ -> {:noreply, socket}
    end
  end

  # typography and fonts

  def handle_event("typography", params, socket) do
    fun = fn model ->
      typography =
        Enum.reduce(~w(base scale line_height tracking)a, model.typography, fn key, typography ->
          TypeScale.put(typography, key, params[Atom.to_string(key)])
        end)

      %{model | typography: typography}
    end

    {:noreply, change(socket, fun)}
  end

  def handle_event("role", %{"token" => token, "family" => family, "usage" => usage}, socket) do
    fun = &%{&1 | fonts: Fonts.put_role(&1.fonts, token, family, usage)}
    {:noreply, change(socket, fun, "role-" <> token)}
  end

  def handle_event("add-role", %{"name" => name}, socket) do
    case Fonts.add_role(socket.assigns.model.fonts, name) do
      {:ok, fonts} ->
        {:noreply, socket |> assign(role_error: nil) |> change(&%{&1 | fonts: fonts})}

      {:error, message} ->
        {:noreply, assign(socket, role_error: message)}
    end
  end

  def handle_event("remove-role", %{"token" => token}, socket),
    do: {:noreply, change(socket, &%{&1 | fonts: Fonts.remove_role(&1.fonts, token)})}

  def handle_event("google", %{"family" => family} = params, socket) do
    %{root: root, downloading: downloading} = socket.assigns

    if downloading do
      {:noreply, socket}
    else
      weights =
        for weight <- List.wrap(params["weights"]), {n, ""} <- [Integer.parse(weight)], do: n

      italic? = params["italic"] == "true"
      request = Application.get_env(:__APP__, :design_system_req_options, [])

      {:noreply,
       socket
       |> assign(downloading: true)
       |> start_async(:google, fn -> Fonts.google(root, family, weights, italic?, request) end)}
    end
  end

  def handle_event("face", %{"file" => file} = params, socket),
    do: {:noreply, change(socket, &%{&1 | fonts: Fonts.put_face(&1.fonts, file, params)})}

  def handle_event("delete-face", %{"file" => file}, socket) do
    if file in applied_files(socket.assigns.root),
      do: {:noreply, put_flash(socket, :error, "#{file} está em uso no app.")},
      else: {:noreply, change(socket, &%{&1 | fonts: Fonts.delete_face(&1.fonts, file)})}
  end

  # logo

  def handle_event("remove-logo", _params, socket),
    do: {:noreply, change(socket, &%{&1 | logo: nil})}

  def handle_event("validate-upload", _params, socket), do: {:noreply, socket}

  def handle_event("cancel-upload", %{"ref" => ref, "upload" => upload}, socket)
      when upload in ~w(font logo),
      do: {:noreply, cancel_upload(socket, String.to_existing_atom(upload), ref)}

  # import and dialogs

  def handle_event("import-draft", %{"css" => css}, socket),
    do: {:noreply, assign(socket, import_css: css, import_error: nil)}

  def handle_event("import", %{"css" => css}, socket) do
    case Model.import_css(socket.assigns.model, css) do
      {:ok, model, [name | _] = names} ->
        {:noreply,
         socket
         |> change(fn _ -> model end)
         |> assign(selected: name, name_error: nil, dialog: nil)
         |> assign(import_css: "", import_error: nil)
         |> publish()
         |> put_flash(:info, imported_message(names, css))}

      {:error, message} ->
        {:noreply, assign(socket, import_css: css, import_error: message)}
    end
  end

  def handle_event("dialog", %{"name" => name}, socket) when name in ~w(help css files import),
    do: {:noreply, assign(socket, dialog: name, import_error: nil)}

  def handle_event("close", _params, socket), do: {:noreply, assign(socket, dialog: nil)}

  def handle_event("copied", %{"ok" => true}, socket),
    do: {:noreply, put_flash(socket, :info, "CSS copiado.")}

  def handle_event("copied", _params, socket),
    do: {:noreply, put_flash(socket, :error, "O navegador não deixou copiar: selecione o texto.")}

  # history

  def handle_event("undo", _params, socket) do
    {model, history} = History.undo(socket.assigns.history, socket.assigns.model)
    {:noreply, socket |> assign(model: model, history: history) |> publish()}
  end

  def handle_event("redo", _params, socket) do
    {model, history} = History.redo(socket.assigns.history, socket.assigns.model)
    {:noreply, socket |> assign(model: model, history: history) |> publish()}
  end

  # back to what is saved (or, before the first save, to what the app uses)
  def handle_event("revert", _params, socket) do
    case Model.load(socket.assigns.root) do
      {:ok, model} ->
        {:noreply, socket |> assign(baseline: model) |> change(fn _ -> model end)}

      {:error, message, _} ->
        {:noreply, put_flash(socket, :error, message)}
    end
  end

  # save

  def handle_event("save", _params, socket) do
    case Save.plan(socket.assigns.model, socket.assigns.root) do
      {:ok, []} ->
        {:noreply,
         socket
         |> assign(saved: saved(socket.assigns.root), baseline: socket.assigns.model)
         |> put_flash(:info, "Nada a salvar: o app já usa este design system.")}

      {:ok, changes} ->
        %{model: model} = socket.assigns
        dialog = {:save, changes, Model.failures(model), Documents.not_text_colors(model)}
        {:noreply, assign(socket, dialog: dialog)}

      {:error, message} ->
        {:noreply, put_flash(socket, :error, message)}
    end
  end

  def handle_event("confirm-save", params, socket) do
    %{model: model, root: root} = socket.assigns
    compiler = Application.get_env(:__APP__, :design_system_compiler, &Save.compile/1)
    accepted? = params["accept"] == "true" or Model.failures(model) == []

    with true <- accepted? || :not_accepted,
         {:ok, changes} <- Save.plan(model, root),
         :ok <- Save.apply_changes(changes, root, compiler) do
      {:noreply,
       socket
       |> assign(dialog: nil, saved: saved(root), baseline: model, load_error: nil)
       |> put_flash(:info, "Salvo. Confira com git status e git diff e faça o commit.")}
    else
      :not_accepted ->
        {:noreply, put_flash(socket, :error, "Confirme que aceita o contraste abaixo de 4.5:1.")}

      {:error, output} ->
        {:noreply, assign(socket, dialog: {:compile_error, output})}
    end
  end

  # preview

  def handle_event("board", %{"board" => board}, socket) do
    if List.keymember?(@boards, board, 0),
      do: {:noreply, assign(socket, board: board)},
      else: {:noreply, socket}
  end

  def handle_event("screen", %{"screen" => screen}, socket) do
    if screen in Patterns.ids(),
      do: {:noreply, assign(socket, screen: screen)},
      else: {:noreply, socket}
  end

  def handle_event("width", %{"width" => width}, socket) do
    if List.keymember?(@widths, width, 0),
      do: {:noreply, assign(socket, width: width)},
      else: {:noreply, socket}
  end

  def handle_event("compare", _params, socket),
    do: {:noreply, update(socket, :compare, &(not &1))}

  # the page state that the browser kept while the connection was lost
  def handle_event("recover", %{"state" => state}, socket) do
    with {:ok, %{"tokens" => tokens} = sent} <- Jason.decode(state),
         {:ok, model} <- Tokens.decode(tokens) do
      model = Model.complete(model, socket.assigns.root)

      socket =
        socket
        |> change(fn _ -> model end)
        |> assign(selected: (Model.theme(model, sent["selected"]) || hd(model.themes)).name)

      {:noreply,
       Enum.reduce(~w(board screen width), socket, fn key, socket ->
         {:noreply, socket} = handle_event(key, %{key => sent[key]}, socket)
         socket
       end)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("noop", _params, socket), do: {:noreply, socket}

  @impl true
  def handle_async(:google, {:ok, {:ok, family, faces}}, socket) do
    fun = fn model ->
      fonts = Enum.reduce(faces, model.fonts, &Fonts.add_face(&2, family, "google", &1))
      %{model | fonts: fonts}
    end

    {:noreply,
     socket
     |> assign(downloading: false)
     |> change(fun)
     |> put_flash(:info, "#{family} baixada. Escolha a família em um dos papéis.")}
  end

  def handle_async(:google, {:ok, {:error, message}}, socket),
    do: {:noreply, socket |> assign(downloading: false) |> put_flash(:error, message)}

  def handle_async(:google, {:exit, _reason}, socket) do
    {:noreply,
     socket |> assign(downloading: false) |> put_flash(:error, "Falha ao baixar a fonte.")}
  end

  # a preview that just loaded asks for the design system being edited
  @impl true
  def handle_info(%{event: "ready"}, socket), do: {:noreply, publish(socket)}

  defp handle_progress(name, %{done?: true} = entry, socket) do
    root = socket.assigns.root

    result =
      consume_uploaded_entry(socket, entry, fn %{path: path} ->
        case name do
          :font -> {:ok, Fonts.store(root, entry.client_name, path)}
          :logo -> {:ok, Logo.store(root, path)}
        end
      end)

    case result do
      {:ok, family, face} ->
        fun = &%{&1 | fonts: Fonts.add_face(&1.fonts, family, "upload", face)}

        {:noreply,
         socket |> change(fun) |> put_flash(:info, "#{family} enviada. Escolha-a em um papel.")}

      {:ok, logo} ->
        {:noreply, change(socket, &%{&1 | logo: logo})}

      {:error, message} ->
        {:noreply, put_flash(socket, :error, message)}
    end
  end

  defp handle_progress(_name, _entry, socket), do: {:noreply, socket}

  # a message is about the action before it: the next one takes it away
  defp clear_old_flash(event, _params, socket) when event in ~w(noop validate-upload recover),
    do: {:cont, socket}

  defp clear_old_flash(_event, _params, socket), do: {:cont, clear_flash(socket)}

  defp imported_message(names, css) do
    ignored = css |> Theme.blocks() |> Enum.flat_map(&Theme.ignored(&1.variables)) |> Enum.uniq()
    message = "Importado: #{Enum.join(names, ", ")}."

    if ignored == [],
      do: message,
      else: message <> " Ignorados, por terem valor não aceito: #{Enum.join(ignored, ", ")}."
  end

  defp change(socket, fun, key \\ nil) do
    %{model: model, history: history} = socket.assigns

    case fun.(model) do
      ^model ->
        socket

      new ->
        socket
        |> assign(model: new, history: History.push(history, model, key))
        |> publish()
    end
  end

  defp change_theme(socket, fun, key \\ nil) do
    name = socket.assigns.selected
    change(socket, &Model.update_theme(&1, name, fun), key && "#{name}-#{key}")
  end

  # keeps the selection valid and sends the design system to the preview
  defp publish(socket) do
    %{model: model, selected: selected, session: session} = socket.assigns
    selected = (Model.theme(model, selected) || hd(model.themes)).name

    if connected?(socket),
      do: Endpoint.broadcast("design_system:" <> session, "model", %{model: model})

    assign(socket, selected: selected)
  end

  defp copy_theme(socket, base) do
    %{model: model, selected: selected} = socket.assigns
    name = Model.next_name(model, base)

    case Model.add_theme(model, name, selected) do
      {:ok, model} ->
        socket |> change(fn _ -> model end) |> assign(selected: name, name_error: nil) |> publish()

      {:error, message} -> put_flash(socket, :error, message)
    end
  end

  defp set_color(%{assigns: %{dialog: {:color, color}}} = socket, value) do
    socket
    |> assign(typed_color: nil)
    |> change_theme(&Theme.put_color(&1, color, value), "color-" <> color)
  end

  defp set_color(socket, _value), do: socket

  defp other_scheme("light"), do: "dark"
  defp other_scheme("dark"), do: "light"

  defp saved(root) do
    case File.read(Path.join(root, "design/tokens.json")) do
      {:ok, json} -> json
      {:error, _} -> nil
    end
  end

  # the font files that the application's CSS loads now
  defp applied_files(root) do
    css =
      case File.read(Path.join(root, "assets/css/theme.css")) do
        {:ok, css} -> css
        {:error, _} -> ""
      end

    for [_, file] <- Regex.scan(~r/url\("\/fonts\/([^"]+)"\)/, css), do: file
  end

  defp save_status(%{saved: nil}), do: :never

  defp save_status(assigns),
    do: if(Tokens.encode(assigns.model) == assigns.saved, do: :saved, else: :changed)

  # in the comparison, the theme being edited and one of the other color scheme, light first
  defp shown_themes(%{compare: true, model: model, selected: selected}) do
    theme = Model.theme(model, selected)

    [theme, Model.counterpart(model, theme)]
    |> Enum.reject(&is_nil/1)
    |> Enum.sort_by(&(&1.scheme != "light"))
  end

  defp shown_themes(%{model: model, selected: selected}), do: [Model.theme(model, selected)]

  defp preview_data(model, themes) do
    Jason.encode!(%{
      themes:
        Map.new(themes, fn theme ->
          {theme.name, Enum.map(CSS.variables(model, theme), &Tuple.to_list/1)}
        end),
      fonts: Fonts.face_css(model.fonts.families, &"/design-system/files/fonts/#{&1}")
    })
  end

  defp preview_src(assigns, theme) do
    screen = if assigns.board == "telas", do: [screen: assigns.screen], else: []
    logo = if assigns.model.logo, do: [logo: logo_name(assigns.model.logo)], else: []
    params = [theme: theme.name, s: assigns.session] ++ screen ++ logo

    ~p"/design-system/preview/#{assigns.board}?#{params}"
  end

  defp logo_name(logo), do: "#{logo.digest}.#{logo.ext}"

  defp logo_url(nil), do: nil
  defp logo_url(logo), do: ~p"/design-system/files/logo/#{logo_name(logo)}"

  # what a reconnection gets back
  defp state(assigns) do
    Jason.encode!(%{
      tokens: Tokens.encode(assigns.model, all_families: true),
      selected: assigns.selected,
      board: assigns.board,
      screen: assigns.screen,
      width: assigns.width
    })
  end

  @impl true
  def render(assigns) do
    theme = Model.theme(assigns.model, assigns.selected)
    shown = shown_themes(assigns)

    assigns =
      assign(assigns,
        theme: theme,
        shown: shown,
        status: save_status(assigns),
        unsaved: assigns.model != assigns.baseline,
        panel: @panel,
        fields: @fields,
        widths: @widths,
        boards: @boards,
        screens: Patterns.all(),
        picking: match?({:color, _}, assigns.dialog)
      )

    ~H"""
    <div
      id="design-system"
      phx-hook=".Page"
      data-unsaved={@unsaved}
      style={@panel}
      class={[
        "relative min-h-screen bg-base-100 text-base-content lg:flex lg:h-screen lg:overflow-clip",
        @fields
      ]}
    >
      <a
        :for={{href, label} <- [{"#save", "Ir para o editor"}, {"#preview-area", "Ir para a prévia"}]}
        href={href}
        class="sr-only focus:not-sr-only focus:absolute focus:left-2 focus:top-2 focus:z-50 focus:rounded-field focus:bg-base-100 focus:px-4 focus:py-2 focus:shadow-lg"
      >
        {label}
      </a>

      <aside class="relative border-base-300 p-3 max-lg:max-h-96 max-lg:overflow-y-auto max-lg:border-b lg:w-48 lg:shrink-0 lg:overflow-y-auto lg:border-r">
        <Editor.theme_list themes={@model.themes} selected={@selected} presets={@presets} />
      </aside>

      <section
        id="editor"
        aria-label="Editor do tema"
        class="border-base-300 max-lg:border-b lg:flex lg:w-80 lg:shrink-0 lg:flex-col lg:border-r"
      >
        <%!-- what acts on the whole design system stays in sight while the controls scroll --%>
        <div
          id="save-bar"
          class="z-10 space-y-2 border-b border-base-300 bg-base-100 px-4 py-3 max-lg:*:max-w-sm max-lg:[@media(min-height:40rem)]:sticky max-lg:[@media(min-height:40rem)]:top-0"
        >
          <button
            type="button"
            id="save"
            phx-click={JS.push_focus() |> JS.push("save")}
            class="btn btn-primary btn-block phx-click-loading:pointer-events-none"
          >
            <span class="contents phx-click-loading:hidden">
              <.icon name="lucide-save" /> Salvar
            </span>
            <span class="hidden phx-click-loading:contents">Conferindo...</span>
          </button>
          <div class="flex flex-wrap gap-2">
            <button
              type="button"
              id="undo"
              phx-click="undo"
              data-next="redo"
              disabled={@history.past == []}
              class="btn btn-sm flex-1 gap-1 px-1.5"
            >
              <.icon name="lucide-undo-2" /> Desfazer
            </button>
            <button
              type="button"
              id="redo"
              phx-click="redo"
              data-next="undo"
              disabled={@history.future == []}
              class="btn btn-sm flex-1 gap-1 px-1.5"
            >
              <.icon name="lucide-redo-2" /> Refazer
            </button>
            <button
              type="button"
              id="revert"
              phx-click="revert"
              title="Voltar ao que o app usa"
              class="btn btn-sm flex-1 gap-1 px-1.5"
            >
              <.icon name="lucide-rotate-ccw" /> Restaurar
            </button>
          </div>
          <.save_badge status={@status} />
        </div>

        <%!-- the color picker takes this place, so the preview stays in sight --%>
        <div class="relative lg:min-h-0 lg:flex-1">
          <div
            id="controls"
            class={[
              "relative space-y-5 p-4 max-lg:*:max-w-sm max-lg:**:scroll-mt-52 lg:h-full lg:overflow-y-auto",
              @picking && "lg:invisible"
            ]}
          >
            <div :if={@load_error} role="alert" class="alert alert-error text-xs">
              {@load_error}. A página abriu com o CSS atual.
            </div>

            <div>
              <div class="flex items-end gap-1">
                <form id="rename" phx-submit="rename" phx-change="noop" class="min-w-0 flex-1">
                  <label class="block">
                    <span class="text-xs text-base-content/70">Nome do tema</span>
                    <input
                      name="name"
                      value={if @name_error, do: elem(@name_error, 0), else: @selected}
                      maxlength="30"
                      pattern="[a-z][a-z0-9\-]*"
                      title="Letras minúsculas, números e hífen, começando por uma letra"
                      phx-blur="rename"
                      aria-invalid={@name_error && "true"}
                      aria-describedby={@name_error && "name-error"}
                      class={["input input-sm validator w-full", @name_error && "input-error"]}
                    />
                  </label>
                </form>
                <button
                  type="button"
                  id="duplicate"
                  phx-click="duplicate"
                  title="Duplicar o tema"
                  aria-label="Duplicar o tema"
                  class="btn btn-sm btn-square"
                >
                  <.icon name="lucide-copy" />
                </button>
                <button
                  type="button"
                  id="remove-theme"
                  phx-click="remove-theme"
                  data-confirm={remove_question(@theme)}
                  data-next="duplicate"
                  title="Remover o tema"
                  aria-label="Remover o tema"
                  disabled={length(@model.themes) == 1}
                  class="btn btn-sm btn-square"
                >
                  <.icon name="lucide-trash" />
                </button>
              </div>
              <p :if={@name_error} id="name-error" role="alert" class="mt-1 text-xs text-error">
                {elem(@name_error, 1)}
              </p>
            </div>

            <div class="grid grid-cols-2 gap-2">
              <button
                type="button"
                id="random"
                phx-click="random"
                title="Sorteia as cores e o raio"
                class="btn btn-sm"
              >
                <.icon name="lucide-dices" /> Aleatório
              </button>
              <button
                type="button"
                id="show-css"
                phx-click={JS.push_focus() |> JS.push("dialog", value: %{name: "css"})}
                class="btn btn-sm"
              >
                <.icon name="lucide-braces" /> CSS
              </button>
            </div>

            <Editor.colors theme={@theme} />
            <Editor.shape theme={@theme} />
            <Editor.options theme={@theme} />
            <Editor.fonts
              fonts={@model.fonts}
              upload={@uploads.font}
              error={@role_error}
              downloading={@downloading}
            />
            <Editor.typography typography={@model.typography} />
            <Editor.logo logo={logo_url(@model.logo)} upload={@uploads.logo} />

            <%!-- what a reconnection gets back --%>
            <form id="state" phx-change="noop" phx-auto-recover="recover">
              <input type="hidden" name="state" value={state(assigns)} />
            </form>
          </div>

          <Dialogs.picker
            :if={@picking}
            color={elem(@dialog, 1)}
            theme={@theme}
            typed={@typed_color}
          />
        </div>
      </section>

      <main
        id="preview-area"
        class="flex min-w-0 flex-1 flex-col gap-2 bg-base-200 p-3 max-lg:h-screen"
      >
        <nav aria-label="Pranchas" class="flex flex-wrap gap-1">
          <button
            :for={{id, title} <- @boards}
            type="button"
            id={"board-#{id}"}
            phx-click="board"
            phx-value-board={id}
            aria-current={id == @board && "page"}
            class={["btn btn-sm lg:max-xl:px-1.5", id == @board && "btn-neutral"]}
          >
            {title}
          </button>
        </nav>

        <div class="flex flex-wrap items-center gap-2">
          <div role="group" aria-label="Largura da prévia" class="join">
            <button
              :for={{value, label} <- @widths}
              type="button"
              id={"width-#{value}"}
              phx-click="width"
              phx-value-width={value}
              aria-pressed={to_string(value == @width)}
              class={["btn btn-sm join-item", value == @width && "btn-neutral"]}
            >
              {label}
            </button>
          </div>
          <button
            type="button"
            id="compare"
            phx-click="compare"
            aria-pressed={to_string(@compare)}
            class={["btn btn-sm", @compare && "btn-neutral"]}
          >
            <.icon name="lucide-columns-2" /> Claro × escuro
          </button>
          <form :if={@board == "telas"} id="screen-form" phx-change="screen">
            <select name="screen" aria-label="Tela de exemplo" class="select select-sm">
              {Phoenix.HTML.Form.options_for_select(Enum.map(@screens, &{&1.title, &1.id}), @screen)}
            </select>
          </form>
        </div>

        <div
          id="preview"
          phx-hook=".Preview"
          data-preview={preview_data(@model, @shown)}
          data-width={@width}
          class="flex min-h-0 flex-1 gap-3"
        >
          <div
            :for={{theme, index} <- Enum.with_index(@shown)}
            :if={connected?(@socket)}
            data-frame
            class="flex min-w-0 flex-1 flex-col"
          >
            <p :if={@compare} class="mb-1 flex text-xs font-medium">
              <span class="truncate">{theme.name}</span>
              <span :if={theme.name == @selected} class="shrink-0">&nbsp;· em edição</span>
              <span :if={length(@shown) == 1} class="shrink-0 text-base-content/70">
                &nbsp;· nenhum tema {other_scheme_label(theme.scheme)} para comparar
              </span>
            </p>
            <div data-box class="min-h-0 flex-1 overflow-hidden rounded-box border border-base-300">
              <iframe
                id={"preview-frame-#{index}"}
                data-theme={theme.name}
                src={preview_src(assigns, theme)}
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
                this.apply(frame)
              })
              this.layout()
            },
            destroyed() {
              this.observer.disconnect()
            },
            apply(frame) {
              const doc = frame.contentDocument
              if (!doc || !doc.head || doc.URL === "about:blank") return
              this.keepLinks(doc)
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
            keepLinks(doc) {
              // the links of the examples must not take the frame elsewhere
              if (doc.keptLinks) return
              doc.keptLinks = true
              doc.addEventListener("click", event => {
                const link = event.target.closest("a[href]")
                if (link && !link.getAttribute("href").startsWith("#")) {
                  event.preventDefault()
                  event.stopPropagation()
                }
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
      </main>

      <Dialogs.help :if={@dialog == "help"} />
      <Dialogs.css :if={@dialog == "css"} css={CSS.theme_css(@model)} />
      <Dialogs.import_theme :if={@dialog == "import"} css={@import_css} error={@import_error} />
      <Dialogs.files
        :if={@dialog == "files"}
        families={@model.fonts.families}
        applied={applied_files(@root)}
      />
      <Dialogs.save
        :if={match?({:save, _, _, _}, @dialog)}
        changes={elem(@dialog, 1)}
        failures={elem(@dialog, 2)}
        not_text={elem(@dialog, 3)}
      />
      <Dialogs.compile_error :if={match?({:compile_error, _}, @dialog)} output={elem(@dialog, 1)} />

      <Layouts.flash_group flash={@flash} />
      <script :type={Phoenix.LiveView.ColocatedHook} name=".Page">
        // the browser asks before a reload or a close loses the changes. Not while a save is
        // under way: a new logo makes the dev live reload refresh the page before the reply.
        // A control that is removed or disabled hands the focus to the one in its data-next
        export default {
          beforeUpdate() {
            this.focused = document.activeElement
          },
          updated() {
            const control = this.focused
            if (!control || (control.isConnected && !control.disabled)) return
            document.getElementById(control.dataset.next)?.focus()
          },
          mounted() {
            this.warn = event => {
              if (!this.el.hasAttribute("data-unsaved")) return
              if (this.el.querySelector("#save-form.phx-submit-loading")) return
              event.preventDefault()
              event.returnValue = ""
            }
            window.addEventListener("beforeunload", this.warn)
          },
          destroyed() {
            window.removeEventListener("beforeunload", this.warn)
          }
        }
      </script>
    </div>
    """
  end

  defp remove_question(%{name: name, default: true}),
    do: "Remover o tema #{name}? Outro tema passa a ser o padrão."

  defp remove_question(%{name: name}), do: "Remover o tema #{name}?"

  defp other_scheme_label("light"), do: "escuro"
  defp other_scheme_label("dark"), do: "claro"

  attr :status, :atom, required: true

  defp save_badge(assigns) do
    ~H"""
    <%!-- one height for the three messages: the controls below must not move --%>
    <div
      id="status"
      role="status"
      class={[
        "flex min-h-[5.375rem] flex-col justify-center rounded-box border p-3 text-xs",
        @status == :saved && "border-success bg-success/10",
        @status != :saved && "border-warning bg-warning/15"
      ]}
    >
      <p :if={@status == :never}>
        <b>Ainda não salvo.</b> O app usa o tema inicial até você salvar.
      </p>
      <p :if={@status == :changed}>
        <b>Há alterações não salvas.</b> O app continua com o que foi salvo antes.
      </p>
      <p :if={@status == :saved}><b>Salvo.</b> É o que o app usa.</p>
      <button
        type="button"
        phx-click={JS.push_focus() |> JS.push("dialog", value: %{name: "help"})}
        class="link mt-1 min-h-6 self-start"
      >
        Como funciona o salvar?
      </button>
    </div>
    """
  end
end
