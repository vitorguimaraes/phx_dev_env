defmodule __APP_WEB_MODULE__.UI.Layout do
  @moduledoc """
  Layout: divider, drawer, footer, hero, indicator, join, mask and stack.
  """
  use Phoenix.Component
  use Gettext, backend: __APP_WEB_MODULE__.Gettext

  @colors ~w(neutral primary secondary accent info success warning error)

  attr :horizontal, :boolean, default: false, doc: "a vertical line between columns"
  attr :color, :string, default: nil, values: [nil | @colors]
  slot :inner_block

  def divider(assigns) do
    colors = %{
      nil => nil,
      "neutral" => "divider-neutral",
      "primary" => "divider-primary",
      "secondary" => "divider-secondary",
      "accent" => "divider-accent",
      "info" => "divider-info",
      "success" => "divider-success",
      "warning" => "divider-warning",
      "error" => "divider-error"
    }

    assigns = assign(assigns, color_class: colors[assigns.color])

    ~H"""
    <div class={["divider", @horizontal && "divider-horizontal", @color_class]}>
      {render_slot(@inner_block)}
    </div>
    """
  end

  attr :id, :string, required: true, doc: "open it with a label for this id"
  attr :label, :string, required: true, doc: "the name of the side panel"
  attr :class, :any, default: nil
  slot :side, required: true
  slot :inner_block, required: true

  def drawer(assigns) do
    ~H"""
    <div class={["drawer", @class]}>
      <input id={@id} type="checkbox" class="drawer-toggle" aria-label={@label} />
      <div class="drawer-content">{render_slot(@inner_block)}</div>
      <div class="drawer-side z-20">
        <label for={@id} aria-label={gettext("Fechar")} class="drawer-overlay"></label>
        <aside class="min-h-full w-64 bg-base-200 p-4">{render_slot(@side)}</aside>
      </div>
    </div>
    """
  end

  attr :class, :any, default: nil
  slot :inner_block, required: true, doc: "columns of links, each a nav with a footer-title"

  def footer(assigns) do
    ~H"""
    <footer class={["footer bg-base-200 p-6 sm:footer-horizontal", @class]}>
      {render_slot(@inner_block)}
    </footer>
    """
  end

  attr :class, :any, default: "bg-base-200 py-16"
  slot :inner_block, required: true

  def hero(assigns) do
    ~H"""
    <div class={["hero rounded-box", @class]}>
      <div class="hero-content text-center">
        <div class="max-w-md">{render_slot(@inner_block)}</div>
      </div>
    </div>
    """
  end

  attr :label, :string, required: true, doc: "the content of the mark, e.g. a count"
  attr :color, :string, default: "primary", values: @colors
  slot :inner_block, required: true

  def indicator(assigns) do
    colors = %{
      "neutral" => "badge-neutral",
      "primary" => "badge-primary",
      "secondary" => "badge-secondary",
      "accent" => "badge-accent",
      "info" => "badge-info",
      "success" => "badge-success",
      "warning" => "badge-warning",
      "error" => "badge-error"
    }

    assigns = assign(assigns, color_class: colors[assigns.color])

    ~H"""
    <div class="indicator">
      <span class={["badge indicator-item badge-sm", @color_class]}>{@label}</span>
      {render_slot(@inner_block)}
    </div>
    """
  end

  attr :vertical, :boolean, default: false
  slot :inner_block, required: true, doc: "elements with the join-item class"

  def join(assigns) do
    ~H"""
    <div class={["join", @vertical && "join-vertical"]}>{render_slot(@inner_block)}</div>
    """
  end

  attr :src, :string, required: true
  attr :alt, :string, required: true

  attr :shape, :string,
    default: "squircle",
    values: ~w(squircle heart hexagon hexagon-2 decagon pentagon diamond square circle star
               star-2 triangle)

  attr :class, :any, default: "w-32"

  def mask(assigns) do
    shapes = %{
      "squircle" => "mask-squircle",
      "heart" => "mask-heart",
      "hexagon" => "mask-hexagon",
      "hexagon-2" => "mask-hexagon-2",
      "decagon" => "mask-decagon",
      "pentagon" => "mask-pentagon",
      "diamond" => "mask-diamond",
      "square" => "mask-square",
      "circle" => "mask-circle",
      "star" => "mask-star",
      "star-2" => "mask-star-2",
      "triangle" => "mask-triangle"
    }

    assigns = assign(assigns, shape_class: shapes[assigns.shape])

    ~H"""
    <img src={@src} alt={@alt} class={["mask", @shape_class, @class]} />
    """
  end

  attr :class, :any, default: "w-48"
  slot :inner_block, required: true, doc: "the elements to pile up, the first on top"

  def stack(assigns) do
    ~H"""
    <div class={["stack", @class]}>{render_slot(@inner_block)}</div>
    """
  end
end
