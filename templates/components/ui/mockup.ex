defmodule __APP_WEB_MODULE__.UI.Mockup do
  @moduledoc """
  Mockups, for showing the product: browser, code, phone and window. They are decoration, not
  containers of the application's own screens.
  """
  use Phoenix.Component
  use Gettext, backend: __APP_WEB_MODULE__.Gettext

  attr :url, :string, required: true
  slot :inner_block, required: true

  def mockup_browser(assigns) do
    ~H"""
    <div class="mockup-browser w-full border border-base-300 bg-base-100">
      <div class="mockup-browser-toolbar">
        <div class="input">{@url}</div>
      </div>
      <div class="border-t border-base-300 p-4">{render_slot(@inner_block)}</div>
    </div>
    """
  end

  # the default stays a literal in attr, which the reference of /design-system shows
  defp code_label("Código"), do: gettext("Código")
  defp code_label(label), do: label

  attr :label, :string, default: "Código"

  slot :line, required: true do
    attr :prefix, :string
  end

  def mockup_code(assigns) do
    ~H"""
    <div
      class="mockup-code w-full bg-neutral text-neutral-content"
      role="group"
      aria-label={code_label(@label)}
    >
      <pre :for={line <- @line} data-prefix={line[:prefix] || "$"}><code>{render_slot(line)}</code></pre>
    </div>
    """
  end

  slot :inner_block, required: true

  def mockup_phone(assigns) do
    ~H"""
    <div class="mockup-phone">
      <div class="mockup-phone-camera"></div>
      <div class="mockup-phone-display grid place-content-center bg-base-100 p-4">
        {render_slot(@inner_block)}
      </div>
    </div>
    """
  end

  slot :inner_block, required: true

  def mockup_window(assigns) do
    ~H"""
    <div class="mockup-window w-full border border-base-300 bg-base-100">
      <div class="border-t border-base-300 p-4">{render_slot(@inner_block)}</div>
    </div>
    """
  end
end
