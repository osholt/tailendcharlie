import { readFile, writeFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";

/// Writes a derived data file, or with `--check` reports whether it is stale.
export async function emit({ target, text, summary }) {
  const path = fileURLToPath(target);
  if (process.argv.includes("--check")) {
    const current = await readFile(target, "utf8").catch(() => null);
    if (current !== text) {
      console.error(`${path} is stale. Run this script without --check.`);
      process.exitCode = 1;
      return;
    }
    console.log(`${path} is current: ${summary}.`);
    return;
  }
  await writeFile(target, text);
  console.log(`Wrote ${path}: ${summary}.`);
}

export async function mirror({ source, target, describe }) {
  const text = await readFile(source, "utf8");
  await emit({ target, text, summary: describe(text) });
}
