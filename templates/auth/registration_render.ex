  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} width="sm" header={false} current_scope={@current_scope}>
      <div class="flex justify-center"><.logo class="h-10" /></div>
      <.card>
        <h1 class="text-lg font-semibold">{gettext("Criar conta")}</h1>

        <.form
          for={@form}
          id="registration_form"
          phx-submit="save"
          phx-change="validate"
          class="flex flex-col"
          novalidate
        >
          <.input
            field={@form[:email]}
            type="email"
            label={gettext("E-mail")}
            autocomplete="username"
            spellcheck="false"
            required
            phx-mounted={JS.focus()}
          />
          <.button variant="primary" phx-disable-with={gettext("Criando a conta…")}>
            {gettext("Criar conta")}
          </.button>
        </.form>

        <p class="text-center text-sm">
          {gettext("Já tem conta?")}
          <.text_link navigate={~p"/users/log-in"}>{gettext("Entrar")}</.text_link>
        </p>
      </.card>
    </Layouts.app>
    """
  end
