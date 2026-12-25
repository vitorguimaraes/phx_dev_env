  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} width="sm" header={!!@current_scope} current_scope={@current_scope}>
      <div class="flex justify-center"><.logo class="h-10" /></div>
      <.card>
        <h1 class="text-lg font-semibold">Entrar</h1>
        <p :if={@current_scope} class="text-sm">
          Confirme sua identidade para fazer ações sensíveis na conta.
        </p>

        <.alert :if={local_mail_adapter?()} kind="info" title="E-mails ficam nesta máquina">
          Veja os enviados na <.text_link href="/dev/mailbox">caixa de e-mails local</.text_link>
        </.alert>
        <.alert
          :if={Phoenix.Flash.get(@flash, :login_error)}
          kind="error"
          title="Não foi possível entrar"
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
            label="E-mail"
            autocomplete="username"
            spellcheck="false"
            required
            phx-mounted={JS.focus()}
          />
          <.input
            field={@form[:password]}
            type="password"
            label="Senha"
            autocomplete="current-password"
            spellcheck="false"
          />
          <.button
            variant="primary"
            name={@form[:remember_me].name}
            value="true"
            phx-disable-with="Entrando…"
          >
            Entrar e continuar conectado
          </.button>
          <.button variant="ghost" phx-disable-with="Entrando…">Entrar só desta vez</.button>
        </.form>

        <.divider>ou</.divider>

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
            label="E-mail para o link"
            autocomplete="username"
            spellcheck="false"
            required
          />
          <.button phx-disable-with="Enviando…">Receber um link por e-mail</.button>
        </.form>

        <p :if={!@current_scope} class="text-center text-sm">
          Não tem conta? <.text_link navigate={~p"/users/register"}>Criar conta</.text_link>
        </p>
      </.card>
    </Layouts.app>
    """
  end
