defmodule __APP_WEB_MODULE__.DesignSystem.ComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component, only: [sigil_H: 2]
  import Phoenix.LiveViewTest
  import __APP_WEB_MODULE__.CoreComponents, only: [button: 1, input: 1, table: 1]
  import __APP_WEB_MODULE__.UI.Actions, only: [bulk_actions: 1, dropdown: 1, push_hide_modal: 2]
  import __APP_WEB_MODULE__.UI.Brand, only: [logo: 1]
  import __APP_WEB_MODULE__.UI.DataDisplay, only: [badge: 1, status_badge: 1]
  import __APP_WEB_MODULE__.UI.DataInput,
    only: [
      brasilia_today: 1,
      calendar: 1,
      filter: 1,
      radio_group: 1,
      range: 1,
      toggle: 1,
      upload: 1
    ]
  import __APP_WEB_MODULE__.UI.Feedback, only: [alert: 1, error_summary: 1, loading: 1]
  import __APP_WEB_MODULE__.UI.Navigation, only: [tabs: 1, text_link: 1]

  alias __APP_WEB_MODULE__.DesignSystem.Catalog
  alias __APP_WEB_MODULE__.DesignSystem.Gallery
  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.Screens

  # the components of daisyUI 5.5.20; review this list when the version in mix.exs changes
  @daisyui ~w(alert avatar badge breadcrumbs button calendar card carousel chat checkbox
              collapse countdown diff divider dock drawer dropdown fab fieldset fileinput filter
              footer hero hover3d hovergallery indicator input kbd label link list loading mask
              menu mockup modal navbar progress radialprogress radio range rating select skeleton
              stack stat status steps swap tab table textarea textrotate timeline toast toggle
              tooltip validator)

  @component_modules [Phoenix.Component, __APP_WEB_MODULE__.CoreComponents] ++
                       for(
                         name <-
                           ~w(Actions Brand DataDisplay DataInput Feedback Layout Mockup Navigation),
                         do: Module.concat(__APP_WEB_MODULE__.UI, name)
                       )

  @color_outside_theme ~r/^([a-z0-9-]+:)*(text|bg|border|ring|fill|stroke|outline|from|to)-(white|black|\[(#|rgb|hsl|oklch)|(red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose|slate|gray|zinc|neutral|stone)-\d)/

  @date ~D[2026-10-14]

  defp demo_assigns, do: [month: @date, selected_date: @date, page: 2, upload: upload_config()]

  # what allow_upload/3 gives a LiveView in @uploads.file
  defp upload_config do
    %Phoenix.LiveView.Socket{}
    |> Phoenix.LiveView.allow_upload(:file, accept: ~w(.pdf))
    |> then(& &1.assigns.uploads.file)
  end

  @people [%{id: 1, name: "Ana", total: "R$ 1,00"}, %{id: 2, name: "Caio", total: "R$ 2,00"}]

  test "the catalog covers every daisyUI component, without repeating one" do
    ids = Enum.map(Catalog.all(), & &1.id)

    assert @daisyui -- ids == []
    assert ids == Enum.uniq(ids)
    assert Enum.all?(Catalog.all(), &List.keymember?(Catalog.groups(), &1.group, 0))
  end

  test "every component exists and every screen pattern names components of the catalog" do
    for component <- Catalog.all(), function <- component.functions do
      assert function_exported?(Code.ensure_loaded!(component.module), function, 1),
             "#{component.id}: #{inspect(component.module)}.#{function}/1"
    end

    ids = Enum.map(Catalog.all(), & &1.id)

    for pattern <- Patterns.all() do
      assert pattern.components -- ids == [], "#{pattern.id}"
    end
  end

  test "every example of the catalog compiles without warnings and renders" do
    for {component, index} <- Enum.with_index(Catalog.all()) do
      module = "#{inspect(__MODULE__)}.Example#{index}"

      code = """
      defmodule #{module} do
        use __APP_WEB_MODULE__, :html

        def example(assigns) do
          ~H\"""
          #{String.replace(String.trim(component.example), "\n", "\n    ")}
          \"""
        end
      end
      """

      {[{compiled, _}], diagnostics} =
        Code.with_diagnostics(fn -> Code.compile_string(code) end)

      assert diagnostics == [], "#{component.id}: #{inspect(diagnostics)}"

      assigns = [
        rows: [%{name: "Ana", status: "Pago", total: "R$ 1,00"}],
        form: Phoenix.Component.to_form(%{}, as: "example"),
        today: @date,
        submitted?: true,
        flash: %{},
        selected: ["1"],
        uploads: %{receipt: upload_config()}
      ]

      assert render_component(&compiled.example/1, assigns) =~ "<", component.id
    end
  end

  defp summary(errors, fields, action) do
    form = Phoenix.Component.to_form(%{}, as: :customer, errors: errors)
    assigns = %{form: form, fields: fields, action: action}

    ~H"""
    <.error_summary form={@form} fields={@fields} action={@action} />
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("[data-error-summary]")
    |> LazyHTML.text()
    |> String.split()
    |> Enum.join(" ")
  end

  test "the summary of errors counts and names the fields of the screen, in their order" do
    fields = [name: "Nome", email: "E-mail", tax_id: "CPF"]
    message = {"inválido", []}

    # two errors in one field count once, and a field that is not on the screen is left out
    errors = [tax_id: message, email: message, email: message, other: message]
    two = summary(errors, fields, "save")
    assert two =~ "Corrija 2 campos para salvar"
    assert two =~ "E-mail e CPF precisam de atenção."

    three = summary([name: message, email: message, tax_id: message], fields, "save")
    assert three =~ "Corrija 3 campos para salvar"
    assert three =~ "Nome, e-mail e CPF precisam de atenção."

    one = summary([tax_id: message], fields, "continue")
    assert one =~ "Corrija 1 campo para continuar"
    assert one =~ "CPF precisa de atenção."

    assert summary([other: message], fields, "save") == ""
    assert summary([], fields, "save") == ""
  end

  # an alert that also takes the focus is said twice by the screen reader
  test "the summary of errors is a group named after its texts, not an alert" do
    errors = [name: {"inválido", []}]
    form = Phoenix.Component.to_form(%{}, as: :customer, errors: errors)
    assigns = %{form: form}

    html =
      ~H"""
      <.error_summary form={@form} fields={[name: "Nome"]} />
      """
      |> rendered_to_string()
      |> LazyHTML.from_fragment()

    assert Enum.empty?(LazyHTML.query(html, "[role=alert], [aria-live]"))

    group = LazyHTML.query(html, "[data-error-summary][role=group][tabindex]")
    [ids] = LazyHTML.attribute(group, "aria-labelledby")

    assert for(id <- String.split(ids), do: LazyHTML.text(LazyHTML.query(html, "##{id}"))) ==
             ["Corrija 1 campo para salvar", "Nome precisa de atenção."]
  end

  test "the screens with errors at the top count them with the summary" do
    form = render_component(&Screens.screen/1, id: "formulario", variant: nil)
    assert form =~ "Corrija 2 campos para salvar"
    assert form =~ "Nome e e-mail precisam de atenção."

    step = render_component(&Screens.screen/1, id: "etapas", variant: "erro")
    assert step =~ "Corrija 1 campo para continuar"
    assert step =~ "CEP precisa de atenção."
  end

  test "every component has a demo" do
    for component <- Catalog.all() do
      html = render_component(&Gallery.demo/1, [{:id, component.id} | demo_assigns()])
      assert html =~ "<", component.id
    end
  end

  # soft, outline and dash of daisyUI paint the text with the color, and a theme may not have it
  # readable: the default variants must be readable with any theme
  test "the default components do not depend on a color being readable as text" do
    assigns = %{}

    alert =
      rendered_to_string(~H"""
      <.alert kind="warning">Estoque baixo.</.alert>
      """)

    assert alert =~ "alert-soft text-base-content"
    assert alert =~ "text-warning"

    button =
      rendered_to_string(~H"""
      <.button>Cancelar</.button>
      """)

    refute button =~ "btn-primary"

    neutral =
      rendered_to_string(~H"""
      <.badge color="neutral" variant="soft">Rascunho</.badge>
      <.text_link color="neutral" navigate="/">Ajuda</.text_link>
      """)

    refute neutral =~ "badge-neutral"
    refute neutral =~ "link-neutral"
  end

  test "a status badge has the color and the icon of its kind, solid" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.status_badge kind="warning">Aguardando</.status_badge>
      """)

    assert html =~ "badge-warning"
    assert html =~ "lucide-clock"
    assert html =~ "Aguardando"
    refute html =~ "badge-soft"
  end

  test "a table has a frame, numbers on the right and the column labels on narrow screens" do
    assigns = %{rows: @people}

    html =
      rendered_to_string(~H"""
      <.table id="people" rows={@rows}>
        <:col :let={person} label="Nome">{person.name}</:col>
        <:col :let={person} label="Total" numeric>{person.total}</:col>
      </.table>
      """)

    document = LazyHTML.from_fragment(html)

    assert html =~ "overflow-x-auto"
    assert Enum.count(LazyHTML.query(document, "td.text-right.tabular-nums")) == 2
    assert Enum.count(LazyHTML.query(document, "td span[aria-hidden=true]")) == 4
    assert Enum.count(LazyHTML.query(document, "tbody tr[role=row] td[role=cell]")) == 4
    refute html =~ "checkbox"
  end

  test "a table shows its empty slot while a list has no row, and leaves a stream to the CSS" do
    stream = Phoenix.LiveView.LiveStream.new(:people, "0", [], [])
    assigns = %{none: [], some: @people, stream: stream}

    html =
      rendered_to_string(~H"""
      <.table id="none" rows={@none}>
        <:col :let={person} label="Nome">{person.name}</:col>
        <:empty>Ninguém na lista</:empty>
      </.table>
      <.table id="some" rows={@some}>
        <:col :let={person} label="Nome">{person.name}</:col>
        <:empty>Ninguém na seleção</:empty>
      </.table>
      <.table id="stream" rows={@stream}>
        <:col :let={{_id, person}} label="Nome">{person.name}</:col>
        <:empty>Ninguém no stream</:empty>
      </.table>
      """)

    document = LazyHTML.from_fragment(html)

    assert Enum.count(LazyHTML.query(document, "table.peer + div")) == 2
    assert html =~ "Ninguém na lista"
    assert html =~ "Ninguém no stream"
    refute html =~ "Ninguém na seleção"
  end

  test "a table with selected has a checkbox for each row and one for all" do
    assigns = %{rows: @people}
    render = fn selected -> render_selection(Map.put(assigns, :selected, selected)) end

    some = render.([2])
    assert Enum.count(LazyHTML.query(some, "tbody input[type=checkbox]")) == 2
    assert Enum.count(LazyHTML.query(some, "tbody input[checked][phx-value-id='2']")) == 1
    assert Enum.empty?(LazyHTML.query(some, "thead input[checked]"))

    all = render.(["1", "2"])
    assert Enum.count(LazyHTML.query(all, "thead input[checked]")) == 1
  end

  defp render_selection(assigns) do
    ~H"""
    <.table id="people" rows={@rows} selected={@selected}>
      <:col :let={person} label="Nome">{person.name}</:col>
    </.table>
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
  end

  test "a table names the rows of a list by the id of the item" do
    assigns = %{}
    ids = fn rows -> row_ids(Map.put(assigns, :rows, rows)) end

    assert ids.([%{id: 1}, %{id: "b"}]) == ["people-row-1", "people-row-b"]

    # none rather than a repeated one
    assert ids.([%{id: 1}, %{id: 1}]) == []
    assert ids.([%{id: 1}, %{id: nil}]) == []
    assert ids.(["Ana"]) == []
  end

  defp row_ids(assigns) do
    ~H"""
    <.table id="people" rows={@rows}>
      <:col label="Nome">Ana</:col>
    </.table>
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("tbody tr")
    |> LazyHTML.attribute("id")
  end

  test "a table refuses selection on a stream" do
    assigns = %{rows: %Phoenix.LiveView.LiveStream{}}

    assert_raise ArgumentError, ~r/not a stream/, fn ->
      rendered_to_string(~H"""
      <.table id="people" rows={@rows} selected={[]}>
        <:col label="Nome">Ana</:col>
      </.table>
      """)
    end
  end

  test "bulk actions show only with something selected" do
    assigns = %{}

    empty =
      rendered_to_string(~H"""
      <.bulk_actions count={0}><.button>Exportar</.button></.bulk_actions>
      """)

    refute empty =~ "Exportar"
    refute empty =~ "Limpar seleção"

    two =
      rendered_to_string(~H"""
      <.bulk_actions count={2}><.button>Exportar</.button></.bulk_actions>
      """)

    assert two =~ "2 itens selecionados"
    assert two =~ "Exportar"
    assert two =~ ~s(phx-click="clear-selection")
  end

  # Orca does not speak text written straight into a role="status"
  test "the notices of the components are live regions without a role" do
    assigns = %{}

    for html <- [
          ~H|<.loading />|,
          ~H|<.bulk_actions count={2}><.button>Exportar</.button></.bulk_actions>|,
          ~H|<.alert kind="info">Loja fechada.</.alert>|,
          ~H|<.alert kind="success">Pedido salvo.</.alert>|
        ] do
      document = html |> rendered_to_string() |> LazyHTML.from_fragment()
      assert Enum.count(LazyHTML.query(document, "[aria-live=polite]:not([role])")) == 1
      assert Enum.empty?(LazyHTML.query(document, "[role=status]"))
    end
  end

  test "a dropdown item is an action or a link, and a danger one is set apart" do
    assigns = %{}

    document =
      rendered_to_string(~H"""
      <.dropdown id="actions" label="Ações">
        <:item on_click="duplicate">Duplicar</:item>
        <:item navigate="/">Abrir</:item>
        <:item on_click="delete" danger>Excluir</:item>
      </.dropdown>
      """)
      |> LazyHTML.from_fragment()

    assert Enum.count(LazyHTML.query(document, "li button[type=button][phx-click]")) == 2
    assert Enum.count(LazyHTML.query(document, "li a[href='/']")) == 1
    assert Enum.count(LazyHTML.query(document, "li.border-t button.text-error")) == 1
  end

  # daisyUI fades them to half of the text color, too light to read
  test "an inactive tab has a text color of its own" do
    assigns = %{}

    document =
      ~H"""
      <.tabs label="Conta">
        <:tab patch="/a" active>Perfil</:tab>
        <:tab patch="/b">Segurança</:tab>
      </.tabs>
      """
      |> rendered_to_string()
      |> LazyHTML.from_fragment()

    assert [class] = document |> LazyHTML.query("a[href='/b']") |> LazyHTML.attribute("class")
    assert class =~ "text-base-content/70"
    assert [class] = document |> LazyHTML.query("a[href='/a']") |> LazyHTML.attribute("class")
    refute class =~ "text-base-content/70"
  end

  # daisyUI collapses the reset without a choice, and it kept the focus of the keyboard
  test "the reset of a filter never has a focus that cannot be seen" do
    assigns = %{}

    assert [class] =
             ~H|<.filter name="status" label="Status" options={["Pagos"]} />|
             |> rendered_to_string()
             |> LazyHTML.from_fragment()
             |> LazyHTML.query("input.filter-reset")
             |> LazyHTML.attribute("class")

    assert class =~ "[.filter:not(:has(:checked))_&]:not-focus:invisible"

    for shown <- ~w(w-auto scale-100 opacity-100) do
      assert class =~ "focus-visible:#{shown}"
    end
  end

  test "a danger modal sets apart what it is about and closes before it concludes" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <__APP_WEB_MODULE__.UI.Actions.modal
        id="remove"
        variant="danger"
        title="Remover?"
        subject="Loja Aurora"
        close_label="Voltar"
      >
        Não dá para desfazer.
        <:actions><button>Remover</button></:actions>
      </__APP_WEB_MODULE__.UI.Actions.modal>
      """)

    assert html =~ "lucide-triangle-alert"
    assert html =~ ~s(aria-describedby="remove-subject")
    assert html =~ ~s(id="remove-subject")
    assert :binary.match(html, "Voltar") < :binary.match(html, ">Remover</button>")
  end

  test "the LiveView can close a modal" do
    socket = push_hide_modal(%Phoenix.LiveView.Socket{}, "edit-order")

    assert inspect(socket.private) =~ "ui:hide-modal"
    assert inspect(socket.private) =~ "edit-order"
  end

  # the initials alone do not tell Monday from Friday
  test "the calendar says the whole name of each day of the week" do
    assigns = %{month: @date}

    headers =
      ~H"<.calendar month={@month} />"
      |> rendered_to_string()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("th[scope=col]")

    assert headers |> LazyHTML.query(".sr-only") |> Enum.map(&LazyHTML.text/1) ==
             ~w(domingo segunda-feira terça-feira quarta-feira quinta-feira sexta-feira sábado)

    assert headers |> LazyHTML.query("[aria-hidden=true]") |> Enum.map(&LazyHTML.text/1) ==
             ~w(D S T Q Q S S)
  end

  # Tab goes from day to day, and the number alone says neither the month nor the weekday
  test "each day of the calendar is named by its whole date" do
    assigns = %{month: @date}

    days =
      ~H"<.calendar month={@month} />"
      |> rendered_to_string()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("button[aria-pressed]")

    names = LazyHTML.attribute(days, "aria-label")

    assert length(names) == 31
    assert hd(names) == "quinta-feira, 1 de outubro de 2026"
    assert List.last(names) == "sábado, 31 de outubro de 2026"

    # the number on the button is in its name, so saying it still reaches the button
    for {name, number} <- Enum.zip(names, Enum.map(days, &LazyHTML.text/1)) do
      assert name =~ ", #{String.trim(number)} de "
    end
  end

  # these labels are not the .label of daisyUI, which theme.css lets wrap
  test "the labels of the radio group, of the toggle and of the range wrap anywhere" do
    assigns = %{}

    for html <- [
          ~H|<.radio_group name="r" legend="Cliente" options={[{"Ana", 1}]} />|,
          ~H|<.toggle name="t" label="Ativo" />|,
          ~H|<.range name="p" label="Preço máximo" value={50} />|
        ] do
      labels = html |> rendered_to_string() |> LazyHTML.from_fragment() |> LazyHTML.query("label")
      assert [classes] = LazyHTML.attribute(labels, "class")
      assert classes =~ "wrap-anywhere"
    end
  end

  # the days are one stop of Tab, and calendar_keys.js moves between them
  test "Tab reaches the selected day of the calendar, or else the first one" do
    assigns = %{month: @date, selected: ~D[2026-10-20], elsewhere: ~D[2026-11-20]}

    stops = fn html ->
      html
      |> rendered_to_string()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("button[aria-pressed][tabindex='0']")
      |> LazyHTML.attribute("phx-value-date")
    end

    assert stops.(~H"<.calendar month={@month} selected={@selected} />") == ["2026-10-20"]
    assert stops.(~H"<.calendar month={@month} selected={@elsewhere} />") == ["2026-10-01"]
    assert stops.(~H"<.calendar month={@month} />") == ["2026-10-01"]
  end

  # from 21h to midnight in Brasília, the UTC date is already the next day
  test "today, for the calendar, is the date in Brasília" do
    assert brasilia_today(~U[2026-10-01 23:59:59Z]) == ~D[2026-10-01]
    assert brasilia_today(~U[2026-10-02 00:00:00Z]) == ~D[2026-10-01]
    assert brasilia_today(~U[2026-10-02 02:59:59Z]) == ~D[2026-10-01]
    assert brasilia_today(~U[2026-10-02 03:00:00Z]) == ~D[2026-10-02]
  end

  test "an upload has the drop area around the file input" do
    assigns = %{upload: upload_config()}

    document =
      rendered_to_string(~H"""
      <.upload upload={@upload} label="Comprovante" hint="PDF até 2 MB" />
      """)
      |> LazyHTML.from_fragment()

    assert Enum.count(LazyHTML.query(document, "label[phx-drop-target] input[type=file]")) == 1
    assert LazyHTML.text(document) =~ "PDF até 2 MB"
  end

  defp choices(params, errors) do
    assigns = %{form: Phoenix.Component.to_form(params, as: :order, errors: errors)}

    ~H"""
    <.radio_group field={@form[:plan]} legend="Plano" options={[{"Mensal", 1}, {"Anual", 2}]} />
    <.toggle field={@form[:news]} label="Novidades" />
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
  end

  test "a radio group and a toggle of a form show the error below, once the field was used" do
    errors = [plan: {"escolha um plano", []}, news: {"precisa ser aceito", []}]
    shown = fn params -> params |> choices(errors) |> LazyHTML.query("p.text-error") end

    # submitted: the fields are in the params, the group with nothing chosen included
    sent = shown.(%{"plan" => "", "news" => "false"})
    assert Enum.count(sent) == 2
    assert Enum.count(LazyHTML.query(sent, "span.lucide-circle-alert.shrink-0")) == 2
    assert LazyHTML.text(sent) =~ "escolha um plano"
    assert LazyHTML.text(sent) =~ "precisa ser aceito"

    assert Enum.empty?(shown.(%{}))
    untouched = %{"plan" => "", "_unused_plan" => "", "news" => "false", "_unused_news" => ""}
    assert Enum.empty?(shown.(untouched))
  end

  test "a radio group sends its name even with nothing chosen, and takes the value of the form" do
    none = choices(%{}, [])
    assert Enum.count(LazyHTML.query(none, "input[type=hidden][name='order[plan]'][value='']")) == 1
    assert Enum.count(LazyHTML.query(none, "input[type=radio][name='order[plan]']")) == 2
    assert Enum.empty?(LazyHTML.query(none, "input[type=radio][checked]"))

    # the params have text, and the value of an option may be a number
    chosen = choices(%{"plan" => "2"}, [])

    assert chosen |> LazyHTML.query("input[type=radio][checked]") |> LazyHTML.attribute("value") ==
             ["2"]
  end

  test "a disabled radio group is disabled as a whole, its empty value included" do
    assigns = %{options: [{"Mensal", "month"}, {"Anual", "year"}]}

    disabled =
      ~H|<.radio_group name="plan" legend="Plano" options={@options} disabled />|
      |> rendered_to_string()
      |> LazyHTML.from_fragment()

    assert Enum.count(LazyHTML.query(disabled, "fieldset[disabled] input[type=hidden]")) == 1
    assert Enum.count(LazyHTML.query(disabled, "fieldset[disabled] input[type=radio]")) == 2

    enabled =
      ~H|<.radio_group name="plan" legend="Plano" options={@options} />|
      |> rendered_to_string()
      |> LazyHTML.from_fragment()

    assert Enum.empty?(LazyHTML.query(enabled, "[disabled]"))
  end

  test "a button of a form can be one that does not submit it" do
    assigns = %{}

    assert rendered_to_string(~H|<.button type="button">Adicionar</.button>|) =~ ~s(type="button")
  end

  test "the logo previews another file only when asked to" do
    assigns = %{}

    assert rendered_to_string(~H"<.logo />") =~ "/images/"
    assert rendered_to_string(~H|<.logo src="/novo.png" />|) =~ ~s(src="/novo.png")
  end

  # the AI copies these screens: what one gets wrong spreads to the application
  test "the code of the screens has no HTML, class or color that belongs to a component" do
    for {id, variant} <- screens() do
      source = Screens.source(id, variant)
      name = "#{id} #{variant}"

      refute source =~ ~r/<(button|input|select|textarea|table|form)\b/, name
      refute source =~ "src={@logo}", name
      refute source =~ "style=", name
      # the styles that paint text with a color and the variants kept out of the app
      refute source =~
               ~r/variant="(secondary|accent|neutral|info|success|warning|outline|link|soft)"/,
             name

      for class <- classes(source) do
        refute class =~ ~r/^([a-z0-9-]+:)*(btn|badge|card)(-|$)/, "#{name}: #{class}"
        refute class =~ @color_outside_theme, "#{name}: #{class}"
      end
    end
  end

  test "every form of the screens leaves the validation to the server" do
    for {id, variant} <- screens(),
        [form] <- Regex.scan(~r/<\.form\b[^>]*>/, Screens.source(id, variant)) do
      assert form =~ "novalidate", "#{id} #{variant}"
    end
  end

  test "the code of the screens uses only components the app has" do
    for {id, variant} <- screens(),
        [_, component] <- Regex.scan(~r/<\.([a-z0-9_]+)/, Screens.source(id, variant)) do
      assert Enum.any?(@component_modules, fn module ->
               function_exported?(Code.ensure_loaded!(module), String.to_atom(component), 1)
             end),
             "#{id} #{variant}: <.#{component}>"
    end
  end

  test "every screen renders" do
    for {id, variant} <- screens() do
      assert render_component(&Screens.screen/1, id: id, variant: variant, page: 1) =~ "<", id
    end
  end

  defp screens do
    for pattern <- Patterns.all(),
        variant <- [nil | Enum.map(pattern.variants, & &1.id)],
        do: {pattern.id, variant}
  end

  # the words of every class attribute, those of an expression included
  defp classes(source) do
    ~r/class=(?:"([^"]*)"|\{([^}]*)\})/
    |> Regex.scan(source, capture: :all_but_first)
    |> Enum.flat_map(&String.split(Enum.join(&1, " "), [" ", "\"", "\n"], trim: true))
  end

  test "the message of an error is tied to its field" do
    assigns = %{errors: ["can't be blank", "is too short"]}

    html =
      rendered_to_string(~H"""
      <.input type="text" id="a" name="a" value="" errors={@errors} aria-describedby="hint" />
      <.input type="select" id="b" name="b" value="" options={[]} errors={@errors} />
      <.input type="textarea" id="c" name="c" value="" errors={@errors} />
      <.input type="checkbox" id="d" name="d" errors={@errors} />
      <.toggle name="e" label="E" errors={@errors} />
      <.radio_group name="f" legend="F" options={[{"One", "1"}]} errors={@errors} />
      <.input type="text" id="g" name="g" value="" />
      """)

    doc = LazyHTML.from_fragment(html)

    for {id, key} <- [a: "a", b: "b", c: "c", d: "d"] do
      control = LazyHTML.query(doc, "##{id}")
      assert LazyHTML.attribute(control, "aria-invalid") == ["true"]
      [described] = LazyHTML.attribute(control, "aria-describedby")
      assert described =~ "#{key}-error-0 #{key}-error-1"
    end

    assert LazyHTML.attribute(LazyHTML.query(doc, "#a"), "aria-describedby") ==
             ["hint a-error-0 a-error-1"]

    for selector <- ["[type=checkbox][name=e]", "[type=radio][name=f]"] do
      assert LazyHTML.attribute(LazyHTML.query(doc, selector), "aria-invalid") == ["true"]
    end

    for key <- ~w(a b c d e f), i <- 0..1 do
      assert Enum.count(LazyHTML.query(doc, "##{key}-error-#{i}")) == 1
    end

    assert LazyHTML.attribute(LazyHTML.query(doc, "#g"), "aria-invalid") == []
    assert LazyHTML.attribute(LazyHTML.query(doc, "#g"), "aria-describedby") == []
  end
end
