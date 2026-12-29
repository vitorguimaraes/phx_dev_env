defmodule __APP_WEB_MODULE__.DesignSystem.CSS do
  @moduledoc """
  `assets/css/theme.css`: the fonts, the typography and the daisyUI themes, and the CSS
  variables that the preview applies without recompiling.
  """
  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale

  def theme_css(%Model{} = model) do
    declarations =
      Enum.map(model.fonts.roles, fn role ->
        comment = if role.usage == "", do: "", else: "  /* #{role.usage} */\n"
        "#{comment}  --font-#{role.token}: #{Fonts.stack(role.family, role.token)};\n"
      end) ++
        for {name, value} <- TypeScale.variables(model.typography),
            do: "  #{name}: #{value};\n"

    faces = Fonts.face_css(Fonts.used(model.fonts))
    faces = if faces == "", do: "", else: faces <> "\n"

    """
    /* Gerado por /design-system a partir de design/tokens.json: não edite, altere na página. */

    #{faces}@theme static {
    #{declarations}}

    #{Enum.map_join(model.themes, "\n", &Theme.css/1)}
    :root {
      --ds-tema-light: #{Model.light_theme(model).name};
      --ds-tema-dark: #{Model.dark_theme(model).name};
      --heading-tracking: #{tracking(model)};
    }

    #{dark_variant(model)}

    @layer base {
      body {
        font-family: var(--font-sans);
        font-size: var(--text-base);
        line-height: var(--text-base--line-height);
      }

      h1,
      h2,
      h3 {
        font-family: var(--font-display);
        letter-spacing: var(--heading-tracking);
      }

      /* a altura de linha é do texto corrido: os controles não esticam com ela */
      .btn,
      .input,
      .select,
      .tab,
      .badge,
      .menu li > * {
        line-height: 1.5;
      }
    #{root_rule(model.typography)}}

    /* o menu do daisyUI só muda o fundo no foco: o teclado precisa de um contorno */
    .menu li > :focus-visible {
      outline: 2px solid currentColor;
      outline-offset: -2px;
    }

    /* o botão que envia fica desabilitado, e o "Salvando…" dele precisa continuar legível */
    .btn:is(.phx-submit-loading, .phx-click-loading):disabled {
      color: var(--color-base-content);
    }

    /* correções sobre o daisyUI. Em :where(), para as classes utilitárias continuarem valendo */
    @layer utilities {
      /* o botão do daisyUI tem altura fixa, e um rótulo de duas linhas saía dela: --size passa a
         ser o mínimo. max-content não estica o botão ao lado de algo mais alto, e o recuo cabe na
         folga de uma linha só */
      :where(.btn:not(.btn-square, .btn-circle)) {
        height: max-content;
        min-height: var(--size);
        max-width: 100%;
        padding-block: clamp(0px, (var(--size) - 1lh) / 2 - var(--border, 1px), 0.25rem);
      }

      /* a trilha corta o que passa da borda, e isso cortava o anel de foco do link na ponta: o recuo
         dá lugar aos 4 px dele, e a margem negativa mantém o texto alinhado com o resto da tela */
      :where(.breadcrumbs) {
        max-width: calc(100% + 0.5rem);
        margin-inline: -0.25rem;
        padding-inline: 0.25rem;
      }

      /* a trilha quebra a linha em vez de rolar de lado: o Chromium não rola até um link que já
         aparece em parte, e o foco ficava em um link cortado. Um nome maior que a linha quebra no meio,
         e o vão entre as linhas afasta os alvos de toque */
      :where(.breadcrumbs > :is(menu, ul, ol)) {
        flex-wrap: wrap;
        row-gap: 0.25rem;
        white-space: normal;
        overflow-wrap: anywhere;
      }

      /* o último item não quebra: fica na linha enquanto couberem 6rem dele, e o que não couber termina
         em reticências */
      :where(.breadcrumbs li:last-child) {
        min-width: 6rem;
        flex: 1 1 0%;
        white-space: nowrap;
      }

      /* a seta antes de cada item também é um item flex, e encolhia junto */
      :where(.breadcrumbs li)::before {
        flex-shrink: 0;
      }

      :where(.breadcrumbs li:last-child > *) {
        display: block;
        overflow: hidden;
        text-overflow: ellipsis;
      }

      /* a borda do cartão vem em base-200, quase igual ao fundo */
      :where(.card-border, .card-dash) {
        border-color: var(--color-base-300);
      }

      /* rótulos no tamanho e na cor do texto: 12 px em cinza se leem como legenda */
      :where(.fieldset, label.label) {
        font-size: var(--text-sm);
      }

      :where(label:not(.input, .select) > .label, label.label) {
        color: var(--color-base-content);
        /* o daisyUI não quebra o rótulo, e um comprido fazia a página rolar de lado */
        white-space: normal;
        overflow-wrap: anywhere;
      }
    }
    """
  end

  @doc """
  The variables of one theme as the preview applies them: colors, shape, fonts and type scale,
  and the size of the root.
  """
  def variables(%Model{} = model, theme) do
    fonts =
      for role <- model.fonts.roles,
          do: {"--font-#{role.token}", Fonts.stack(role.family, role.token)}

    Enum.sort(theme.vars) ++
      fonts ++
      TypeScale.variables(model.typography) ++
      [
        {"--heading-tracking", tracking(model)},
        {"color-scheme", theme.scheme},
        {"font-size", TypeScale.root_size(model.typography)}
      ]
  end

  # the base size, only when it is not the one of the browser. The editor keeps its own
  defp root_rule(%{base: 16}), do: ""

  defp root_rule(typography) do
    """

      /* o tamanho base; o painel do /design-system não muda com ele */
      html:not(:has(#design-system)) {
        font-size: #{TypeScale.root_size(typography)};
      }
    """
  end

  defp tracking(model), do: "#{Color.number(model.typography.tracking, 3)}em"

  # the `dark:` utilities follow the themes with a dark color scheme
  defp dark_variant(model) do
    selectors =
      case for(theme <- model.themes, theme.scheme == "dark", do: theme.name) do
        [] ->
          "[data-theme=sem-tema-escuro]"

        names ->
          Enum.map_join(names, ", ", &"[data-theme=#{&1}], [data-theme=#{&1}] *")
      end

    "@custom-variant dark (&:where(#{selectors}));"
  end
end
