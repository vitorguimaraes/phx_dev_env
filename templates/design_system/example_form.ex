defmodule __APP_WEB_MODULE__.DesignSystem.ExampleForm do
  @moduledoc """
  The form of the example with repeated rows. In an application with Ecto the changeset gives
  `<.inputs_for>` its rows and the errors of each one; the form of a plain map does neither, and
  the project may have no Ecto. This stands for the changeset, so the code of the screen is the
  one of an application.
  """

  @doc "The form of `params`, where `items` is the list of the rows, each a map of its fields."
  def new(params), do: %{Phoenix.Component.to_form(params, as: :order) | impl: __MODULE__}

  # what Phoenix.HTML.FormData asks of the implementation of a form
  def input_value(source, form, field),
    do: Phoenix.HTML.FormData.input_value(source, form, field)

  def input_validations(_source, _form, _field), do: []

  def to_form(_source, form, field, _options) do
    for {row, index} <- Enum.with_index(Map.fetch!(form.params, to_string(field))) do
      Phoenix.Component.to_form(row,
        as: "#{form.name}[#{field}][#{index}]",
        errors: row_errors(row)
      )
    end
  end

  @doc "What is wrong in a row. As in a changeset, it only shows on a field already used."
  def row_errors(row) do
    [
      product: row["product"] in [nil, ""] && {"escolha um produto", []},
      quantity: !positive?(row["quantity"]) && {"precisa ser maior que zero", []},
      price: !amount?(row["price"]) && {"escreva um valor, como 12,50", []}
    ]
    |> Enum.filter(fn {field, error} -> error && used?(row, to_string(field)) end)
  end

  defp positive?(value), do: match?({number, ""} when number > 0, Integer.parse(value || ""))

  # what the type `Money` of an application with Ecto reads: "1.234,56", "12" and "12.50"
  defp amount?(value),
    do: String.match?(value || "", ~r/\A((\d{1,3}(\.\d{3})+|\d+)(,\d{0,2})?|\d+\.\d{1,2})\z/)

  # LiveView sends "_unused_<field>" for the fields not touched yet
  defp used?(row, field),
    do: Map.has_key?(row, field) and not Map.has_key?(row, "_unused_" <> field)
end
