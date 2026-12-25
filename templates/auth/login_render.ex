  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} width="sm" header={!!@current_scope} current_scope={@current_scope}>
      <div class="flex justify-center"><.logo class="h-10" /></div>
      <.card>
        <h1 class="text-lg font-semibold">{gettext("Entrar")}</h1>
        <p :if={@current_scope} class="text-sm">
          {gettext("Confirme sua identidade para fazer ações sensíveis na conta.")}
        </p>

        <.alert
          :if={local_mail_adapter?()}
          kind="info"
          title={gettext("E-mails ficam nesta máquina")}
        >
          {gettext("Veja os enviados na")}
          <.text_link href="/dev/mailbox">{gettext("caixa de e-mails local")}</.text_link>
        </.alert>
        <.alert
          :if={Phoenix.Flash.get(@flash, :login_error)}
          kind="error"
          title={gettext("Não foi possível entrar")}
        >
          {Phoenix.Flash.get(@flash, :login_error)}
        </.alert>

        <.form
          :let={f}
          for={@form}
          id="login_form_password"
          action={~p"/users/log-in"}
          phx-submit="submit_password"
          phx-trigger-action={@trigger_submit}
          class="flex flex-col"
          novalidate
        >
          <.input
            readonly={!!@current_scope}
            field={f[:email]}
            type="email"
            label={gettext("E-mail")}
            autocomplete="username"
            spellcheck="false"
            required
            phx-mounted={JS.focus()}
          />
          <.input
            field={@form[:password]}
            type="password"
            label={gettext("Senha")}
            autocomplete="current-password"
            spellcheck="false"
          />
          <.button
            variant="primary"
            name={@form[:remember_me].name}
            value="true"
            phx-disable-with={gettext("Entrando…")}
          >
            {gettext("Entrar e continuar conectado")}
          </.button>
          <.button variant="ghost" phx-disable-with={gettext("Entrando…")}>
            {gettext("Entrar só desta vez")}
          </.button>
        </.form>

        <.divider>{gettext("ou")}</.divider>

        <.form
          :let={f}
          for={@magic_form}
          id="login_form_magic"
          action={~p"/users/log-in"}
          phx-submit="submit_magic"
          class="flex flex-col"
          novalidate
        >
          <.input
            readonly={!!@current_scope}
            field={f[:email]}
            type="email"
            label={gettext("E-mail para o link")}
            autocomplete="username"
            spellcheck="false"
            required
          />
          <.button phx-disable-with={gettext("Enviando…")}>
            {gettext("Receber um link por e-mail")}
          </.button>
        </.form>

        <p :if={!@current_scope} class="text-center text-sm">
          {gettext("Não tem conta?")}
          <.text_link navigate={~p"/users/register"}>{gettext("Criar conta")}</.text_link>
        </p>
      </.card>
    </Layouts.app>
    """
  end
