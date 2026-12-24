defmodule __APP_WEB_MODULE__.DesignSystem.History do
  @moduledoc """
  Undo and redo of the design system being edited. Changes of the same control made in
  sequence, such as a slider being dragged, count as one.
  """
  defstruct past: [], future: [], key: nil, at: 0

  @limit 100
  @window 1_000

  @doc """
  Records that `previous` was replaced by a change of `key`.
  """
  def push(%__MODULE__{} = history, previous, key, now \\ System.monotonic_time(:millisecond)) do
    past =
      if key != nil and key == history.key and now - history.at < @window,
        do: history.past,
        else: Enum.take([previous | history.past], @limit)

    %{history | past: past, future: [], key: key, at: now}
  end

  def undo(%{past: []} = history, current), do: {current, history}

  def undo(%{past: [previous | past]} = history, current),
    do: {previous, %{history | past: past, future: [current | history.future], key: nil}}

  def redo(%{future: []} = history, current), do: {current, history}

  def redo(%{future: [next | future]} = history, current),
    do: {next, %{history | past: [current | history.past], future: future, key: nil}}
end
