defmodule __APP_WEB_MODULE__.UI.Brand do
  @moduledoc """
  The logo of the project: the file saved by `/design-system`, shown exactly as sent, or the
  Phoenix logo when there is none.
  """
  use Phoenix.Component
  use __APP_WEB_MODULE__, :verified_routes

  @images Path.expand("../../../../priv/static/images", __DIR__)
  @extensions ~w(svg png jpg webp)
  @file_name Enum.find_value(@extensions, fn extension ->
               name = "logo-projeto.#{extension}"
               File.exists?(Path.join(@images, name)) && name
             end)

  # compile again when a logo is added, replaced by another type or removed
  def __mix_recompile__? do
    Enum.find_value(@extensions, fn extension ->
      name = "logo-projeto.#{extension}"
      File.exists?(Path.join(@images, name)) && name
    end) != @file_name
  end

  attr :class, :any, default: "h-8", doc: "the height"
  attr :name, :string, default: "__APP_TITLE__"
  attr :src, :string, default: nil, doc: "only for /design-system to preview the file being sent"

  def logo(assigns) do
    file = @file_name || "phoenix-logo.svg"
    assigns = assign(assigns, src: assigns.src || ~p"/images/#{file}")

    ~H"""
    <%!-- the height attribute holds the size while the CSS is not applied: an SVG without a size
    of its own would fill the screen. The class wins over it --%>
    <img src={@src} alt={@name} height="32" class={["w-auto max-w-48 object-contain", @class]} />
    """
  end
end
