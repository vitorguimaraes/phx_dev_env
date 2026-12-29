defmodule __APP_WEB_MODULE__.UI.DataInput do
  @moduledoc """
  Data input: calendar, fieldset, file input, upload, filter, label, radio group, range, rating,
  toggle and validator. Text inputs, selects, textareas and checkboxes are
  `CoreComponents.input/1`.
  """
  use Phoenix.Component
  use Gettext, backend: __APP_WEB_MODULE__.Gettext

  import __APP_WEB_MODULE__.CoreComponents,
    only: [icon: 1, translate_error: 1, error_aria: 3, error_id: 2]

  @colors ~w(neutral primary secondary accent info success warning error)
  @sizes ~w(xs sm md lg xl)

  defp month_names do
    [
      gettext("janeiro"),
      gettext("fevereiro"),
      gettext("março"),
      gettext("abril"),
      gettext("maio"),
      gettext("junho"),
      gettext("julho"),
      gettext("agosto"),
      gettext("setembro"),
      gettext("outubro"),
      gettext("novembro"),
      gettext("dezembro")
    ]
  end

  # the initial fits the column and the name is what a screen reader says; the context of
  # pgettext tells apart the days that start with the same letter
  defp weekdays do
    [
      {pgettext("domingo", "D"), gettext("domingo")},
      {pgettext("segunda-feira", "S"), gettext("segunda-feira")},
      {pgettext("terça-feira", "T"), gettext("terça-feira")},
      {pgettext("quarta-feira", "Q"), gettext("quarta-feira")},
      {pgettext("quinta-feira", "Q"), gettext("quinta-feira")},
      {pgettext("sexta-feira", "S"), gettext("sexta-feira")},
      {pgettext("sábado", "S"), gettext("sábado")}
    ]
  end

  # the date in Brasília, UTC-3 all year round since Brazil dropped daylight saving time in 2019;
  # from 21h there, the UTC date is already the next day
  @doc false
  def brasilia_today(now \\ DateTime.utc_now()),
    do: now |> DateTime.add(-3, :hour) |> DateTime.to_date()

  # the selected day, when the month shown has it, or else its first one
  defp tab_stop(first, selected) do
    if selected && Date.beginning_of_month(selected) == first, do: selected, else: first
  end

  attr :month, Date, required: true, doc: "any day of the month shown"
  attr :selected, Date, default: nil
  attr :on_select, :string, default: "select-date", doc: "the event, sent with the ISO date"
  attr :on_month, :string, default: "show-month", doc: "the event, sent with the ISO date"

  # one of its days is the stop of Tab, and calendar_keys.js moves it with the arrows
  def calendar(assigns) do
    first = Date.beginning_of_month(assigns.month)
    start = Date.beginning_of_week(first, :sunday)
    days = Enum.map(0..41, &Date.add(start, &1))
    month = Enum.at(month_names(), first.month - 1)
    title = String.capitalize(gettext("%{month} de %{year}", month: month, year: first.year))

    assigns =
      assign(assigns,
        first: first,
        weeks: Enum.chunk_every(days, 7),
        weekdays: weekdays(),
        month_name: month,
        title: title,
        tab_stop: tab_stop(first, assigns.selected),
        previous: Date.add(first, -1),
        next: Date.add(Date.end_of_month(first), 1)
      )

    ~H"""
    <div data-calendar class="w-fit rounded-box border border-base-300 bg-base-100 p-2">
      <div class="flex items-center justify-between gap-2">
        <button
          type="button"
          class="btn btn-ghost btn-sm btn-square"
          phx-click={@on_month}
          phx-value-date={@previous}
          data-month="previous"
          aria-label={gettext("Mês anterior")}
        >
          <.icon name="lucide-chevron-left" class="size-4" />
        </button>
        <span class="text-sm font-semibold" aria-live="polite">{@title}</span>
        <button
          type="button"
          class="btn btn-ghost btn-sm btn-square"
          phx-click={@on_month}
          phx-value-date={@next}
          data-month="next"
          aria-label={gettext("Próximo mês")}
        >
          <.icon name="lucide-chevron-right" class="size-4" />
        </button>
      </div>
      <table role="grid" class="text-center text-sm" aria-label={@title}>
        <thead>
          <tr class="text-xs text-base-content/70">
            <th :for={{initial, name} <- @weekdays} scope="col" class="relative size-8 font-normal">
              <span aria-hidden="true">{initial}</span>
              <span class="sr-only">{name}</span>
            </th>
          </tr>
        </thead>
        <tbody>
          <tr :for={week <- @weeks}>
            <td :for={{day, {_initial, weekday}} <- Enum.zip(week, @weekdays)}>
              <button
                :if={day.month == @first.month}
                type="button"
                class={["btn btn-sm btn-square", day_class(day, @selected)]}
                phx-click={@on_select}
                phx-value-date={day}
                aria-label={
                  gettext("%{weekday}, %{day} de %{month} de %{year}",
                    weekday: weekday,
                    day: day.day,
                    month: @month_name,
                    year: @first.year
                  )
                }
                aria-pressed={to_string(day == @selected)}
                tabindex={if day == @tab_stop, do: "0", else: "-1"}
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

  attr :upload, Phoenix.LiveView.UploadConfig,
    required: true,
    doc: "of allow_upload/3: @uploads.name"

  attr :label, :string, required: true
  attr :hint, :string, default: nil, doc: "the types and size accepted, such as PDF até 2 MB"
  attr :on_remove, :string, default: "remove-upload", doc: "the event, sent with the ref"

  def upload(assigns) do
    ~H"""
    <div class="space-y-2">
      <p class="text-sm font-semibold">{@label}</p>
      <label
        phx-drop-target={@upload.ref}
        class="flex cursor-pointer flex-col items-center gap-1 rounded-box border border-dashed border-base-300 p-6 text-center hover:bg-base-200 focus-within:outline-2 focus-within:outline-offset-2 [&.phx-drop-target-active]:bg-base-200"
      >
        <.icon name="lucide-upload" class="size-6" />
        <span class="text-sm">{gettext("Solte o arquivo aqui ou clique para escolher")}</span>
        <span :if={@hint} class="text-xs text-base-content/70">{@hint}</span>
        <.live_file_input upload={@upload} class="sr-only" aria-label={@label} />
      </label>
      <.upload_error :for={error <- upload_errors(@upload)} error={error} />
      <ul :if={@upload.entries != []} class="space-y-2">
        <li :for={entry <- @upload.entries} class="rounded-box border border-base-300 p-3">
          <div class="flex items-center justify-between gap-2">
            <span class="min-w-0 truncate text-sm">{entry.client_name}</span>
            <button
              type="button"
              class="btn btn-ghost btn-sm btn-square"
              phx-click={@on_remove}
              phx-value-ref={entry.ref}
              aria-label={gettext("Remover %{name}", name: entry.client_name)}
            >
              <.icon name="lucide-x" />
            </button>
          </div>
          <%!-- a refused file has no progress, and a sent one says so in words --%>
          <p :if={entry.done?} aria-live="polite" class="flex items-center gap-2 text-sm">
            <.icon name="lucide-circle-check" class="size-5 shrink-0" /> {gettext("Enviado")}
          </p>
          <progress
            :if={!entry.done? and upload_errors(@upload, entry) == []}
            class="progress w-full"
            value={entry.progress}
            max="100"
            aria-label={gettext("Envio de %{name}", name: entry.client_name)}
          ></progress>
          <.upload_error :for={error <- upload_errors(@upload, entry)} error={error} />
        </li>
      </ul>
    </div>
    """
  end

  attr :error, :atom, required: true

  defp upload_error(assigns) do
    ~H"""
    <.field_error role="alert">{upload_message(@error)}</.field_error>
    """
  end

  attr :rest, :global
  slot :inner_block, required: true

  # as the error below a field of CoreComponents.input/1
  defp field_error(assigns) do
    ~H"""
    <p class="mt-1.5 flex items-center gap-2 text-sm text-error" {@rest}>
      <.icon name="lucide-circle-alert" class="size-5 shrink-0" />
      {render_slot(@inner_block)}
    </p>
    """
  end

  defp upload_message(:too_large), do: gettext("O arquivo é grande demais")
  defp upload_message(:not_accepted), do: gettext("Este tipo de arquivo não é aceito")
  defp upload_message(:too_many_files), do: gettext("Há arquivos demais")
  defp upload_message(_error), do: gettext("O envio falhou: tente de novo")

  attr :name, :string, required: true
  attr :label, :string, required: true, doc: "what is filtered"
  attr :options, :list, required: true, doc: "the labels, which are also the values"
  attr :value, :string, default: nil

  def filter(assigns) do
    ~H"""
    <div class="filter" role="radiogroup" aria-label={@label}>
      <%!-- daisyUI draws the reset square, for an "×": a word needs its own width.
          Without a choice it collapses the reset, which would still take the focus of the
          keyboard: out of the tab order then, and shown if the arrows go back to it --%>
      <input
        class={[
          "btn filter-reset btn-sm aspect-auto",
          "[.filter:not(:has(:checked))_&]:not-focus:invisible",
          "focus-visible:me-1 focus-visible:w-auto focus-visible:scale-100 focus-visible:opacity-100",
          "focus-visible:border-(length:--border) focus-visible:px-(--btn-p)"
        ]}
        type="radio"
        name={@name}
        value=""
        aria-label={gettext("Todos")}
      />
      <input
        :for={option <- @options}
        class="btn btn-sm checked:btn-neutral"
        type="radio"
        name={@name}
        value={option}
        aria-label={option}
        checked={option == @value}
      />
    </div>
    """
  end

  attr :field, Phoenix.HTML.FormField, default: nil, doc: "gives the name, value and errors"
  attr :name, :string, default: nil, doc: "needed without a field"
  attr :legend, :string, required: true
  attr :options, :list, required: true, doc: "{label, value} pairs"
  attr :value, :any, default: nil
  attr :errors, :list, default: [], doc: "the messages, without a field"
  attr :disabled, :boolean, default: false, doc: "of the whole group, which then sends nothing"
  attr :color, :string, default: "primary", values: @colors
  attr :size, :string, default: "md", values: @sizes

  def radio_group(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, name: assigns.name || field.name)
    |> assign(value: assigns.value || field.value)
    |> assign(errors: Enum.map(errors, &translate_error/1))
    |> radio_group()
  end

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
    <fieldset class="fieldset" disabled={@disabled}>
      <legend class="fieldset-legend">{@legend}</legend>
      <%!-- a group with nothing chosen sends nothing: without this, used_input?/1 would keep
          the error of a required choice from showing --%>
      <input type="hidden" name={@name} value="" />
      <label
        :for={{text, value} <- @options}
        class="flex min-h-6 items-center gap-2 text-sm wrap-anywhere"
      >
        <input
          type="radio"
          name={@name}
          value={value}
          checked={@value != nil and to_string(value) == to_string(@value)}
          aria-label={if text == "", do: @legend}
          class={["radio" | @classes]}
          {error_aria(%{}, @errors, @name)}
        />
        {text}
      </label>
      <.field_error :for={{error, i} <- Enum.with_index(@errors)} id={error_id(@name, i)}>
        {error}
      </.field_error>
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
    <label class="flex flex-col gap-1 text-sm wrap-anywhere">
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
        aria-label={gettext("%{star} de %{max}", star: star, max: @max)}
        class="mask mask-star-2 bg-warning"
      />
    </div>
    """
  end

  attr :field, Phoenix.HTML.FormField, default: nil
  attr :name, :string, default: nil
  attr :checked, :boolean, default: false
  attr :label, :string, required: true
  # declared, or the call of the first clause would drop it: rest is global
  attr :errors, :list, default: [], doc: "the messages, without a field"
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

    assigns = assign(assigns, classes: [colors[assigns.color], sizes[assigns.size]])

    ~H"""
    <div>
      <label class="flex min-h-6 items-center gap-2 text-sm wrap-anywhere">
        <input type="hidden" name={@name} value="false" disabled={@rest[:disabled]} />
        <input
          type="checkbox"
          name={@name}
          value="true"
          checked={@checked}
          class={["toggle" | @classes]}
          {error_aria(@rest, @errors, @name)}
        />
        {@label}
      </label>
      <.field_error :for={{error, i} <- Enum.with_index(@errors)} id={error_id(@name, i)}>
        {error}
      </.field_error>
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
    do: if(day == brasilia_today(), do: "btn-outline", else: "btn-ghost")
end
