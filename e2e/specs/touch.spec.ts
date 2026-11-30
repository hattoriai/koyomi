import { expect, type Locator, test } from "@playwright/test";

import { addDays, dayButton, openPage, openPopover, picker, today } from "./support";

// A segment is a contenteditable with inputmode="numeric": focused by a tap
// on a phone, it opens the on-screen keyboard. So a pick made by touch gives
// the focus back to the field's button, and one made with the mouse or the
// keyboard to the segments, to type in.
test.describe("the focus after a pick", () => {
  test.use({ hasTouch: true });
  test.beforeEach(async ({ page }) => openPage(page));

  test("a day tapped in the calendar gives the focus to the button", async ({ page }) => {
    const popover = await openPopover(page, "event_due_picker");
    await dayButton(popover, await pickableDay(popover, await today(page))).tap();
    await expect(popover).toBeHidden();
    await expect(picker(page, "event_due_picker").locator(".koyomi-trigger")).toBeFocused();
  });

  test("a time tapped in the list gives the focus to the button", async ({ page }) => {
    const popover = await openPopover(page, "event_at_picker");
    await popover.getByRole("option", { name: "09:15" }).tap();
    await expect(popover).toBeHidden();
    await expect(picker(page, "event_at_picker").locator(".koyomi-trigger")).toBeFocused();
  });

  test("a day clicked in the calendar gives the focus to the segments", async ({ page }) => {
    const popover = await openPopover(page, "event_due_picker");
    await dayButton(popover, await pickableDay(popover, await today(page))).click();
    await expect(popover).toBeHidden();
    await expect(picker(page, "event_due_picker").locator(".koyomi-segment").first()).toBeFocused();
  });
});

// Tomorrow, or the day after when the rules disable tomorrow.
async function pickableDay(popover: Locator, now: string): Promise<string> {
  const day = addDays(now, 1);
  return (await dayButton(popover, day).getAttribute("aria-disabled")) ? addDays(now, 2) : day;
}
