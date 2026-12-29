defmodule __APP_WEB_MODULE__.UI.Feedback do
  @moduledoc """
  Feedback: alert, error summary, empty state, loading, progress, radial progress, skeleton,
  toast and tooltip. Flash messages are `CoreComponents.flash/1`.
  """
  use Phoenix.Component
  use Gettext, backend: __APP_WEB_MODULE__.Gettext

  import __APP_WEB_MODULE__.CoreComponents, only: [icon: 1]

  @colors ~w(neutral primary secondary accent info success warning error)

  attr :kind, :string, default: "info", values: ~w(info success warning error)
  attr :variant, :string, default: "soft", values: ~w(solid soft outline dash)
  attr :title, :string, default: nil
  slot :inner_block, required: true
  slot :actions

  attr :announce, :boolean,
    default: true,
    doc: "`false` when something else says it, as the focus on `error_summary/1`"

  def alert(assigns) do
    # alert class, icon and the color of the icon where the background is not that color
    kinds = %{
      "info" => {"alert-info", "lucide-info", "text-info"},
      "success" => {"alert-success", "lucide-circle-check", "text-success"},
      "warning" => {"alert-warning", "lucide-triangle-alert", "text-warning"},
      "error" => {"alert-error", "lucide-circle-alert", "text-error"}
    }

    # the soft, outline and dash styles of daisyUI paint the text with the color, which is not
    # readable in every theme: the text stays in base-content and the icon carries the color
    variants = %{
      "solid" => {nil, false},
      "soft" => {"alert-soft text-base-content", true},
      "outline" => {"alert-outline text-base-content", true},
      "dash" => {"alert-dash text-base-content", true}
    }

    {kind_class, icon, icon_color} = kinds[assigns.kind]
    {variant_class, tint_icon?} = variants[assigns.variant]

    assigns =
      assign(assigns,
        kind_class: kind_class,
        icon: icon,
        icon_color: if(tint_icon?, do: icon_color),
        variant_class: variant_class
      )

    ~H"""
    <div
      role={if @announce and @kind in ~w(warning error), do: "alert"}
      aria-live={if @announce and @kind in ~w(info success), do: "polite"}
      aria-atomic={if @announce and @kind in ~w(info success), do: "true"}
      class={["alert", @kind_class, @variant_class]}
    >
      <.icon name={@icon} class={["size-5 shrink-0", @icon_color]} />
      <div>
        <p :if={@title} class="font-semibold">{@title}</p>
        <div class="text-sm">{render_slot(@inner_block)}</div>
      </div>
      <div :if={@actions != []} class="flex gap-2">{render_slot(@actions)}</div>
    </div>
    """
  end

  @doc """
  The summary at the top of a form: how many of its fields have an error, and which ones.
  It shows nothing without an error. Each field still shows its own message below it.
  After a save that fails, it takes the focus (assets/js/error_focus.js), and the focus is what
  makes the screen reader say it: it is not an alert, which would be said a second time. So show
  it only as the answer to a form that was submitted.
  """
  attr :form, Phoenix.HTML.Form, required: true

  attr :fields, :list,
    required: true,
    doc: "`[name: \"Nome\"]`: the fields and their labels, in the order of the screen"

  attr :action, :string,
    default: "save",
    values: ~w(save continue),
    doc: "what the errors keep the person from doing"

  def error_summary(assigns) do
    labels = for {field, label} <- assigns.fields, assigns.form[field].errors != [], do: label
    # one id for each action: a screen may sum up the same form for both
    id = "#{assigns.form.id}-#{assigns.action}-summary"
    assigns = assign(assigns, count: length(labels), labels: labels, id: id)

    ~H"""
    <div
      :if={@count > 0}
      data-error-summary={@form.name}
      role="group"
      aria-labelledby={"#{@id}-title #{@id}-text"}
      tabindex="-1"
      class="scroll-mt-2 rounded-box focus-visible:outline-2 focus-visible:outline-offset-2"
    >
      <.alert kind="error" announce={false}>
        <p id={"#{@id}-title"} class="font-semibold">{summary_title(@action, @count)}</p>
        <p id={"#{@id}-text"}>{summary_text(@labels)}</p>
      </.alert>
    </div>
    """
  end

  defp summary_title("save", count) do
    ngettext("Corrija %{count} campo para salvar", "Corrija %{count} campos para salvar", count)
  end

  defp summary_title("continue", count) do
    ngettext(
      "Corrija %{count} campo para continuar",
      "Corrija %{count} campos para continuar",
      count
    )
  end

  defp summary_text([label]), do: gettext("%{fields} precisa de atenção.", fields: label)

  # "Nome, e-mail e CPF precisam de atenção."
  defp summary_text([first | rest]) do
    {others, [last]} = rest |> Enum.map(&inside_sentence/1) |> Enum.split(-1)
    names = gettext("%{items} e %{last}", items: Enum.join([first | others], ", "), last: last)

    gettext("%{fields} precisam de atenção.", fields: names)
  end

  # a label loses its capital inside the sentence, unless it starts with an acronym
  defp inside_sentence(label) do
    if label =~ ~r/^\p{Lu}{2}/u do
      label
    else
      {initial, others} = String.split_at(label, 1)
      String.downcase(initial) <> others
    end
  end

  attr :title, :string, required: true
  attr :icon, :string, default: "lucide-inbox"
  slot :inner_block, required: true, doc: "one sentence that says why it is empty"
  slot :actions

  def empty_state(assigns) do
    ~H"""
    <div data-empty-state class="flex flex-col items-center gap-2 rounded-box border border-dashed border-base-300 p-8 text-center">
      <.icon name={@icon} class="size-10 text-base-content/70" />
      <h2 class="text-lg font-semibold">{@title}</h2>
      <p class="max-w-sm text-sm">{render_slot(@inner_block)}</p>
      <div :if={@actions != []} class="mt-2 flex flex-wrap justify-center gap-2">
        {render_slot(@actions)}
      </div>
    </div>
    """
  end

  # the default stays a literal in attr, which the reference of /design-system shows
  defp loading_label("Carregando"), do: gettext("Carregando")
  defp loading_label(label), do: label

  attr :type, :string, default: "spinner", values: ~w(spinner dots ring ball bars infinity)
  attr :size, :string, default: "md", values: ~w(xs sm md lg xl)
  attr :label, :string, default: "Carregando"

  def loading(assigns) do
    types = %{
      "spinner" => "loading-spinner",
      "dots" => "loading-dots",
      "ring" => "loading-ring",
      "ball" => "loading-ball",
      "bars" => "loading-bars",
      "infinity" => "loading-infinity"
    }

    sizes = %{
      "xs" => "loading-xs",
      "sm" => "loading-sm",
      "md" => "loading-md",
      "lg" => "loading-lg",
      "xl" => "loading-xl"
    }

    assigns = assign(assigns, type_class: types[assigns.type], size_class: sizes[assigns.size])

    ~H"""
    <span aria-live="polite">
      <span class={["loading", @type_class, @size_class]} aria-hidden="true"></span>
      <span class="sr-only">{loading_label(@label)}</span>
    </span>
    """
  end

  attr :label, :string, required: true
  attr :value, :integer, default: nil, doc: "nil while the amount is unknown"
  attr :max, :integer, default: 100
  attr :color, :string, default: nil, values: [nil | @colors]

  def progress(assigns) do
    colors = %{
      nil => nil,
      "neutral" => "progress-neutral",
      "primary" => "progress-primary",
      "secondary" => "progress-secondary",
      "accent" => "progress-accent",
      "info" => "progress-info",
      "success" => "progress-success",
      "warning" => "progress-warning",
      "error" => "progress-error"
    }

    assigns = assign(assigns, color_class: colors[assigns.color])

    ~H"""
    <progress class={["progress w-full", @color_class]} value={@value} max={@max} aria-label={@label}></progress>
    """
  end

  attr :label, :string, required: true
  attr :value, :integer, required: true, doc: "from 0 to 100"
  attr :color, :string, default: nil, values: [nil | @colors]

  def radial_progress(assigns) do
    colors = %{
      nil => nil,
      "neutral" => "text-neutral",
      "primary" => "text-primary",
      "secondary" => "text-secondary",
      "accent" => "text-accent",
      "info" => "text-info",
      "success" => "text-success",
      "warning" => "text-warning",
      "error" => "text-error"
    }

    assigns = assign(assigns, color_class: colors[assigns.color])

    ~H"""
    <div
      class={["radial-progress", @color_class]}
      style={"--value:#{@value};"}
      role="progressbar"
      aria-label={@label}
      aria-valuenow={@value}
      aria-valuemin="0"
      aria-valuemax="100"
    >
      <span class="text-sm text-base-content">{@value}%</span>
    </div>
    """
  end

  attr :class, :any, default: "h-4 w-full", doc: "the size of the content that is coming"

  def skeleton(assigns) do
    ~H"""
    <div class={["skeleton", @class]} aria-hidden="true"></div>
    """
  end

  attr :position, :string,
    default: "bottom-end",
    values: ~w(top-start top-center top-end bottom-start bottom-center bottom-end)

  attr :class, :any, default: nil
  slot :inner_block, required: true

  def toast(assigns) do
    positions = %{
      "top-start" => "toast-top toast-start",
      "top-center" => "toast-top toast-center",
      "top-end" => "toast-top toast-end",
      "bottom-start" => "toast-start",
      "bottom-center" => "toast-center",
      "bottom-end" => "toast-end"
    }

    assigns = assign(assigns, position_class: positions[assigns.position])

    ~H"""
    <div class={["toast z-50", @position_class, @class]} aria-live="polite">
      {render_slot(@inner_block)}
    </div>
    """
  end

  attr :text, :string, required: true, doc: "short; never the only place of an information"
  attr :position, :string, default: "top", values: ~w(top bottom left right)
  attr :color, :string, default: nil, values: [nil | @colors]
  slot :inner_block, required: true, doc: "a focusable element"

  def tooltip(assigns) do
    positions = %{
      "top" => "tooltip-top",
      "bottom" => "tooltip-bottom",
      "left" => "tooltip-left",
      "right" => "tooltip-right"
    }

    colors = %{
      nil => nil,
      "neutral" => "tooltip-neutral",
      "primary" => "tooltip-primary",
      "secondary" => "tooltip-secondary",
      "accent" => "tooltip-accent",
      "info" => "tooltip-info",
      "success" => "tooltip-success",
      "warning" => "tooltip-warning",
      "error" => "tooltip-error"
    }

    assigns =
      assign(assigns, classes: [positions[assigns.position], colors[assigns.color]])

    ~H"""
    <div class={["tooltip" | @classes]} data-tip={@text}>
      {render_slot(@inner_block)}
    </div>
    """
  end
end
