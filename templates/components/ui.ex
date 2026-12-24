defmodule __APP_WEB_MODULE__.UI do
  @moduledoc """
  The components of the design system, imported in every template along with
  `CoreComponents`. Each one has a file in `design/componentes/`, written by `/design-system`.
  """

  defmacro __using__(_) do
    quote do
      import __APP_WEB_MODULE__.UI.Actions
      import __APP_WEB_MODULE__.UI.Brand
      import __APP_WEB_MODULE__.UI.DataDisplay
      import __APP_WEB_MODULE__.UI.DataInput
      import __APP_WEB_MODULE__.UI.Feedback
      import __APP_WEB_MODULE__.UI.Layout
      import __APP_WEB_MODULE__.UI.Mockup
      import __APP_WEB_MODULE__.UI.Navigation
    end
  end
end
