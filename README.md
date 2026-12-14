# Koyomi

![Koyomi — Dates for Phoenix](https://raw.githubusercontent.com/hattoriai/koyomi/main/media/banner.png)

<p>
  <a href="https://hex.pm/packages/koyomi">
    <img alt="Hex Version" src="https://img.shields.io/hexpm/v/koyomi.svg">
  </a>
  <a href="https://hexdocs.pm/koyomi">
    <img src="https://img.shields.io/badge/docs-hexdocs-blue" alt="HexDocs">
  </a>
  <a href="https://github.com/hattoriai/koyomi/actions">
    <img alt="CI Status" src="https://github.com/hattoriai/koyomi/actions/workflows/ci.yml/badge.svg">
  </a>
</p>

**Date, range, time and repeat pickers for Phoenix LiveView, in any
locale and calendar.**

Koyomi (暦, "calendar") gives your forms the date pickers of a modern
app, as function components. Each one is a real form field: it posts what
the browser's own date inputs would, so `phx-change`, `phx-submit` and
your changesets work as they are. For everything that is not a date, see
its sibling [Erabi](https://hex.pm/packages/erabi).

![Koyomi in Notebook: a due date, a range of days, a repeat rule, and a day and time picker open on its time slots, with the weekends and the past days disabled by the rules](https://raw.githubusercontent.com/hattoriai/koyomi/main/media/notebook-pickers.png)

## Features

- **Ten pickers**: a day, a range, several days, a month, a week, a year,
  a time, a day and a time, a repeat rule, and a calendar on the page.
- **Type or click**: fields in the locale's order (`15/03/2027`,
  `03/15/2027`), and dates in words ("next friday", "in 3 weeks",
  "amanhã às 9h") in eight languages.
- **Any locale and calendar**: the browser's names, digits and first day
  of the week, right-to-left languages, and the Japanese, Buddhist,
  Persian, Islamic, Hebrew, Chinese and other calendars.
- **The same rules on both sides**: bounds relative to today, disabled
  days, the length of a range, time steps. What the calendar disables,
  your changeset refuses, with `Koyomi.Changeset`.
- **Time zones done right**: today in a zone, offsets in what the form
  posts, and the hours the clocks skip or repeat.
- **Bookings**: prices, full days and time slots from your LiveView, and
  the length of a stay in nights.
- **Ecto types** for ranges, several days, months, weeks and repeat
  rules, PostgreSQL `daterange` and `tstzrange` included.
- **Accessible**: labelled spinbuttons, the WAI-ARIA grid, full keyboard
  support and screen reader announcements.
- **No Node.js in your app**: a prebuilt bundle and one style sheet.
- **Tested without a browser**: `Koyomi.Test` picks values in
  `Phoenix.LiveViewTest`.

## Try it

[Notebook](https://github.com/hattoriai/notebook) is a complete Phoenix
app made with Koyomi. Clone it, run `mix setup` and `mix phx.server`,
sign in as its README says, and try each picker in your browser.

## Installation

Koyomi needs Elixir 1.18, Phoenix 1.7.14 and Phoenix LiveView 1.1, or
later. Add it to your deps in `mix.exs`:

```elixir
def deps do
  [
    {:koyomi, "~> 0.3"}
  ]
end
```

Then run the installer. It adds the hook to `assets/js/app.js` and the
style sheet to `assets/css/app.css`:

```sh
mix deps.get
mix koyomi.install
```

To make these changes by hand, or to set a locale and a time zone, see
the [Quickstart](guides/quickstart.md).

## Usage

Import the components in the `html_helpers` of your web module:

```elixir
import Koyomi.Components
```

Give each picker a form field:

```heex
<.form for={@form} phx-change="validate" phx-submit="save">
  <label id="stay-label">Stay</label>
  <.date_range_picker field={@form[:stay]} label_id="stay-label" rules={@stay_rules} months={2} nights />
</.form>
```

Store the range with its Ecto type, and check the same rules on the
server:

```elixir
schema "bookings" do
  field :stay, Koyomi.DateRange
end

@stay_rules Koyomi.Rules.new(min: :today, max_days: 14)

def changeset(booking, attrs) do
  booking
  |> cast(attrs, [:stay])
  |> Koyomi.Changeset.validate_range(:stay, @stay_rules)
end
```

## Guides

| Guide | |
| --- | --- |
| [Quickstart](guides/quickstart.md) | Install, the schema, the form and the changeset |
| [Pickers](guides/pickers.md) | Each picker, what it posts and its attributes |
| [Forms](guides/forms.md) | What the pickers post, errors, pages without LiveView |
| [Filters and URLs](guides/filters.md) | Plain params, your own keys, and presets that stay relative in a link |
| [Rules](guides/rules.md) | `Koyomi.Rules` and `Koyomi.Changeset` |
| [Typing](guides/typing.md) | The fields, and dates typed in words |
| [Calendars and locales](guides/calendars.md) | Locales, calendar systems, week numbers and holidays |
| [Time zones](guides/time_zones.md) | Today in a zone, offsets, and the hours the clocks skip or repeat |
| [Day content](guides/days.md) | Labels, marks, disabled days and time slots from the LiveView |
| [Recurrence](guides/recurrence.md) | The repeat picker and `Koyomi.Recurrence` |
| [Testing](guides/testing.md) | `Koyomi.Test` in `Phoenix.LiveViewTest` |
| [Theming](guides/theming.md) | The `--koyomi-*` properties and the Sumi theme |
| [Accessibility](guides/accessibility.md) | The roles and the keyboard |
| [Known limits](guides/limits.md) | What Koyomi does not do yet |

## Contributing

Bug reports and pull requests are welcome. See
[CONTRIBUTING.md](https://github.com/hattoriai/koyomi/blob/main/CONTRIBUTING.md)
for how to run the development server and the tests, and for what a pull
request needs. Report a security problem privately, as
[SECURITY.md](https://github.com/hattoriai/koyomi/blob/main/SECURITY.md)
says.

## License

Koyomi is released under the MIT License: see `LICENSE`. Its icons come
from Lucide (ISC License; some from Feather, MIT License), and its table
of week data by region follows the Unicode CLDR (Unicode License v3): see
`NOTICE`.

Koyomi is made by [Hattori AI](https://github.com/hattoriai), together
with [Erabi](https://hex.pm/packages/erabi) (pickers),
[Kotoba](https://hex.pm/packages/kotoba) (rich text) and
[Masu](https://hex.pm/packages/masu) (tables).
