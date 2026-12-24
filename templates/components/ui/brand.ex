defmodule __APP_WEB_MODULE__.UI.Brand do
  @moduledoc """
  The logo of the project: the file saved by `/design-system`, shown exactly as sent, or the
  project's name when there is none.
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

  attr :class, :any, default: "h-8 w-auto max-w-48"
  attr :name, :string, default: "__APP_TITLE__"

  def logo(assigns) do
    assigns = assign(assigns, file: @file_name)

    ~H"""
    <img :if={@file} src={~p"/images/#{@file}"} alt={@name} class={["object-contain", @class]} />
    <span :if={!@file} class="font-display text-lg font-bold">{@name}</span>
    """
  end
end
