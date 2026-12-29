defmodule __APP_MODULE__.Money do
  @moduledoc """
  An amount in reais, typed and shown as in Brazil. The value is a `Decimal` with two places.

  In the schema, with `add :price, :decimal` in the migration:

      field :price, __APP_MODULE__.Money

  In the form, a text input, which keeps the comma:

      <.input
        field={@form[:price]}
        value={__APP_MODULE__.Money.input_value(@form[:price].value)}
        label="Preço (R$)"
        inputmode="decimal"
      />

  On the screen, `{__APP_MODULE__.Money.format(@product.price)}` writes "R$ 1.234,56".
  """

  use Ecto.Type

  # "1.234,56", "1234,5", "12," and "12"
  @comma ~r/\A-?(\d{1,3}(\.\d{3})+|\d+)(,\d{0,2})?\z/
  # "12.50", as a number input or an API sends: "1.500" is not one, but a thousand and a half
  @dot ~r/\A-?\d+\.\d{1,2}\z/

  @doc "The amount of a text typed as in Brazil, or `:error`."
  def parse(text) when is_binary(text) do
    text = String.replace(text, ~r/R\$|\s/u, "")

    cond do
      Regex.match?(@comma, text) ->
        digits = text |> String.replace(".", "") |> String.replace(",", ".")
        {:ok, digits |> String.trim_trailing(".") |> Decimal.new() |> Decimal.round(2)}

      Regex.match?(@dot, text) ->
        {:ok, text |> Decimal.new() |> Decimal.round(2)}

      true ->
        :error
    end
  end

  @doc ~S(The amount on the screen: "R$ 1.234,56". `nil` stays `nil`, and shows nothing.)
  def format(nil), do: nil

  def format(amount) do
    case number(amount) do
      "-" <> digits -> "-R$ " <> digits
      digits -> "R$ " <> digits
    end
  end

  @doc """
  The value of the input of a form: "1.234,56" for an amount, and what was typed, as it is, when it
  is not one yet.
  """
  def input_value(nil), do: nil
  def input_value(text) when is_binary(text), do: text
  def input_value(amount), do: number(amount)

  # "-1.234,56"
  defp number(amount) do
    {:ok, amount} = cast(amount)
    [integer, cents] = amount |> Decimal.abs() |> Decimal.to_string(:normal) |> String.split(".")
    sign = if Decimal.compare(amount, 0) == :lt, do: "-", else: ""
    grouped = String.replace(integer, ~r/\B(?=(\d{3})+\z)/, ".")
    "#{sign}#{grouped},#{cents}"
  end

  @impl true
  def type, do: :decimal

  # a computed amount (a percentage, a float) is rounded to the cent
  @impl true
  def cast(%Decimal{} = amount), do: {:ok, Decimal.round(amount, 2)}
  def cast(amount) when is_integer(amount), do: cast(Decimal.new(amount))
  def cast(amount) when is_float(amount), do: cast(Decimal.from_float(amount))
  def cast(text) when is_binary(text), do: parse(text)
  def cast(_), do: :error

  @impl true
  def load(%Decimal{} = amount), do: {:ok, amount}
  def load(_), do: :error

  @impl true
  def dump(%Decimal{} = amount), do: cast(amount)
  def dump(_), do: :error

  # without this, "12.5" in the database and "12,50" in the form would be a change
  @impl true
  def equal?(%Decimal{} = a, %Decimal{} = b), do: Decimal.equal?(a, b)
  def equal?(a, b), do: a == b
end
