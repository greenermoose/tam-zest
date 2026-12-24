// Run a shell script as root in unkernel's ARM64 Alpine guest, with a disk that keeps its work.
// node guest-run.mjs WORK SCRIPT DISK CPUS [ARGUMENTS...]   (see web.mk)
import { existsSync, mkdirSync, readFileSync } from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

const work = path.resolve(process.argv[2]);
const U = await import(pathToFileURL(path.join(work, "node_modules/unkernel/dist/node.mjs")));
const kernel = path.join(work, "node_modules/unkernel/dist/unkernel.wasm");
const data = path.join(work, `${process.argv[4]}.img`);
if (!existsSync(data)) {
  const mod = await WebAssembly.compile(readFileSync(kernel));
  await U.createImageFromKwsparse(data, U.bundledBoot(mod).datadisk);
}
for (const d of ["out", "apk", "dl"]) mkdirSync(path.join(work, d), { recursive: true });

const t0 = performance.now();
const stamp = () => `[${((performance.now() - t0) / 1000).toFixed(1)}s]`;
const vm = await U.createKernel({
  worker: true,
  cpus: Number(process.argv[5] ?? 4),
  memoryMiB: 3072,
  distro: path.join(work, "dl/alpine.erofs"),
  disks: [{ kind: "file", path: data }],
  // Only make lock needs a network. Builds use the files already fetched.
  net: process.env.GUEST_NET ? { kind: "net", backend: { kind: "direct" } } : undefined,
});
console.log(stamp(), "kernel created, cpus", vm.stats().cpus);
await vm.mount("/mnt/out", U.nodeFs(path.join(work, "out")));
await vm.mount("/mnt/dl", U.nodeFs(path.join(work, "dl")), { readOnly: true });
await vm.mount("/mnt/apk", U.nodeFs(path.join(work, "apk")), { readOnly: true });
await vm.mount("/mnt/web", U.nodeFs(import.meta.dirname), { readOnly: true });
const script = readFileSync(path.resolve(process.argv[3]), "utf8");
const p = await vm.spawn("sh", ["-s", ...process.argv.slice(6)], { pty: false, user: "root" });
const show = async (stream) => {
  const dec = new TextDecoder();
  for await (const b of stream) process.stdout.write(dec.decode(b, { stream: true }));
};
const done = Promise.all([show(p.stdout), show(p.stderr)]);
await new Response(script).body.pipeTo(p.stdin);
const end = await p.ended;
await done;
console.log(stamp(), "build ended", JSON.stringify(end));
await vm.sync();
vm.stop();
process.exit(end.code === 0 ? 0 : 1);
