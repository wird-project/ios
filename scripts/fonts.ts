// Downloads the muṣḥaf font pack into fonts/ under the names the app resolves, and checks every face
// against its SHA-256 in font-pins.json. Run from anywhere: `bun scripts/fonts.ts`.
import { mkdir } from "node:fs/promises";
import { basename, extname, resolve } from "node:path";

type Pin = { url: string; sha256: string; bytes: number };

const pins = (await Bun.file(resolve(import.meta.dir, "font-pins.json")).json()) as { files: Record<string, Pin> };
const dir = resolve(import.meta.dir, "..", "fonts");
await mkdir(dir, { recursive: true });

// A page is served as pages/p1.woff2; every page face already declares QCF2001 as its own PostScript name.
function appName(rel: string): string {
  const page = /^pages\/p(\d+)\.woff2$/.exec(rel)?.[1];
  return page === undefined ? basename(rel) : `QCF2${page.padStart(3, "0")}${extname(rel)}`;
}

const sha256 = (bytes: Uint8Array) => new Bun.CryptoHasher("sha256").update(bytes).digest("hex");

let fetched = 0;
const failures: string[] = [];
const queue = Object.entries(pins.files);
async function worker() {
  for (let next = queue.shift(); next !== undefined; next = queue.shift()) {
    const [rel, pin] = next;
    const path = resolve(dir, appName(rel));
    const file = Bun.file(path);
    if ((await file.exists()) && sha256(await file.bytes()) === pin.sha256) continue;
    try {
      const res = await fetch(pin.url);
      if (!res.ok) throw new Error(`HTTP ${res.status} from ${pin.url}`);
      const bytes = new Uint8Array(await res.arrayBuffer());
      if (sha256(bytes) !== pin.sha256) throw new Error(`${pin.url} no longer serves the pinned bytes`);
      await Bun.write(path, bytes);
      fetched++;
    } catch (error) {
      failures.push(`${rel}: ${error instanceof Error ? error.message : error}`);
    }
  }
}
await Promise.all(Array.from({ length: 6 }, worker));

if (failures.length > 0) {
  console.error(failures.join("\n"));
  console.error(`fonts: ${failures.length} of ${Object.keys(pins.files).length} failed. Run it again: what is there is kept.`);
  process.exit(1);
}
console.log(`fonts: ${Object.keys(pins.files).length} faces verified in fonts/ (${fetched} downloaded)`);
