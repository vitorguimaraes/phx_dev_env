defmodule __APP_WEB_MODULE__.DesignSystem.Editing do
  @moduledoc """
  The design system being edited at `/design-system` and what changes it: themes, colors, shape,
  typography, fonts, logo, history, import and save. The page keeps it in its assigns and hands
  these events here.
  """
  use __APP_WEB_MODULE__, :verified_routes

  import Phoenix.Component, only: [assign: 2]
  import Phoenix.LiveView

  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Documents
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.History
  alias __APP_WEB_MODULE__.DesignSystem.Logo
  alias __APP_WEB_MODULE__.DesignSystem.LogoPalette
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.Save
  alias __APP_WEB_MODULE__.DesignSystem.Tokens
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale

  @events ~w(select new-theme duplicate rename remove-theme preset flag random pick swatch
             color suggest shape typography role add-role remove-role google face delete-face
             remove-logo logo-colors logo-options logo-palette
             validate-upload cancel-upload import-draft import dialog close copied
             undo redo revert save confirm-save recover noop)

  @colors Theme.colors()

  @doc "The events handled here."
  def events, do: @events

  @doc "The assigns of the design system being edited, its uploads and its messages."
  def mount(socket) do
    root = Model.root()

    {model, load_error} =
      case Model.load(root) do
        {:ok, model} -> {model, nil}
        {:error, message, model} -> {model, message}
      end

    socket
    |> assign(root: root, model: model, saved: saved(root))
    # what a reload of the page would bring back
    |> assign(baseline: model)
    |> assign(
      history: %History{},
      selected: Enum.find(model.themes, hd(model.themes), & &1.default).name
    )
    # what was typed and not accepted stays in its field, to be corrected
    |> assign(dialog: nil, load_error: load_error, role_error: nil, typed_color: nil)
    |> assign(name_error: nil, import_css: "", import_error: nil, downloading: false)
    # the colors read from the logo, as {url, colors}, and how their alternatives are applied
    |> assign(logo_colors: nil, logo_text: "tint", logo_all_themes: false)
    |> assign(presets: Theme.presets(root))
    |> attach_hook(:clear_flash, :handle_event, &clear_old_flash/3)
    |> attach_hook(:clear_flash_on_patch, :handle_params, &clear_old_flash/3)
    |> allow_upload(:font,
      accept: ~w(.woff2 .ttf),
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
    )
  end

  @doc "Applies a change of the model as one step of the history."
  def change(socket, fun, key \\ nil) do
    %{model: model, history: history} = socket.assigns

    case fun.(model) do
      ^model ->
        socket

      new ->
        socket
        |> assign(model: new, history: History.push(history, model, key))
        |> keep_selection()
    end
  end

  # themes

  def handle_event("select", %{"name" => name}, socket) do
    if Model.theme(socket.assigns.model, name),
      do: {:noreply, assign(socket, selected: name, name_error: nil)},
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
         |> assign(selected: String.trim(name), name_error: nil)}

      {:error, message} ->
        {:noreply, assign(socket, name_error: {name, message})}
    end
  end

  def handle_event("remove-theme", _params, socket) do
    socket = assign(socket, dialog: nil)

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
      do:
        {:noreply,
         put_flash(socket, :error, "#{file} está em uso no app. Salve sem essa fonte antes.")},
      else: {:noreply, change(socket, &%{&1 | fonts: Fonts.delete_face(&1.fonts, file)})}
  end

  # logo

  def handle_event("remove-logo", _params, socket),
    do: {:noreply, change(socket, &%{&1 | logo: nil})}

  # the browser counted the colors of the logo; an answer about another file is dropped
  def handle_event("logo-colors", %{"src" => src, "samples" => samples}, socket) do
    if src == logo_url(socket.assigns.model.logo),
      do: {:noreply, assign(socket, logo_colors: {src, LogoPalette.colors(samples)})},
      else: {:noreply, socket}
  end

  def handle_event("logo-options", params, socket) do
    text = params["text"]
    known? = List.keymember?(LogoPalette.text_styles(), text, 0)

    {:noreply,
     assign(socket,
       logo_text: if(known?, do: text, else: socket.assigns.logo_text),
       logo_all_themes: params["all_themes"] == "true"
     )}
  end

  # one step of the history, whether it paints one theme or all of them
  def handle_event("logo-palette", %{"id" => id}, socket) do
    %{model: model, selected: selected, logo_text: text, logo_all_themes: all?} = socket.assigns
    colors = colors_of_logo(socket.assigns)

    paint = fn theme ->
      options = LogoPalette.options(theme, colors, text)

      case Enum.find(options, &(&1.id == id)) do
        nil -> theme
        option -> LogoPalette.apply_option(theme, option)
      end
    end

    themes =
      Enum.map(model.themes, &if(all? or &1.name == selected, do: paint.(&1), else: &1))

    if themes == model.themes do
      {:noreply, socket}
    else
      where = if all?, do: "em todos os temas", else: "no tema #{selected}"

      {:noreply,
       socket
       |> change(&%{&1 | themes: themes})
       |> put_flash(:info, "Cores do logo aplicadas #{where}. Desfazer (Ctrl+Z) volta atrás.")}
    end
  end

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
         |> put_flash(:info, imported_message(names, css))}

      {:error, message} ->
        {:noreply, assign(socket, import_css: css, import_error: message)}
    end
  end

  def handle_event("dialog", %{"name" => name}, socket) when name in ~w(help css files import remove),
    do: {:noreply, assign(socket, dialog: name, import_error: nil)}

  def handle_event("close", _params, socket), do: {:noreply, assign(socket, dialog: nil)}

  def handle_event("copied", %{"ok" => true}, socket),
    do: {:noreply, put_flash(socket, :info, "CSS copiado.")}

  def handle_event("copied", _params, socket),
    do: {:noreply, put_flash(socket, :error, "O navegador não deixou copiar: selecione o texto.")}

  # history

  def handle_event("undo", _params, socket) do
    {model, history} = History.undo(socket.assigns.history, socket.assigns.model)
    {:noreply, socket |> assign(model: model, history: history) |> keep_selection()}
  end

  def handle_event("redo", _params, socket) do
    {model, history} = History.redo(socket.assigns.history, socket.assigns.model)
    {:noreply, socket |> assign(model: model, history: history) |> keep_selection()}
  end

  # back to what is saved (or, before the first save, to what the app uses)
  def handle_event("revert", _params, socket) do
    case Model.load(socket.assigns.root) do
      {:ok, model} ->
        message =
          if model == socket.assigns.model,
            do: "Nada a restaurar: a página já mostra o que o app usa.",
            else: "Voltou ao que o app usa. Desfazer (Ctrl+Z) traz as alterações de volta."

        {:noreply,
         socket
         |> assign(baseline: model)
         |> change(fn _ -> model end)
         |> put_flash(:info, message)}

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
        {:noreply, put_flash(socket, :error, "Confirme que aceita o contraste abaixo de 4,5:1.")}

      {:error, output} ->
        {:noreply, assign(socket, dialog: {:compile_error, output})}
    end
  end

  # the design system that the browser kept while the connection was lost (the address brings
  # back what was on screen)
  def handle_event("recover", %{"state" => state}, socket) do
    with {:ok, %{"tokens" => tokens} = sent} <- Jason.decode(state),
         {:ok, model} <- Tokens.decode(tokens) do
      model = Model.complete(model, socket.assigns.root)

      {:noreply,
       socket
       |> change(fn _ -> model end)
       |> assign(selected: (Model.theme(model, sent["selected"]) || hd(model.themes)).name)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("noop", _params, socket), do: {:noreply, socket}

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
    message = "Falha ao baixar a fonte. Confira a conexão e tente de novo."
    {:noreply, socket |> assign(downloading: false) |> put_flash(:error, message)}
  end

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
  defp clear_old_flash(event, _params, socket)
       when event in ~w(noop validate-upload recover logo-colors),
       do: {:cont, socket}

  defp clear_old_flash(_event, _params, socket), do: {:cont, clear_flash(socket)}

  defp imported_message(names, css) do
    ignored = css |> Theme.blocks() |> Enum.flat_map(&Theme.ignored(&1.variables)) |> Enum.uniq()
    message = "Importado: #{Enum.join(names, ", ")}."

    if ignored == [],
      do: message,
      else: message <> " Ignorados, por terem valor não aceito: #{Enum.join(ignored, ", ")}."
  end

  defp change_theme(socket, fun, key \\ nil) do
    name = socket.assigns.selected
    change(socket, &Model.update_theme(&1, name, fun), key && "#{name}-#{key}")
  end

  # the selected theme may have been removed, renamed or undone
  defp keep_selection(socket) do
    %{model: model, selected: selected} = socket.assigns
    assign(socket, selected: (Model.theme(model, selected) || hd(model.themes)).name)
  end

  defp copy_theme(socket, base) do
    %{model: model, selected: selected} = socket.assigns
    name = Model.next_name(model, base)

    case Model.add_theme(model, name, selected) do
      {:ok, model} ->
        socket
        |> change(fn _ -> model end)
        |> assign(selected: name, name_error: nil)

      {:error, message} ->
        put_flash(socket, :error, message)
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

  @doc "The design tokens as saved, or nil before the first save."
  def saved(root) do
    case File.read(Path.join(root, "design/tokens.json")) do
      {:ok, json} -> json
      {:error, _} -> nil
    end
  end

  @doc "Whether what is being edited is saved, has changes or was never saved."
  def save_status(%{saved: nil}), do: :never

  def save_status(assigns),
    do: if(Tokens.encode(assigns.model) == assigns.saved, do: :saved, else: :changed)

  @doc "The font files that the application's CSS loads now."
  def applied_files(root) do
    case File.read(Path.join(root, "assets/css/theme.css")) do
      {:ok, css} -> for [_, file] <- Regex.scan(~r/url\("\/fonts\/([^"]+)"\)/, css), do: file
      {:error, _} -> []
    end
  end

  @doc "The URL of a logo that may not be saved yet."
  def logo_url(nil), do: nil
  def logo_url(logo), do: ~p"/design-system/files/logo/#{"#{logo.digest}.#{logo.ext}"}"

  @doc "The colors read from the current logo, or nil until the browser sends them."
  def colors_of_logo(%{logo_colors: {src, colors}, model: model}),
    do: if(src == logo_url(model.logo), do: colors)

  def colors_of_logo(_assigns), do: nil

  @doc "What a reconnection gets back."
  def recovery(assigns) do
    Jason.encode!(%{
      tokens: Tokens.encode(assigns.model, all_families: true),
      selected: assigns.selected
    })
  end
end
