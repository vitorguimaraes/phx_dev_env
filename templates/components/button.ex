  @doc """
  Renders a button with navigation support.

  Without a variant it is the neutral button, readable with any theme. `variant="link"` paints
  its text with the primary color: see design/DESIGN.md for the colors readable as text.

  ## Examples

      <.button>Send!</.button>
      <.button phx-click="go" variant="primary">Send!</.button>
      <.button variant="ghost" size="sm">Cancel</.button>
      <.button navigate={~p"/"}>Home</.button>
      <.button type="button" phx-click="add">Add a row</.button>
  """
  attr :rest, :global, include: ~w(href navigate patch method download name value disabled form type)
  attr :class, :any

  attr :variant, :string,
    values: ~w(primary secondary accent neutral info success warning error outline ghost link)

  attr :size, :string, values: ~w(xs sm md lg xl)
  slot :inner_block, required: true

  def button(%{rest: rest} = assigns) do
    variants = %{
      nil => nil,
      "primary" => "btn-primary",
      "secondary" => "btn-secondary",
      "accent" => "btn-accent",
      "neutral" => "btn-neutral",
      "info" => "btn-info",
      "success" => "btn-success",
      "warning" => "btn-warning",
      "error" => "btn-error",
      "outline" => "btn-outline",
      "ghost" => "btn-ghost",
      "link" => "btn-link"
    }

    sizes = %{
      nil => nil,
      "xs" => "btn-xs",
      "sm" => "btn-sm",
      "md" => nil,
      "lg" => "btn-lg",
      "xl" => "btn-xl"
    }

    assigns =
      assign_new(assigns, :class, fn ->
        ["btn", Map.fetch!(variants, assigns[:variant]), Map.fetch!(sizes, assigns[:size])]
      end)

    if rest[:href] || rest[:navigate] || rest[:patch] do
      ~H"""
      <.link class={@class} {@rest}>
        {render_slot(@inner_block)}
      </.link>
      """
    else
      ~H"""
      <button class={@class} {@rest}>
        {render_slot(@inner_block)}
      </button>
      """
    end
  end
