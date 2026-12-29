defmodule __APP_WEB_MODULE__.DesignSystem.Logo do
  @moduledoc """
  The optional logo of the project. The file is stored exactly as sent: it is never changed or
  converted (its colors are only read in the browser, see `DesignSystem.LogoColors`). It waits in `tmp/design_system/logo/` until "Salvar" copies it
  to `priv/static/images/logo-projeto.<ext>`.
  """

  @extensions ~w(svg png jpg webp)
  @max_bytes 2_000_000

  def extensions, do: @extensions
  def max_bytes, do: @max_bytes
  def file_name(%{ext: ext}) when ext in @extensions, do: "logo-projeto.#{ext}"

  def staging_dir(root), do: Path.join(root, "tmp/design_system/logo")
  def saved_dir(root), do: Path.join(root, "priv/static/images")

  @doc """
  Keeps an uploaded logo and returns `{:ok, %{ext: ext, digest: sha256}}`.
  """
  # the name is built from the content's type, in a fixed folder
  # sobelow_skip ["Traversal.FileModule"]
  def store(root, source) do
    content = File.read!(source)

    with {:ok, ext} <- check(content) do
      logo = %{ext: ext, digest: digest(content)}
      File.mkdir_p!(staging_dir(root))
      File.write!(Path.join(staging_dir(root), "#{logo.digest}.#{ext}"), content)
      {:ok, logo}
    end
  end

  @doc """
  The type of a logo by its content, or why it is refused.
  """
  def check(content) when byte_size(content) > @max_bytes,
    do: {:error, "O logo passa de 2 MB."}

  def check(<<0x89, "PNG\r\n", 0x1A, "\n", _::binary>>), do: {:ok, "png"}
  def check(<<0xFF, 0xD8, 0xFF, _::binary>>), do: {:ok, "jpg"}
  def check(<<"RIFF", _::binary-size(4), "WEBP", _::binary>>), do: {:ok, "webp"}

  def check(content) do
    cond do
      not svg?(content) ->
        {:error, "Envie o logo em SVG, PNG, JPG ou WebP."}

      scripted?(content) ->
        {:error, "O SVG contém script e foi recusado. Remova o script fora da aplicação."}

      true ->
        {:ok, "svg"}
    end
  end

  @doc """
  The path of the logo's file, staged or saved, or `nil`.
  """
  def locate(_root, nil), do: nil

  def locate(root, %{ext: ext, digest: digest} = logo) when ext in @extensions do
    staged = Path.join(staging_dir(root), "#{digest}.#{ext}")
    saved = Path.join(saved_dir(root), file_name(logo))

    cond do
      not (digest =~ ~r/\A[0-9a-f]{64}\z/) -> nil
      File.regular?(staged) -> staged
      File.regular?(saved) and digest(File.read!(saved)) == digest -> saved
      true -> nil
    end
  end

  def locate(_root, _logo), do: nil

  def digest(content), do: :sha256 |> :crypto.hash(content) |> Base.encode16(case: :lower)

  defp svg?(content) do
    String.valid?(content) and
      content =~
        ~r/\A(\xEF\xBB\xBF)?\s*(<\?xml[^>]*>\s*)?(<!--.*?-->\s*|<!DOCTYPE[^>\[]*>\s*)*<svg[\s\/>]/su
  end

  # anything that could run when the file is opened on its own
  defp scripted?(content) do
    text = content |> decode_entities() |> String.downcase()

    String.contains?(text, ["<script", ":script", "<!entity", "<foreignobject", "<iframe"]) or
      text =~ ~r/[\s\/"']on[a-z]+\s*=/ or
      text =~ ~r/j\s*a\s*v\s*a\s*s\s*c\s*r\s*i\s*p\s*t\s*:/
  end

  defp decode_entities(content),
    do: Regex.replace(~r/&#(x?)([0-9a-fA-F]+);/, content, &decode_entity/3)

  defp decode_entity(whole, hex, digits) do
    case Integer.parse(digits, if(hex == "", do: 10, else: 16)) do
      {code, ""} when code in 9..126 -> <<code>>
      _ -> whole
    end
  end
end
