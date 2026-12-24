// Download the Alpine packages that lock files name, eight at a time, and check each one.
// node fetch-apks.mjs FOLDER LOCK[,LOCK...] URL [URL...]   (see web.mk)
import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import path from "node:path";

const [folder, locks, ...places] = process.argv.slice(2);
const wanted = new Map(); // file name in the archive -> checksum
for (const lock of locks.split(",")) {
  for (const line of readFileSync(lock, "utf8").split("\n").filter(Boolean)) {
    const [sum, file] = line.split("  ");
    wanted.set(file, sum);
  }
}
const sha256 = (data) => createHash("sha256").update(data).digest("hex");
const missing = [...wanted].filter(([file, sum]) => {
  const at = path.join(folder, file);
  return !existsSync(at) || sha256(readFileSync(at)) !== sum;
});
if (missing.length) console.log(`Downloading ${missing.length} of ${wanted.size} Alpine packages.`);

const failed = [];
async function fetchOne([file, sum]) {
  const at = path.join(folder, file);
  let why;
  for (const place of places) {
    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        const answer = await fetch(`${place}/${file}`);
        if (!answer.ok) { why = `${place} answered ${answer.status}`; if (answer.status === 404) break; continue; }
        const data = Buffer.from(await answer.arrayBuffer());
        if (sha256(data) !== sum) { why = `the copy at ${place} does not match its checksum`; break; }
        mkdirSync(path.dirname(at), { recursive: true });
        writeFileSync(`${at}.new`, data);
        renameSync(`${at}.new`, at);
        return;
      } catch (error) {
        why = error.cause?.message ?? error.message;
      }
    }
  }
  rmSync(`${at}.new`, { force: true });
  failed.push(`${file}: ${why}`);
}
const queue = missing.values();
await Promise.all(Array.from({ length: 8 }, async () => { for (const item of queue) await fetchOne(item); }));
if (failed.length) {
  console.error(failed.join("\n"));
  console.error("Some Alpine packages could not be fetched. If Alpine has deleted them, run make lock and then make.");
  process.exit(1);
}
