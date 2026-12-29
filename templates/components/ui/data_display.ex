defmodule __APP_WEB_MODULE__.UI.DataDisplay do
  @moduledoc """
  Data display: accordion, avatar, badge, card, carousel, chat, collapse, countdown, diff,
  3D hover card, hover gallery, kbd, stat, status, rotating text and timeline. The table and
  the data list are `CoreComponents.table/1` and `CoreComponents.list/1`.
  """
  use Phoenix.Component
  use Gettext, backend: __APP_WEB_MODULE__.Gettext

  import __APP_WEB_MODULE__.CoreComponents, only: [icon: 1]

  alias Phoenix.LiveView.JS

  @colors ~w(neutral primary secondary accent info success warning error)
  @sizes ~w(xs sm md lg xl)

  attr :id, :string, required: true, doc: "also the group: one item open at a time"

  slot :item, required: true do
    attr :title, :string, required: true
    attr :open, :boolean
  end

  def accordion(assigns) do
    ~H"""
    <div class="join join-vertical w-full">
      <details
        :for={{item, index} <- Enum.with_index(@item)}
        id={"#{@id}-#{index}"}
        name={@id}
        open={item[:open]}
        class="collapse collapse-arrow join-item border border-base-300 bg-base-100"
        phx-mounted={JS.ignore_attributes(["open"])}
      >
        <summary class="collapse-title font-semibold">{item.title}</summary>
        <div class="collapse-content text-sm">{render_slot(item)}</div>
      </details>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :open, :boolean, default: false
  slot :inner_block, required: true

  def collapse(assigns) do
    ~H"""
    <details
      id={@id}
      open={@open}
      class="collapse collapse-arrow border border-base-300 bg-base-100"
      phx-mounted={JS.ignore_attributes(["open"])}
    >
      <summary class="collapse-title font-semibold">{@title}</summary>
      <div class="collapse-content text-sm">{render_slot(@inner_block)}</div>
    </details>
    """
  end

  attr :alt, :string, required: true, doc: "who or what is shown"
  attr :src, :string, default: nil
  attr :initials, :string, default: nil, doc: "shown when there is no image"
  attr :size, :string, default: "md", values: @sizes
  attr :shape, :string, default: "circle", values: ~w(circle squircle square)
  attr :presence, :string, default: nil, values: [nil, "online", "offline"]

  def avatar(assigns) do
    sizes = %{"xs" => "w-6", "sm" => "w-8", "md" => "w-12", "lg" => "w-16", "xl" => "w-24"}

    shapes = %{
      "circle" => "rounded-full",
      "squircle" => "mask mask-squircle",
      "square" => "rounded-field"
    }

    presences = %{"online" => "avatar-online", "offline" => "avatar-offline", nil => nil}

    assigns =
      assign(assigns,
        size_class: sizes[assigns.size],
        shape_class: shapes[assigns.shape],
        presence_class: presences[assigns.presence]
      )

    ~H"""
    <div class={["avatar", @presence_class, !@src && "avatar-placeholder"]}>
      <div class={[@size_class, @shape_class, !@src && "bg-neutral text-neutral-content"]}>
        <img :if={@src} src={@src} alt={@alt} />
        <span :if={!@src} role="img" aria-label={@alt}>{@initials}</span>
      </div>
    </div>
    """
  end

  attr :color, :string, default: nil, values: [nil | @colors]
  attr :variant, :string, default: "solid", values: ~w(solid soft outline dash ghost)
  attr :size, :string, default: "md", values: @sizes
  slot :inner_block, required: true

  def badge(assigns) do
    colors = %{
      nil => nil,
      "neutral" => "badge-neutral",
      "primary" => "badge-primary",
      "secondary" => "badge-secondary",
      "accent" => "badge-accent",
      "info" => "badge-info",
      "success" => "badge-success",
      "warning" => "badge-warning",
      "error" => "badge-error"
    }

    variants = %{
      "solid" => nil,
      "soft" => "badge-soft",
      "outline" => "badge-outline",
      "dash" => "badge-dash",
      "ghost" => "badge-ghost"
    }

    sizes = %{
      "xs" => "badge-xs",
      "sm" => "badge-sm",
      "md" => "badge-md",
      "lg" => "badge-lg",
      "xl" => "badge-xl"
    }

    # neutral is a surface color: where the style would paint the text with it, base-content
    color = if assigns.color == "neutral" and assigns.variant != "solid", do: nil, else: assigns.color

    assigns =
      assign(assigns, classes: [colors[color], variants[assigns.variant], sizes[assigns.size]])

    ~H"""
    <span class={["badge" | @classes]}>{render_slot(@inner_block)}</span>
    """
  end

  attr :kind, :string,
    required: true,
    values: ~w(neutral info success warning error),
    doc: "what the status means; it sets the color and the icon"

  slot :inner_block, required: true, doc: "the status, in words"

  def status_badge(assigns) do
    # solid: the only style readable with any theme
    kinds = %{
      "neutral" => {"badge-neutral", "lucide-circle-dashed"},
      "info" => {"badge-info", "lucide-info"},
      "success" => {"badge-success", "lucide-check"},
      "warning" => {"badge-warning", "lucide-clock"},
      "error" => {"badge-error", "lucide-x"}
    }

    {kind_class, icon} = Map.fetch!(kinds, assigns.kind)
    assigns = assign(assigns, kind_class: kind_class, icon: icon)

    ~H"""
    <span class={["badge whitespace-nowrap", @kind_class]}>
      <.icon name={@icon} class="size-3" />
      {render_slot(@inner_block)}
    </span>
    """
  end

  attr :title, :string, default: nil
  attr :variant, :string, default: "border", values: ~w(border dash plain)
  attr :size, :string, default: "md", values: @sizes
  attr :class, :any, default: nil
  slot :figure
  slot :inner_block, required: true
  slot :actions

  def card(assigns) do
    variants = %{"border" => "card-border", "dash" => "card-dash", "plain" => nil}

    sizes = %{
      "xs" => "card-xs",
      "sm" => "card-sm",
      "md" => "card-md",
      "lg" => "card-lg",
      "xl" => "card-xl"
    }

    assigns = assign(assigns, classes: [variants[assigns.variant], sizes[assigns.size]])

    ~H"""
    <div class={["card bg-base-100", @classes, @class]}>
      <figure :if={@figure != []}>{render_slot(@figure)}</figure>
      <div class="card-body">
        <h2 :if={@title} class="card-title">{@title}</h2>
        {render_slot(@inner_block)}
        <div :if={@actions != []} class="card-actions justify-end">{render_slot(@actions)}</div>
      </div>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :label, :string, required: true
  slot :item, required: true

  def carousel(assigns) do
    ~H"""
    <div id={@id} class="carousel w-full rounded-box" tabindex="0" role="group" aria-label={@label}>
      <div
        :for={{item, index} <- Enum.with_index(@item)}
        id={"#{@id}-#{index}"}
        class="carousel-item w-full"
      >
        {render_slot(item)}
      </div>
    </div>
    """
  end

  slot :message, required: true do
    attr :author, :string, required: true
    attr :side, :string, values: ~w(start end)
    attr :color, :string, values: ~w(neutral primary secondary accent info success warning error)
    attr :time, :string
    attr :note, :string
  end

  def chat(assigns) do
    colors = %{
      nil => nil,
      "neutral" => "chat-bubble-neutral",
      "primary" => "chat-bubble-primary",
      "secondary" => "chat-bubble-secondary",
      "accent" => "chat-bubble-accent",
      "info" => "chat-bubble-info",
      "success" => "chat-bubble-success",
      "warning" => "chat-bubble-warning",
      "error" => "chat-bubble-error"
    }

    assigns = assign(assigns, colors: colors)

    ~H"""
    <div>
      <div
        :for={message <- @message}
        class={["chat", if(message[:side] == "end", do: "chat-end", else: "chat-start")]}
      >
        <div class="chat-header">
          {message.author} <time class="text-xs text-base-content/70">{message[:time]}</time>
        </div>
        <div class={["chat-bubble", @colors[message[:color]]]}>{render_slot(message)}</div>
        <div :if={message[:note]} class="chat-footer text-base-content/70">{message[:note]}</div>
      </div>
    </div>
    """
  end

  attr :value, :integer, required: true, doc: "from 0 to 999"
  attr :label, :string, required: true, doc: "what is counted"

  def countdown(assigns) do
    ~H"""
    <span class="inline-flex items-baseline gap-1">
      <span class="countdown font-mono text-2xl">
        <span style={"--value:#{@value};"} aria-hidden="true">{@value}</span>
      </span>
      <span class="sr-only">{@value}</span>
      <span class="text-sm">{@label}</span>
    </span>
    """
  end

  attr :label, :string, required: true
  slot :first, required: true, doc: "the image on the left of the divider"
  slot :second, required: true, doc: "the image on the right"

  def diff(assigns) do
    ~H"""
    <figure class="diff aspect-video rounded-box" tabindex="0" aria-label={@label}>
      <div class="diff-item-1" role="img" tabindex="0">{render_slot(@first)}</div>
      <div class="diff-item-2" role="img">{render_slot(@second)}</div>
      <div class="diff-resizer"></div>
    </figure>
    """
  end

  attr :class, :any, default: nil
  slot :inner_block, required: true, doc: "one figure or card"

  def hover_3d(assigns) do
    ~H"""
    <div class={["hover-3d", @class]}>
      {render_slot(@inner_block)}
      <div></div>
      <div></div>
      <div></div>
      <div></div>
      <div></div>
      <div></div>
      <div></div>
      <div></div>
    </div>
    """
  end

  attr :images, :list, required: true, doc: "%{src: ..., alt: ...}, up to 10"
  attr :class, :any, default: "max-w-60"

  def hover_gallery(assigns) do
    ~H"""
    <figure class={["hover-gallery rounded-box", @class]}>
      <img :for={image <- @images} src={image.src} alt={image.alt} />
    </figure>
    """
  end

  attr :size, :string, default: "md", values: @sizes
  slot :inner_block, required: true

  def kbd(assigns) do
    sizes = %{
      "xs" => "kbd-xs",
      "sm" => "kbd-sm",
      "md" => "kbd-md",
      "lg" => "kbd-lg",
      "xl" => "kbd-xl"
    }

    assigns = assign(assigns, size_class: sizes[assigns.size])

    ~H"""
    <kbd class={["kbd", @size_class]}>{render_slot(@inner_block)}</kbd>
    """
  end

  attr :vertical, :boolean, default: false

  slot :stat, required: true do
    attr :title, :string, required: true
    attr :value, :string, required: true
    attr :description, :string
  end

  def stats(assigns) do
    ~H"""
    <div class={[
      "stats w-full border border-base-300 bg-base-100",
      if(@vertical, do: "stats-vertical", else: "stats-vertical sm:stats-horizontal")
    ]}>
      <div :for={stat <- @stat} class="stat">
        <div class="stat-title">{stat.title}</div>
        <div class="stat-value">{stat.value}</div>
        <div :if={stat[:description]} class="stat-desc">{stat[:description]}</div>
        {stat[:inner_block] && render_slot(stat)}
      </div>
    </div>
    """
  end

  attr :label, :string, required: true, doc: "the state, for screen readers"
  attr :color, :string, default: nil, values: [nil | @colors]
  attr :size, :string, default: "md", values: @sizes

  def status(assigns) do
    colors = %{
      nil => nil,
      "neutral" => "status-neutral",
      "primary" => "status-primary",
      "secondary" => "status-secondary",
      "accent" => "status-accent",
      "info" => "status-info",
      "success" => "status-success",
      "warning" => "status-warning",
      "error" => "status-error"
    }

    sizes = %{
      "xs" => "status-xs",
      "sm" => "status-sm",
      "md" => "status-md",
      "lg" => "status-lg",
      "xl" => "status-xl"
    }

    assigns = assign(assigns, classes: [colors[assigns.color], sizes[assigns.size]])

    ~H"""
    <span class={["status" | @classes]} role="img" aria-label={@label}></span>
    """
  end

  attr :words, :list, required: true, doc: "up to 6 words shown in turn"

  def text_rotate(assigns) do
    ~H"""
    <span class="text-rotate">
      <span>
        <span :for={word <- @words}>{word}</span>
      </span>
    </span>
    """
  end

  slot :event, required: true do
    attr :time, :string, required: true
    attr :done, :boolean
  end

  def timeline(assigns) do
    ~H"""
    <ul class="timeline timeline-vertical timeline-compact">
      <li :for={{event, index} <- Enum.with_index(@event)}>
        <hr :if={index > 0} class={event[:done] && "bg-primary"} />
        <div class="timeline-middle">
          <.icon
            name={if event[:done], do: "lucide-circle-check", else: "lucide-circle"}
            class="size-4"
          />
          <span class="sr-only">{if event[:done], do: gettext("concluído"), else: gettext("pendente")}</span>
        </div>
        <div class="timeline-end mb-4 ml-1">
          <time class="block text-xs text-base-content/70">{event.time}</time>
          {render_slot(event)}
        </div>
        <hr :if={index < length(@event) - 1} class={event[:done] && "bg-primary"} />
      </li>
    </ul>
    """
  end
end
