defmodule __APP_MODULE__.MoneyTest do
  use ExUnit.Case, async: true

  alias __APP_MODULE__.Money

  test "reads an amount typed as in Brazil" do
    for {typed, amount} <- [
          {"12,50", "12.50"},
          {"12,5", "12.50"},
          {"12,", "12.00"},
          {"12", "12.00"},
          {"1.234,56", "1234.56"},
          {"1234,56", "1234.56"},
          {"1.500", "1500.00"},
          {"12.50", "12.50"},
          {"R$ 1.234,56", "1234.56"},
          {" -0,50 ", "-0.50"}
        ] do
      assert Money.cast(typed) == {:ok, Decimal.new(amount)}, "#{typed} was not read"
    end
  end

  test "refuses what is not an amount" do
    for typed <- ["", "abc", "12,505", "1,234.56", "12.34,00", "1e3", "NaN", ",50", "12,50,00"] do
      assert Money.cast(typed) == :error, "#{typed} was read"
    end
  end

  test "rounds a computed amount to the cent" do
    assert Money.cast(Decimal.new("10.005")) == {:ok, Decimal.new("10.01")}
    assert Money.cast(0.1 + 0.2) == {:ok, Decimal.new("0.30")}
    assert Money.cast(7) == {:ok, Decimal.new("7.00")}
  end

  test "writes an amount as in Brazil" do
    assert Money.format(Decimal.new("1234567.8")) == "R$ 1.234.567,80"
    assert Money.format(Decimal.new("-1234")) == "-R$ 1.234,00"
    assert Money.format(Decimal.new("0")) == "R$ 0,00"
    assert Money.format(-0.001) == "R$ 0,00"
    assert Money.format(Decimal.new("1E+3")) == "R$ 1.000,00"
    assert Money.format(nil) == nil
  end

  test "fills the input with the amount, and keeps what is still being typed" do
    assert Money.input_value(Decimal.new("1234.5")) == "1.234,50"
    assert Money.input_value("12,5a") == "12,5a"
    assert Money.input_value(nil) == nil
  end

  test "in a changeset" do
    change = fn data, price ->
      Ecto.Changeset.cast({data, %{price: Money}}, %{"price" => price}, [:price])
    end

    changeset = change.(%{price: nil}, "1.234,56")
    assert changeset.changes == %{price: Decimal.new("1234.56")}
    assert Ecto.Changeset.validate_number(changeset, :price, greater_than: 2000).errors != []

    # the same amount with other places is not a change
    assert change.(%{price: Decimal.new("12.5")}, "12,50").changes == %{}
    assert change.(%{price: nil}, "").changes == %{}
    assert [price: {"is invalid", _}] = change.(%{price: nil}, "doze").errors
  end
end
