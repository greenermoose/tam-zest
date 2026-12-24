// Find Chromium or Chrome for the build and the check: node browser.mjs prints it.
// CHROMIUM=/path/to/program chooses another.
import { accessSync, constants } from "node:fs";
import path from "node:path";

const runs = (file) => { try { accessSync(file, constants.X_OK); return true; } catch { return false; } };
const names = ["chromium", "chromium-browser", "google-chrome-stable", "google-chrome"];
const places = (process.env.PATH ?? "").split(path.delimiter);
export const browser = [
  process.env.CHROMIUM,
  ...names.flatMap((name) => places.map((place) => path.join(place, name))),
  "/Applications/Chromium.app/Contents/MacOS/Chromium",
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
].find((file) => file && runs(file));

if (import.meta.main) {
  if (!browser) { console.error("Missing Chromium or Chrome (see README)."); process.exit(1); }
  console.log(browser);
}
