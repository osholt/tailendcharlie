// Stamps `?v=<content hash>` onto every local stylesheet, script and module
// reference, deepest first, so a deploy replaces every changed cached copy.
//   node scripts/stamp-asset-versions.mjs [--check]
import { createHash } from "node:crypto";
import { readdir, readFile, writeFile } from "node:fs/promises";

const root = new URL("../", import.meta.url);
const check = process.argv.includes("--check");
const stamped = new Map();
const stale = [];

const REFERENCE =
  /((?:from|import)\s*\(?"\.\/|(?:href|src)="\/)([\w-]+\.(?:css|js|mjs))(?:\?v=[0-9a-f]*)?"/g;

for (const page of (await readdir(root)).filter((name) => name.endsWith(".html"))) {
  await stamp(page);
}
if (stale.length) {
  console.error(`Stale asset versions in: ${stale.join(", ")}`);
  process.exitCode = 1;
} else {
  console.log(check ? "Asset versions are current." : "Asset versions stamped.");
}

async function stamp(name) {
  if (stamped.has(name)) return stamped.get(name);
  const url = new URL(name, root);
  const original = await readFile(url, "utf8");
  let text = original;
  for (const [, , reference] of original.matchAll(REFERENCE)) await stamp(reference);
  text = original.replace(
    REFERENCE,
    (_, before, reference) => `${before}${reference}?v=${stamped.get(reference)}"`,
  );
  if (text !== original) {
    if (check) stale.push(name);
    else await writeFile(url, text);
  }
  const hash = createHash("sha256").update(text).digest("hex").slice(0, 8);
  stamped.set(name, hash);
  return hash;
}
