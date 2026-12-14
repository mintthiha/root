import { expect as playwrightExpect } from "@playwright/test";

/**
 * Playwright's expect with a longer wait than its 5 second default. Bloom's dev server builds each
 * page on its first visit, which can take around 10 seconds. Checks still pass as soon as they can.
 */
export const expect = playwrightExpect.configure({ timeout: 15000 });
