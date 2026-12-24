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
    }

    /* o menu do daisyUI só muda o fundo no foco: o teclado precisa de um contorno */
    .menu li > :focus-visible {
      outline: 2px solid currentColor;
      outline-offset: -2px;
    }
    """
  end

  @doc """
  The variables of one theme as the preview applies them: colors, shape, fonts and type scale.
  """
  def variables(%Model{} = model, theme) do
    fonts =
      for role <- model.fonts.roles,
          do: {"--font-#{role.token}", Fonts.stack(role.family, role.token)}

    Enum.sort(theme.vars) ++
      fonts ++
      TypeScale.variables(model.typography) ++
      [{"--heading-tracking", tracking(model)}, {"color-scheme", theme.scheme}]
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
