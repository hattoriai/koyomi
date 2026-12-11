// The server's preview of a closed field (Koyomi.Components.Preview) draws
// a date's segments from a table, where the hook asks the browser's Intl.
// Each row of the table must be what the hook draws.

import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

import * as L from "../src/locale";

const table = JSON.parse(readFileSync(new URL("../../lib/koyomi/components/preview_dates.json", import.meta.url), "utf8")) as Record<string, string[]>;
const server = readFileSync(new URL("../../lib/koyomi/components/preview.ex", import.meta.url), "utf8");

test("the order and the separators of each locale of the table are Intl's", () => {
  assert.ok(Object.keys(table).length > 0);
  for (const [locale, row] of Object.entries(table)) {
    const order = L.dateFieldOrder(locale).map((part) => ("field" in part ? part.field : part.literal));
    assert.deepEqual(row, order, locale);
  }
});

test("the placeholders of each language of the table are the hook's", () => {
  for (const locale of Object.keys(table)) {
    const language = locale.split("-")[0]!;
    const match = new RegExp(`"${language}" => \\["([^"]*)", "([^"]*)", "([^"]*)"\\]`).exec(server);
    assert.ok(match, `the server has the placeholders of ${language}`);
    const { day, month, year } = L.fieldPlaceholders(locale);
    assert.deepEqual(match.slice(1), [day, month, year], locale);
  }
});
