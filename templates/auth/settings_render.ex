  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} width="2xl" current_scope={@current_scope}>
      <.header>
        {gettext("Configurações")}
        <:subtitle>{gettext("O e-mail e a senha da conta.")}</:subtitle>
      </.header>

      <.card title={gettext("E-mail")}>
        <.form
          for={@email_form}
          id="email_form"
          phx-submit="update_email"
          phx-change="validate_email"
          novalidate
        >
          <.input
            field={@email_form[:email]}
            type="email"
            label={gettext("E-mail")}
            autocomplete="username"
            spellcheck="false"
            required
          />
          <div class="flex justify-end">
            <.button variant="primary" phx-disable-with={gettext("Enviando…")}>
              {gettext("Trocar e-mail")}
            </.button>
          </div>
        </.form>
      </.card>

      <.card title={gettext("Senha")}>
        <.form
          for={@password_form}
          id="password_form"
          action={~p"/users/update-password"}
          method="post"
          phx-change="validate_password"
          phx-submit="update_password"
          phx-trigger-action={@trigger_submit}
          novalidate
        >
          <.input
            type="hidden"
            id="hidden_user_email"
            name={@password_form[:email].name}
            value={@current_email}
          />
          <.input
            field={@password_form[:password]}
            type="password"
            label={gettext("Nova senha")}
            autocomplete="new-password"
            spellcheck="false"
            required
          />
          <.input
            field={@password_form[:password_confirmation]}
            type="password"
            label={gettext("Confirme a nova senha")}
            autocomplete="new-password"
            spellcheck="false"
          />
          <div class="flex justify-end">
            <.button variant="primary" phx-disable-with={gettext("Salvando…")}>
              {gettext("Salvar senha")}
            </.button>
          </div>
        </.form>
      </.card>
    </Layouts.app>
    """
  end
