defmodule Koyomi.Components.PreviewTest do
  # The server's preview of the closed field: the elements and classes that
  # the hook's buildControl() and the segments make, so that the page has
  # its look before the hook mounts.
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest
  import Koyomi.Components

  alias Koyomi.Components.Preview

  defp preview(html),
    do: html |> LazyHTML.from_fragment() |> LazyHTML.query("[data-part=preview]")

  defp texts(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.map(&LazyHTML.text/1)

  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  defp attribute(doc, selector, name),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.attribute(name)

  test "the preview is inert, hidden from screen readers, and after the inputs" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.date_picker name="due" value={nil} />
      """)

    doc = LazyHTML.from_fragment(html)
    assert 1 == count(doc, "input.koyomi-native + .koyomi-control.koyomi-control-preview")
    assert ["true"] == attribute(doc, "[data-part=preview]", "aria-hidden")
    assert [""] == attribute(doc, "[data-part=preview]", "inert")
    # The inputs stay the form's: the preview has nothing to focus.
    assert ["-1", "-1"] == attribute(doc, "[data-part=preview] button", "tabindex")
    assert 0 == count(doc, "[data-part=preview] [contenteditable], [data-part=preview] [role]")
  end

  test "an empty date has the placeholders of its locale, in its order" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.date_picker name="a" value={nil} locale="en" />
      <.date_picker name="b" value={nil} locale="de" />
      <.date_picker name="c" value={nil} locale="ko" />
      """)

    [en, de, ko] = html |> preview() |> Enum.map(&LazyHTML.text/1)
    assert en =~ "mm/dd/yyyy"
    assert de =~ "TT.MM.JJJJ"
    assert ko =~ "년. 월. 일."
    assert 9 == html |> preview() |> count(".koyomi-segment.koyomi-placeholder")
  end

  test "a date shows its value, padded as the hook pads it" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.date_picker name="a" value={~D[0987-03-05]} locale="en-GB" />
      """)

    doc = preview(html)
    assert ["05", "03", "0987"] == texts(doc, ".koyomi-segment")
    assert 0 == count(doc, ".koyomi-placeholder")
    assert ["day", "month", "year"] == attribute(doc, ".koyomi-segment", "data-field")
  end

  test "a range has its two days, from and to, with the dash between them" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.date_range_picker name="stay" value={%{"from" => "2027-03-15", "to" => nil}} locale="en" />
      """)

    doc = preview(html)
    assert ["from", "to"] == attribute(doc, ".koyomi-segments", "data-part")
    assert ["–"] == texts(doc, ".koyomi-segments[data-part=from] + .koyomi-range-dash")
    assert ["03", "15", "2027"] == texts(doc, "[data-part=from] .koyomi-segment")
    assert ["mm", "dd", "yyyy"] == texts(doc, "[data-part=to] .koyomi-segment")
  end

  test "a month, a year and a week" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.month_picker name="m" value="2027-03" locale="de" />
      <.year_picker name="y" value={2027} locale="en" />
      <.week_picker name="w" value="2027-W07" locale="en" />
      """)

    [month, year, week] = preview(html) |> Enum.to_list()
    assert ["03", "2027"] == texts(month, ".koyomi-segment")
    assert ["."] == texts(month, ".koyomi-literal")
    assert ["2027"] == texts(year, ".koyomi-segment")
    assert ["07", "2027"] == texts(week, ".koyomi-segment")
    assert ["Wk ", ", "] == texts(week, ".koyomi-literal")
  end

  test "the clear button shows only with a value, and not on a required or read-only field" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.date_picker name="a" value="2027-03-15" />
      <.date_picker name="b" value={nil} />
      <.date_picker name="c" value="2027-03-15" required />
      <.date_picker name="d" value="2027-03-15" readonly />
      """)

    [a, b, c, d] = preview(html) |> Enum.to_list()
    assert 1 == count(a, ".koyomi-clear:not([hidden])")
    assert 1 == count(b, ".koyomi-clear[hidden]")
    assert 0 == count(c, ".koyomi-clear")
    assert 0 == count(d, ".koyomi-clear")
  end

  test "a disabled field is marked on the picker, and an invalid one on the control" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.date_picker name="a" value={nil} disabled />
      <.date_picker name="b" value={nil} aria-invalid="true" />
      """)

    doc = LazyHTML.from_fragment(html)

    assert 1 ==
             count(
               doc,
               ".koyomi.koyomi-is-disabled [data-part=preview] .koyomi-trigger[disabled]"
             )

    assert 1 == count(doc, "[data-part=preview].koyomi-invalid")
  end

  test "no preview where the server cannot draw it as the hook does" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.date_picker name="a" value={nil} locale="sv" />
      <.date_picker name="b" value={nil} calendar="hebrew" />
      <.time_picker name="c" value={nil} />
      <.datetime_picker name="d" value={nil} />
      <.dates_picker name="e" value={[]} />
      <.date_picker name="f" value={nil} inline />
      <.date_range_picker name="g" value={nil} relative />
      """)

    assert 0 == html |> preview() |> Enum.count()
  end

  test "the icons are the hook's" do
    source = File.read!(Path.expand("../../../assets/src/dom.ts", __DIR__))

    for {name, shapes} <- Preview.icons() do
      [_, body] = Regex.run(~r/\n  #{name}: \[(.*?)\n  \],/s, source)

      hook =
        ~r/\["(path|rect|circle)", \{([^}]*)\}\]/
        |> Regex.scan(body, capture: :all_but_first)
        |> Enum.map(fn [tag, attrs] ->
          {tag,
           ~r/(\w+): "([^"]*)"/
           |> Regex.scan(attrs, capture: :all_but_first)
           |> Enum.map(fn [k, v] -> {String.to_atom(k), v} end)}
        end)

      assert shapes == hook, name
    end
  end
end
