defmodule __APP_WEB_MODULE__.UI.DataInput do
  @moduledoc """
  Data input: calendar, fieldset, file input, filter, label, radio group, range, rating,
  toggle and validator. Text inputs, selects, textareas and checkboxes are
  `CoreComponents.input/1`.
  """
  use Phoenix.Component

  import __APP_WEB_MODULE__.CoreComponents, only: [icon: 1, translate_error: 1]

  @colors ~w(neutral primary secondary accent info success warning error)
  @sizes ~w(xs sm md lg xl)
  @months ~w(janeiro fevereiro março abril maio junho julho agosto setembro outubro novembro
             dezembro)

  attr :month, Date, required: true, doc: "any day of the month shown"
  attr :selected, Date, default: nil
  attr :on_select, :string, default: "select-date", doc: "the event, sent with the ISO date"
  attr :on_month, :string, default: "show-month", doc: "the event, sent with the ISO date"

  def calendar(assigns) do
    first = Date.beginning_of_month(assigns.month)
    start = Date.beginning_of_week(first, :sunday)
    days = Enum.map(0..41, &Date.add(start, &1))
    title = String.capitalize("#{Enum.at(@months, first.month - 1)} de #{first.year}")

    assigns =
      assign(assigns,
        first: first,
        weeks: Enum.chunk_every(days, 7),
        title: title,
        previous: Date.add(first, -1),
        next: Date.add(Date.end_of_month(first), 1)
      )

    ~H"""
    <div class="w-fit rounded-box border border-base-300 bg-base-100 p-2">
      <div class="flex items-center justify-between gap-2">
        <button
          type="button"
          class="btn btn-ghost btn-sm btn-square"
          phx-click={@on_month}
          phx-value-date={@previous}
          aria-label="Mês anterior"
        >
          <.icon name="lucide-chevron-left" class="size-4" />
        </button>
        <span class="text-sm font-semibold" aria-live="polite">{@title}</span>
        <button
          type="button"
          class="btn btn-ghost btn-sm btn-square"
          phx-click={@on_month}
          phx-value-date={@next}
          aria-label="Próximo mês"
        >
          <.icon name="lucide-chevron-right" class="size-4" />
        </button>
      </div>
      <table class="text-center text-sm" aria-label={@title}>
        <thead>
          <tr class="text-xs text-base-content/70">
            <th :for={day <- ~w(D S T Q Q S S)} scope="col" class="size-8 font-normal">{day}</th>
          </tr>
        </thead>
        <tbody>
          <tr :for={week <- @weeks}>
            <td :for={day <- week}>
              <button
                :if={day.month == @first.month}
                type="button"
                class={["btn btn-sm btn-square", day_class(day, @selected)]}
                phx-click={@on_select}
                phx-value-date={day}
                aria-pressed={to_string(day == @selected)}
              >
                {day.day}
              </button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  attr :legend, :string, required: true
  slot :inner_block, required: true

  def fieldset(assigns) do
    ~H"""
    <fieldset class="fieldset rounded-box border border-base-300 bg-base-100 p-4">
      <legend class="fieldset-legend">{@legend}</legend>
      {render_slot(@inner_block)}
    </fieldset>
    """
  end

  attr :for, :string, required: true, doc: "the id of the field"
  slot :inner_block, required: true

  def label(assigns) do
    ~H"""
    <label class="label" for={@for}>{render_slot(@inner_block)}</label>
    """
  end

  attr :id, :string, required: true
  attr :name, :string, required: true
  attr :label, :string, required: true
  attr :color, :string, default: nil, values: [nil | @colors]
  attr :size, :string, default: "md", values: @sizes
  attr :rest, :global, include: ~w(accept multiple required disabled)

  def file_input(assigns) do
    colors = %{
      nil => nil,
      "neutral" => "file-input-neutral",
      "primary" => "file-input-primary",
      "secondary" => "file-input-secondary",
      "accent" => "file-input-accent",
      "info" => "file-input-info",
      "success" => "file-input-success",
      "warning" => "file-input-warning",
      "error" => "file-input-error"
    }

    sizes = %{
      "xs" => "file-input-xs",
      "sm" => "file-input-sm",
      "md" => "file-input-md",
      "lg" => "file-input-lg",
      "xl" => "file-input-xl"
    }

    assigns = assign(assigns, classes: [colors[assigns.color], sizes[assigns.size]])

    ~H"""
    <div class="flex flex-col gap-1">
      <label class="label text-sm" for={@id}>{@label}</label>
      <input type="file" id={@id} name={@name} class={["file-input w-full" | @classes]} {@rest} />
    </div>
    """
  end

  attr :name, :string, required: true
  attr :label, :string, required: true, doc: "what is filtered"
  attr :options, :list, required: true, doc: "the labels, which are also the values"
  attr :value, :string, default: nil

  def filter(assigns) do
    ~H"""
    <div class="filter" role="radiogroup" aria-label={@label}>
      <input class="btn filter-reset btn-sm" type="radio" name={@name} value="" aria-label="Todos" />
      <input
        :for={option <- @options}
        class="btn btn-sm"
        type="radio"
        name={@name}
        value={option}
        aria-label={option}
        checked={option == @value}
      />
    </div>
    """
  end

  attr :name, :string, required: true
  attr :legend, :string, required: true
  attr :options, :list, required: true, doc: "{label, value} pairs"
  attr :value, :string, default: nil
  attr :color, :string, default: "primary", values: @colors
  attr :size, :string, default: "md", values: @sizes

  def radio_group(assigns) do
    colors = %{
      "neutral" => "radio-neutral",
      "primary" => "radio-primary",
      "secondary" => "radio-secondary",
      "accent" => "radio-accent",
      "info" => "radio-info",
      "success" => "radio-success",
      "warning" => "radio-warning",
      "error" => "radio-error"
    }

    sizes = %{
      "xs" => "radio-xs",
      "sm" => "radio-sm",
      "md" => "radio-md",
      "lg" => "radio-lg",
      "xl" => "radio-xl"
    }

    assigns = assign(assigns, classes: [colors[assigns.color], sizes[assigns.size]])

    ~H"""
    <fieldset class="fieldset">
      <legend class="fieldset-legend">{@legend}</legend>
      <label :for={{text, value} <- @options} class="flex min-h-6 items-center gap-2 text-sm">
        <input
          type="radio"
          name={@name}
          value={value}
          checked={value == @value}
          aria-label={if text == "", do: @legend}
          class={["radio" | @classes]}
        />
        {text}
      </label>
    </fieldset>
    """
  end

  attr :name, :string, required: true
  attr :label, :string, required: true
  attr :value, :integer, required: true
  attr :min, :integer, default: 0
  attr :max, :integer, default: 100
  attr :step, :integer, default: 1
  attr :color, :string, default: "primary", values: @colors
  attr :size, :string, default: "md", values: @sizes

  def range(assigns) do
    colors = %{
      "neutral" => "range-neutral",
      "primary" => "range-primary",
      "secondary" => "range-secondary",
      "accent" => "range-accent",
      "info" => "range-info",
      "success" => "range-success",
      "warning" => "range-warning",
      "error" => "range-error"
    }

    sizes = %{
      "xs" => "range-xs",
      "sm" => "range-sm",
      "md" => "range-md",
      "lg" => "range-lg",
      "xl" => "range-xl"
    }

    assigns = assign(assigns, classes: [colors[assigns.color], sizes[assigns.size]])

    ~H"""
    <label class="flex flex-col gap-1 text-sm">
      <span>{@label}</span>
      <input
        type="range"
        name={@name}
        value={@value}
        min={@min}
        max={@max}
        step={@step}
        class={["range min-h-6 w-full" | @classes]}
      />
    </label>
    """
  end

  attr :name, :string, required: true
  attr :label, :string, required: true
  attr :value, :integer, default: 0
  attr :max, :integer, default: 5
  attr :readonly, :boolean, default: false

  def rating(assigns) do
    ~H"""
    <div class="rating" role="radiogroup" aria-label={@label}>
      <input
        :for={star <- 1..@max}
        type="radio"
        name={@name}
        value={star}
        checked={star == @value}
        disabled={@readonly}
        aria-label={"#{star} de #{@max}"}
        class="mask mask-star-2 bg-warning"
      />
    </div>
    """
  end

  attr :field, Phoenix.HTML.FormField, default: nil
  attr :name, :string, default: nil
  attr :checked, :boolean, default: false
  attr :label, :string, required: true
  attr :color, :string, default: "primary", values: @colors
  attr :size, :string, default: "md", values: @sizes
  attr :rest, :global, include: ~w(disabled required)

  def toggle(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, name: assigns.name || field.name)
    |> assign(checked: Phoenix.HTML.Form.normalize_value("checkbox", field.value))
    |> assign(errors: Enum.map(errors, &translate_error/1))
    |> toggle()
  end

  def toggle(assigns) do
    colors = %{
      "neutral" => "toggle-neutral",
      "primary" => "toggle-primary",
      "secondary" => "toggle-secondary",
      "accent" => "toggle-accent",
      "info" => "toggle-info",
      "success" => "toggle-success",
      "warning" => "toggle-warning",
      "error" => "toggle-error"
    }

    sizes = %{
      "xs" => "toggle-xs",
      "sm" => "toggle-sm",
      "md" => "toggle-md",
      "lg" => "toggle-lg",
      "xl" => "toggle-xl"
    }

    assigns =
      assigns
      |> assign_new(:errors, fn -> [] end)
      |> assign(classes: [colors[assigns.color], sizes[assigns.size]])

    ~H"""
    <div>
      <label class="flex min-h-6 items-center gap-2 text-sm">
        <input type="hidden" name={@name} value="false" disabled={@rest[:disabled]} />
        <input
          type="checkbox"
          name={@name}
          value="true"
          checked={@checked}
          class={["toggle" | @classes]}
          {@rest}
        />
        {@label}
      </label>
      <p :for={error <- @errors} class="mt-1 text-sm text-error">{error}</p>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :name, :string, required: true
  attr :label, :string, required: true
  attr :hint, :string, required: true, doc: "the rule, shown when the value breaks it"
  attr :type, :string, default: "text", values: ~w(text email password url tel number)
  attr :rest, :global, include: ~w(required pattern minlength maxlength min max placeholder value)

  def validator(assigns) do
    ~H"""
    <div class="flex flex-col gap-1">
      <label class="label text-sm" for={@id}>{@label}</label>
      <input
        type={@type}
        id={@id}
        name={@name}
        class="input validator w-full"
        aria-describedby={"#{@id}-hint"}
        {@rest}
      />
      <p id={"#{@id}-hint"} class="validator-hint hidden">{@hint}</p>
    </div>
    """
  end

  defp day_class(day, selected) when day == selected, do: "btn-primary"

  defp day_class(day, _selected),
    do: if(day == Date.utc_today(), do: "btn-outline", else: "btn-ghost")
end
