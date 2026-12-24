// Turn apk's list of what it would install into a lock file: one line for
// each package, with its checksum and its place in Alpine's archive.
// node lock.mjs LIST FOLDER URL LOCK   (see web.mk)
import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";

const [list, folder, place, lock] = process.argv.slice(2);
const files = [];
for (const line of readFileSync(list, "utf8").split("\n")) {
  // "( 12/245) Installing foo (1.2-r0)" or "Upgrading foo (1.1-r0 -> 1.2-r0)"
  const m = /^\(\s*\d+\/\d+\) (?:Installing|Upgrading) (\S+) \((?:\S+ -> )?(\S+)\)$/.exec(line);
  if (m) files.push(`${m[1]}-${m[2]}.apk`);
  else if (/^\(/.test(line)) throw new Error(`cannot read: ${line}`);
}
if (!files.length) throw new Error(`${list} names no packages`);
const lines = new Array(files.length);
const queue = files.entries();
await Promise.all(Array.from({ length: 8 }, async () => {
  for (const [i, file] of queue) {
    let data, at;
    for (const repository of ["main", "community"]) {
      at = `${repository}/aarch64/${file}`;
      const kept = path.join(folder, at);
      if (existsSync(kept)) { data = readFileSync(kept); break; }
      const answer = await fetch(`${place}/${at}`);
      if (answer.status === 404) continue;
      if (!answer.ok) throw new Error(`${at}: ${answer.status}`);
      data = Buffer.from(await answer.arrayBuffer());
      mkdirSync(path.dirname(kept), { recursive: true });
      writeFileSync(kept, data);
      break;
    }
    if (!data) throw new Error(`${file} is not in Alpine's archive`);
    lines[i] = `${createHash("sha256").update(data).digest("hex")}  ${at}\n`;
  }
}));
writeFileSync(lock, lines.sort((a, b) => (a.slice(66) < b.slice(66) ? -1 : 1)).join(""));
console.log(`${lock}: ${files.length} packages`);
