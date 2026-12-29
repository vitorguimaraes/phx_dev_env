defmodule __APP_WEB_MODULE__.InterfaceRulesTest do
  @moduledoc """
  The rules of design/DESIGN.md that the code itself shows: a screen uses the components of the
  application, never an element or a class of theirs written by hand, only theme colors, and a
  <.modal> to confirm, never `data-confirm`. A color that is below 4.5:1 as text in some theme is
  not painted as text. A prototype is a screen, under the same rules.
  """
  use ExUnit.Case, async: true

  alias __APP_WEB_MODULE__.DesignSystem.Documents
  alias __APP_WEB_MODULE__.DesignSystem.Model

  @web "lib/__APP___web"

  @prototypes "dev/__APP___web/prototypes"
  # the pages that list and frame the prototypes, not screens of the application
  @prototype_pages ~w(index_live.ex frame_live.ex)

  # the files that define components and the pages that Phoenix generates, relative to @web. Add
  # one only with the developer's approval
  @exceptions ~w(
    components/core_components.ex
    components/layouts.ex
    components/layouts/
    components/ui.ex
    components/ui/
    controllers/user_registration_html/
    controllers/user_session_html/
    controllers/user_settings_html/
  )

  @components %{
    "button" => "<.button>",
    "input" => "<.input>",
    "select" => ~s(<.input type="select">),
    "textarea" => ~s(<.input type="textarea">),
    "table" => "<.table>",
    "form" => "<.form>"
  }

  @element ~r/<(button|input|select|textarea|table|form)\b/
  # a class that paints a color as text, and the components that do it with their `color`
  @text_class ~r/^(?:[a-z0-9-]+:)*!?(?:text|link)-([a-z]+)(?:\/\d+)?!?$/
  @text_component ~r/<\.(text_link|radial_progress)\b(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*?\scolor="([a-z]+)"/
  # the confirmation of the browser
  @data_confirm ~r/\bdata-confirm\b/
  # the value of a class attribute, a string or an expression with braces inside
  @class_attribute ~r/class=(?:"([^"]*)"|\{((?:[^{}]|\{[^{}]*\})*)\})/
  @component_class ~r/^([a-z0-9-]+:)*(btn|badge|card)(-|$)/
  @color_outside_theme ~r/^([a-z0-9-]+:)*(text|bg|border|ring|fill|stroke|outline|from|to)-(white|black|\[(#|rgb|hsl|oklch)|(red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose|slate|gray|zinc|neutral|stone)-\d)/

  test "the screens use the components of the application and the colors of the theme" do
    assert File.dir?(@web)

    # the colors of the theme as saved, the same that design/DESIGN.md names
    {:ok, model} = Model.load(File.cwd!())
    restricted = Documents.not_text_colors(model)

    violations = for file <- screens(), violation <- violations(file, restricted), do: violation

    assert violations == [], """
    Screens are built with the components of design/componentes/ and the colors of the theme:

    #{Enum.join(violations, "\n")}

    A file that defines components goes in @exceptions, with the developer's approval.
    """
  end

  defp screens do
    in_the_app =
      for file <- Path.wildcard("#{@web}/**/*.{ex,heex}"),
          not String.starts_with?(Path.relative_to(file, @web), @exceptions),
          do: file

    prototypes =
      for file <- Path.wildcard("#{@prototypes}/**/*.{ex,heex}"),
          Path.relative_to(file, @prototypes) not in @prototype_pages,
          do: file

    in_the_app ++ prototypes
  end

  defp violations(file, restricted) do
    source = File.read!(file)

    for {start, template} <- templates(file, source),
        {offset, message} <-
          elements(template) ++
            classes(template, restricted) ++
            text_components(template, restricted) ++ confirmations(template) do
      line = source |> binary_part(0, start + offset) |> String.split("\n") |> length()
      "#{file}:#{line}: #{message}"
    end
  end

  # the HEEx of a file and where it starts: the whole .heex file, or each ~H sigil
  defp templates(file, source) do
    if String.ends_with?(file, ".heex") do
      [{0, blank_comments(source)}]
    else
      for [_ | captures] <- Regex.scan(~r/~H(?:"""(.*?)"""|"([^\n]*)")/s, source, return: :index) do
        {start, length} = List.last(captures)
        {start, blank_comments(binary_part(source, start, length))}
      end
    end
  end

  # spaces in place of the comments, so the positions do not change
  defp blank_comments(template) do
    Regex.replace(~r/<!--.*?-->|<%!--.*?--%>|<%#.*?%>/s, template, fn comment ->
      String.replace(comment, ~r/[^\n]/, " ")
    end)
  end

  defp elements(template) do
    for [{offset, _}, {start, length}] <- Regex.scan(@element, template, return: :index) do
      element = binary_part(template, start, length)
      {offset, "<#{element}> written by hand: use #{@components[element]}"}
    end
  end

  defp classes(template, restricted) do
    for [{offset, _} | captures] <- Regex.scan(@class_attribute, template, return: :index),
        {start, length} = List.last(captures),
        class <- words(binary_part(template, start, length)),
        message <- [class_violation(class, restricted)],
        message != nil do
      {offset, message}
    end
  end

  defp text_components(template, restricted) do
    for [{offset, _}, component, color] <-
          Regex.scan(@text_component, template, return: :index),
        name = binary_part(template, elem(color, 0), elem(color, 1)),
        name in restricted do
      component = binary_part(template, elem(component, 0), elem(component, 1))
      {offset, ~s(<.#{component} color="#{name}">: #{unreadable(name)})}
    end
  end

  defp unreadable(color),
    do: "#{color} is below 4.5:1 as text in the theme, see design/DESIGN.md"

  defp confirmations(template) do
    for [{offset, _}] <- Regex.scan(@data_confirm, template, return: :index) do
      {offset, "data-confirm: confirm in a <.modal>"}
    end
  end

  defp words(value), do: String.split(value, [" ", "\n", "\"", "'", ","], trim: true)

  defp class_violation(class, restricted) do
    text_color = Regex.run(@text_class, class, capture: :all_but_first)

    cond do
      class =~ @component_class -> ~s(class "#{class}": use the component, not its class)
      class =~ @color_outside_theme -> ~s(class "#{class}": a color outside the theme)
      text_color && hd(text_color) in restricted -> ~s(class "#{class}": #{unreadable(hd(text_color))})
      true -> nil
    end
  end
end
