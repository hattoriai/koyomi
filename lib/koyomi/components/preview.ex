defmodule Koyomi.Components.Preview do
  @moduledoc false

  # The closed field of a picker, drawn on the server: the same elements and
  # classes as the control that the hook builds (assets/src/picker.ts,
  # buildControl, and segments.ts), so that the page has its look before
  # the hook mounts. It is inert and hidden from screen readers: the native
  # inputs stay the form's until the hook mounts, and the hook removes the
  # preview. The CSS shows it only when the browser runs scripts; without
  # them, the native inputs are the field.
  #
  # The hook takes the order of a date's segments and their separators from
  # the browser's Intl. The server has them for the locales of
  # preview_dates.json (assets/test/preview.test.ts checks each one against
  # Intl). A picker that the server cannot draw exactly (another locale or
  # calendar, a kind with a time, chips, a summary or a preset, an inline
  # calendar) has no preview: it is its native inputs until the hook mounts.

  use Phoenix.Component

  @external_resource Path.join(__DIR__, "preview_dates.json")
  @orders @external_resource |> hd() |> File.read!() |> JSON.decode!()

  # The placeholders of the day, the month and the year, by language, as
  # fieldPlaceholders() in assets/src/locale.ts.
  @placeholders %{
    "en" => ["dd", "mm", "yyyy"],
    "pt" => ["dd", "mm", "aaaa"],
    "es" => ["dd", "mm", "aaaa"],
    "fr" => ["jj", "mm", "aaaa"],
    "de" => ["TT", "MM", "JJJJ"],
    "it" => ["gg", "mm", "aaaa"],
    "nl" => ["dd", "mm", "jjjj"],
    "ja" => ["日", "月", "年"],
    "zh" => ["日", "月", "年"],
    "ko" => ["일", "월", "년"]
  }

  # Lucide's shapes (https://lucide.dev, ISC licence, see NOTICE), as in
  # assets/src/dom.ts.
  @icons %{
    "calendar" => [
      {"path", [d: "M8 2v3"]},
      {"path", [d: "M16 2v3"]},
      {"rect", [x: "3", y: "3", width: "18", height: "18", rx: "2"]},
      {"path", [d: "M3 9h18"]}
    ],
    "close" => [{"path", [d: "M18 6 6 18"]}, {"path", [d: "m6 6 12 12"]}]
  }

  @kinds [:date, :range, :month, :week, :year]

  @doc false
  def orders, do: @orders

  @doc false
  def placeholders, do: @placeholders

  @doc false
  def icons, do: @icons

  @doc """
  Whether the server draws the preview of a picker: a kind of segments
  only, in the field (not inline), with no preset, in the Gregorian
  calendar, in a locale of the table.
  """
  def drawn?(kind, assigns, locale) do
    kind in @kinds and not assigns.inline and not Map.get(assigns, :relative, false) and
      assigns.calendar in [nil, "gregory", "iso8601"] and Map.has_key?(@orders, locale)
  end

  attr :kind, :atom, required: true
  attr :wire, :any, required: true, doc: "the value, as the hook reads it"
  attr :locale, :string, required: true
  attr :words, :map, required: true
  attr :clearable, :boolean, default: false
  attr :disabled, :boolean, default: false
  attr :readonly, :boolean, default: false
  attr :invalid, :boolean, default: false

  def preview(assigns) do
    groups = groups(assigns.kind, assigns.wire, assigns.locale, assigns.words)

    # A value, as the hook's hasValue(): a field of a group is not its
    # placeholder (a range with one of its days has one).
    has_value =
      Enum.any?(groups, fn {_part, segments} ->
        Enum.any?(segments, &match?({_field, _text, false}, &1))
      end)

    assigns = assign(assigns, groups: groups, has_value: has_value)

    ~H"""
    <div
      class={["koyomi-control", "koyomi-control-preview", @invalid && "koyomi-invalid"]}
      data-part="preview"
      aria-hidden="true"
      inert
    >
      <%= for {{part, segments}, index} <- Enum.with_index(@groups) do %>
        <span :if={index > 0} class="koyomi-range-dash" aria-hidden="true">–</span>
        <div class="koyomi-segments" data-part={part}><.segment
            :for={segment <- segments}
            segment={segment}
          /></div>
      <% end %>
      <button
        :if={@clearable and not @readonly}
        type="button"
        class="koyomi-clear"
        tabindex="-1"
        disabled={@disabled}
        hidden={not @has_value}
      >
        <.icon name="close" />
      </button>
      <button type="button" class="koyomi-trigger" tabindex="-1" disabled={@disabled}>
        <.icon name="calendar" />
      </button>
    </div>
    """
  end

  attr :segment, :any, required: true

  defp segment(%{segment: {:literal, text}} = assigns) do
    assigns = assign(assigns, :text, text)

    ~H"""
    <span class="koyomi-literal" aria-hidden="true" phx-no-format>{@text}</span>
    """
  end

  defp segment(%{segment: {field, text, placeholder?}} = assigns) do
    assigns = assign(assigns, field: field, text: text, placeholder?: placeholder?)

    ~H"""
    <span
      class={["koyomi-segment", @placeholder? && "koyomi-placeholder"]}
      data-field={@field}
      phx-no-format
    >{@text}</span>
    """
  end

  attr :name, :string, required: true

  @doc false
  def icon(assigns) do
    assigns = assign(assigns, :shapes, Map.fetch!(@icons, assigns.name))

    ~H"""
    <svg
      viewBox="0 0 24 24"
      class="koyomi-icon"
      data-icon={@name}
      aria-hidden="true"
      focusable="false"
    ><%= for {tag, attrs} <- @shapes do %><.dynamic_tag
          tag_name={tag}
          {attrs}
        /><% end %></svg>
    """
  end

  # The groups of segments: one, or two for a range ("from" and "to"), each
  # a list of literals and of fields with their text.
  defp groups(:range, wire, locale, _words) do
    {from, to} =
      case wire do
        %{} -> {date(wire["from"]), date(wire["to"])}
        _other -> {nil, nil}
      end

    [
      {"from", fields(date_parts(locale), from, locale)},
      {"to", fields(date_parts(locale), to, locale)}
    ]
  end

  defp groups(:date, wire, locale, _words),
    do: [{"value", fields(date_parts(locale), date(wire), locale)}]

  defp groups(:month, wire, locale, _words) do
    parts = locale |> date_parts() |> without(&(&1 == "day"))
    [{"value", fields(parts, month(wire), locale)}]
  end

  defp groups(:year, wire, locale, _words),
    do: [{"value", fields(["year"], year(wire), locale)}]

  defp groups(:week, wire, locale, words) do
    parts = [{:literal, "#{words["weekShort"]} "}, "week", {:literal, ", "}, "year"]
    [{"value", fields(parts, week(wire), locale)}]
  end

  defp date_parts(locale) do
    Enum.map(Map.fetch!(@orders, locale), fn
      field when field in ["day", "month", "year"] -> field
      literal -> {:literal, literal}
    end)
  end

  # The parts without one field and a literal next to it, as the hook's
  # withoutField(): the literal after it, else the one before.
  defp without(parts, field?) do
    case Enum.find_index(parts, field?) do
      nil ->
        parts

      index ->
        cond do
          match?({:literal, _}, Enum.at(parts, index + 1)) ->
            List.delete_at(List.delete_at(parts, index), index)

          index > 0 and match?({:literal, _}, Enum.at(parts, index - 1)) ->
            parts |> List.delete_at(index) |> List.delete_at(index - 1)

          true ->
            List.delete_at(parts, index)
        end
    end
  end

  # Each field with its text: its value padded as the hook pads it, or its
  # placeholder.
  defp fields(parts, values, locale) do
    [day, month, year] = Map.get(@placeholders, language(locale), ["––", "––", "––––"])
    placeholders = %{"day" => day, "month" => month, "year" => year, "week" => "––"}

    Enum.map(parts, fn
      {:literal, _text} = literal -> literal
      field -> field(field, values && Map.get(values, field), placeholders)
    end)
  end

  defp field(field, nil, placeholders), do: {field, placeholders[field], true}
  defp field("year", n, _placeholders), do: {"year", pad(n, 4), false}
  defp field(field, n, _placeholders), do: {field, pad(n, 2), false}

  defp pad(n, width), do: n |> Integer.to_string() |> String.pad_leading(width, "0")

  defp language(locale), do: locale |> String.split(["-", "_"]) |> hd() |> String.downcase()

  defp date(text) when is_binary(text) do
    case Date.from_iso8601(text) do
      {:ok, date} -> %{"day" => date.day, "month" => date.month, "year" => date.year}
      _error -> nil
    end
  end

  defp date(_other), do: nil

  defp month(text) when is_binary(text) do
    with [y, m] <- String.split(text, "-"),
         {year, ""} <- Integer.parse(y),
         {month, ""} <- Integer.parse(m),
         true <- month in 1..12 do
      %{"month" => month, "year" => year}
    else
      _other -> nil
    end
  end

  defp month(_other), do: nil

  defp year(text) when is_binary(text) do
    case Integer.parse(text) do
      {year, ""} -> %{"year" => year}
      _error -> nil
    end
  end

  defp year(_other), do: nil

  defp week(text) when is_binary(text) do
    with [y, "W" <> w] <- String.split(text, "-"),
         {year, ""} <- Integer.parse(y),
         {week, ""} <- Integer.parse(w),
         true <- week in 1..53 do
      %{"week" => week, "year" => year}
    else
      _other -> nil
    end
  end

  defp week(_other), do: nil
end
