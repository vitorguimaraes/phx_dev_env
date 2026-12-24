defmodule __APP_WEB_MODULE__.DesignSystem.FileController do
  @moduledoc """
  Serves to the preview the fonts and the logo that are not saved yet. The headers keep an
  uploaded file from running anything when opened on its own.
  """
  use __APP_WEB_MODULE__, :controller

  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Logo
  alias __APP_WEB_MODULE__.DesignSystem.Model

  @types %{
    ".woff2" => "font/woff2",
    ".woff" => "font/woff",
    ".ttf" => "font/ttf",
    ".otf" => "font/otf",
    ".svg" => "image/svg+xml",
    ".png" => "image/png",
    ".jpg" => "image/jpeg",
    ".webp" => "image/webp"
  }

  def font(conn, %{"name" => name}), do: deliver(conn, Fonts.locate(Model.root(), name))

  def logo(conn, %{"name" => name}) do
    case String.split(name, ".") do
      [digest, ext] ->
        deliver(conn, Logo.locate(Model.root(), %{ext: ext, digest: digest}))

      _ ->
        deliver(conn, nil)
    end
  end

  defp deliver(conn, nil), do: send_resp(conn, 404, "")

  # the path comes from Fonts.locate/2 or Logo.locate/2, which only accept their own names
  # sobelow_skip ["Traversal.SendFile", "XSS.SendResp", "XSS.ContentType"]
  defp deliver(conn, path) do
    conn
    |> put_resp_header("content-type", Map.fetch!(@types, Path.extname(path)))
    |> put_resp_header(
      "content-security-policy",
      "default-src 'none'; style-src 'unsafe-inline'; sandbox"
    )
    |> put_resp_header("x-content-type-options", "nosniff")
    |> put_resp_header("cache-control", "no-store")
    |> send_file(200, path)
  end
end
