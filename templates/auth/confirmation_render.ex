  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} width="sm" header={!!@current_scope} current_scope={@current_scope}>
      <div class="flex justify-center"><.logo class="h-10" /></div>
      <.card>
        <h1 class="text-lg font-semibold">{gettext("Boas-vindas")}</h1>
        <p class="text-sm wrap-anywhere">{@user.email}</p>

        <.form
          :if={!@user.confirmed_at}
          for={@form}
          id="confirmation_form"
          phx-mounted={JS.focus_first()}
          phx-submit="submit"
          action={~p"/users/log-in?_action=confirmed"}
          phx-trigger-action={@trigger_submit}
          class="flex flex-col gap-2"
        >
          <.input field={@form[:token]} type="hidden" />
          <.button
            variant="primary"
            name={@form[:remember_me].name}
            value="true"
            phx-disable-with={gettext("Confirmando…")}
          >
            {gettext("Confirmar e ficar conectado")}
          </.button>
          <.button variant="ghost" phx-disable-with={gettext("Confirmando…")}>
            {gettext("Confirmar e entrar só desta vez")}
          </.button>
        </.form>

        <.form
          :if={@user.confirmed_at}
          for={@form}
          id="login_form"
          phx-submit="submit"
          phx-mounted={JS.focus_first()}
          action={~p"/users/log-in"}
          phx-trigger-action={@trigger_submit}
          class="flex flex-col gap-2"
        >
          <.input field={@form[:token]} type="hidden" />
          <.button :if={@current_scope} variant="primary" phx-disable-with={gettext("Entrando…")}>
            {gettext("Entrar")}
          </.button>
          <.button
            :if={!@current_scope}
            variant="primary"
            name={@form[:remember_me].name}
            value="true"
            phx-disable-with={gettext("Entrando…")}
          >
            {gettext("Entrar e continuar conectado")}
          </.button>
          <.button :if={!@current_scope} variant="ghost" phx-disable-with={gettext("Entrando…")}>
            {gettext("Entrar só desta vez")}
          </.button>
        </.form>

        <p :if={!@user.confirmed_at} class="text-center text-sm">
          {gettext("Se preferir entrar com senha, defina uma nas configurações da conta.")}
        </p>
      </.card>
    </Layouts.app>
    """
  end
