defmodule __APP_WEB_MODULE__.UI.Navigation do
  @moduledoc """
  Navigation: breadcrumbs, dock, links, menu, navbar, pagination, steps and tabs.
  """
  use Phoenix.Component
  use Gettext, backend: __APP_WEB_MODULE__.Gettext

  import __APP_WEB_MODULE__.CoreComponents, only: [icon: 1]

  @colors ~w(neutral primary secondary accent info success warning error)

  slot :item, required: true, doc: "the last one is the current page" do
    attr :navigate, :string
  end

  def breadcrumbs(assigns) do
    ~H"""
    <nav class="breadcrumbs text-sm" aria-label={gettext("Trilha")}>
      <ul>
        <li :for={{item, index} <- Enum.with_index(@item)}>
          <.link :if={item[:navigate]} navigate={item[:navigate]}>{render_slot(item)}</.link>
          <span :if={!item[:navigate]} aria-current={index == length(@item) - 1 && "page"}>
            {render_slot(item)}
          </span>
        </li>
      </ul>
    </nav>
    """
  end

  attr :label, :string, required: true, doc: "the name of the navigation, for screen readers"
  attr :class, :any, default: nil

  slot :item, required: true do
    attr :label, :string, required: true
    attr :icon, :string, required: true
    attr :navigate, :string, required: true
    attr :active, :boolean
  end

  def dock(assigns) do
    ~H"""
    <nav class={["dock dock-sm", @class]} aria-label={@label}>
      <.link
        :for={item <- @item}
        navigate={item.navigate}
        class={item[:active] && "dock-active"}
        aria-current={item[:active] && "page"}
      >
        <.icon name={item.icon} class="size-5" />
        <span class="dock-label">{item.label}</span>
      </.link>
    </nav>
    """
  end

  attr :color, :string, default: nil, values: [nil | @colors]
  attr :hover, :boolean, default: false, doc: "underline only on hover"
  attr :rest, :global, include: ~w(href navigate patch method target rel)
  slot :inner_block, required: true

  def text_link(assigns) do
    colors = %{
      nil => nil,
      # neutral is a surface color: a neutral link has the color of the text around it
      "neutral" => nil,
      "primary" => "link-primary",
      "secondary" => "link-secondary",
      "accent" => "link-accent",
      "info" => "link-info",
      "success" => "link-success",
      "warning" => "link-warning",
      "error" => "link-error"
    }

    assigns = assign(assigns, color_class: colors[assigns.color])

    ~H"""
    <.link class={["link", @color_class, @hover && "link-hover"]} {@rest} phx-no-format>{render_slot(@inner_block)}</.link>
    """
  end

  attr :horizontal, :boolean, default: false
  attr :class, :any, default: nil

  slot :item, required: true do
    attr :navigate, :string
    attr :active, :boolean
    attr :icon, :string
  end

  def menu(assigns) do
    ~H"""
    <ul class={["menu rounded-box bg-base-100", @horizontal && "menu-horizontal", @class]}>
      <li :for={item <- @item}>
        <.link
          navigate={item[:navigate] || "#"}
          class={item[:active] && "menu-active"}
          aria-current={item[:active] && "page"}
        >
          <.icon :if={item[:icon]} name={item[:icon]} class="size-4" />
          {render_slot(item)}
        </.link>
      </li>
    </ul>
    """
  end

  attr :class, :any, default: nil
  slot :start, required: true, doc: "the logo or the title"
  slot :center
  slot :actions

  def navbar(assigns) do
    ~H"""
    <header class={["navbar bg-base-100", @class]}>
      <div class="navbar-start gap-2">{render_slot(@start)}</div>
      <div :if={@center != []} class="navbar-center">{render_slot(@center)}</div>
      <div class="navbar-end gap-2">{render_slot(@actions)}</div>
    </header>
    """
  end

  attr :page, :integer, required: true
  attr :total_pages, :integer, required: true
  attr :on_page, :string, default: "page", doc: "the event, sent with the page number"

  # at the ends the arrows are aria-disabled: the browser takes the focus from a disabled button, and
  # who reached the last page by the keyboard would be left on <body>
  def pagination(assigns) do
    assigns = assign(assigns, pages: pages(assigns.page, assigns.total_pages))

    ~H"""
    <nav class="join" aria-label={gettext("Paginação")}>
      <button
        type="button"
        class={["btn join-item btn-sm", @page <= 1 && "btn-disabled"]}
        phx-click={@page > 1 && @on_page}
        phx-value-page={@page - 1}
        aria-disabled={@page <= 1 && "true"}
        aria-label={gettext("Página anterior")}
      >
        <.icon name="lucide-chevron-left" class="size-4" />
      </button>
      <%= for page <- @pages do %>
        <span :if={page == :gap} class="btn btn-disabled join-item btn-sm" aria-hidden="true">…</span>
        <button
          :if={page != :gap}
          type="button"
          class={["btn join-item btn-sm", page == @page && "btn-active"]}
          phx-click={@on_page}
          phx-value-page={page}
          aria-current={page == @page && "page"}
          aria-label={gettext("Página %{page}", page: page)}
        >
          {page}
        </button>
      <% end %>
      <button
        type="button"
        class={["btn join-item btn-sm", @page >= @total_pages && "btn-disabled"]}
        phx-click={@page < @total_pages && @on_page}
        phx-value-page={@page + 1}
        aria-disabled={@page >= @total_pages && "true"}
        aria-label={gettext("Próxima página")}
      >
        <.icon name="lucide-chevron-right" class="size-4" />
      </button>
    </nav>
    """
  end

  attr :label, :string, required: true
  attr :vertical, :boolean, default: false
  attr :color, :string, default: "primary", values: @colors

  slot :step, required: true do
    attr :done, :boolean
    attr :current, :boolean
  end

  def steps(assigns) do
    colors = %{
      "neutral" => "step-neutral",
      "primary" => "step-primary",
      "secondary" => "step-secondary",
      "accent" => "step-accent",
      "info" => "step-info",
      "success" => "step-success",
      "warning" => "step-warning",
      "error" => "step-error"
    }

    assigns = assign(assigns, color_class: colors[assigns.color])

    ~H"""
    <ol class={["steps w-full", @vertical && "steps-vertical"]} aria-label={@label}>
      <li
        :for={step <- @step}
        class={["step", (step[:done] || step[:current]) && @color_class]}
        aria-current={step[:current] && "step"}
      >
        {render_slot(step)}
      </li>
    </ol>
    """
  end

  attr :label, :string, required: true, doc: "the name of the set, for screen readers"
  attr :variant, :string, default: "border", values: ~w(border lift box)
  attr :size, :string, default: "md", values: ~w(xs sm md lg xl)

  slot :tab, required: true do
    attr :patch, :string, required: true
    attr :active, :boolean
  end

  def tabs(assigns) do
    variants = %{"border" => "tabs-border", "lift" => "tabs-lift", "box" => "tabs-box"}

    sizes = %{
      "xs" => "tabs-xs",
      "sm" => "tabs-sm",
      "md" => "tabs-md",
      "lg" => "tabs-lg",
      "xl" => "tabs-xl"
    }

    assigns =
      assign(assigns, variant_class: variants[assigns.variant], size_class: sizes[assigns.size])

    ~H"""
    <nav class={["tabs", @variant_class, @size_class]} aria-label={@label}>
      <.link
        :for={tab <- @tab}
        patch={tab.patch}
        class={
          [
            "tab",
            # daisyUI fades the inactive ones to 50%, below 4.5:1 against the page
            (tab[:active] && "tab-active") || "text-base-content/70 hover:text-base-content"
          ]
        }
        aria-current={tab[:active] && "page"}
      >
        {render_slot(tab)}
      </.link>
    </nav>
    """
  end

  # the first, the last and the neighbours of the current page
  defp pages(current, total) do
    [1, current - 1, current, current + 1, total]
    |> Enum.filter(&(&1 >= 1 and &1 <= total))
    |> Enum.uniq()
    |> Enum.sort()
    |> Enum.flat_map_reduce(0, fn page, previous ->
      {if(page - previous > 1, do: [:gap, page], else: [page]), page}
    end)
    |> elem(0)
  end
end
