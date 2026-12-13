// Compares the texts the compiler found in the code with the String Catalog, after a build: one the catalog lacks shows
// in English to everyone. Run: `bun scripts/strings.ts <the build's derived data folder>`.
import { resolve } from "node:path";

const builds = resolve(process.argv[2] ?? "", "Build", "Intermediates.noindex", "Wird.build");
const catalog = await Bun.file(resolve(import.meta.dir, "..", "Wird", "Resources", "Localizable.xcstrings")).json();

type Found = { source: string; tables: { Localizable?: { key: string; location: { startingLine: number } }[] } };
const glob = new Bun.Glob("*/*.build/**/*.stringsdata");
const paths = await Array.fromAsync(glob.scan({ cwd: builds, absolute: true })).catch(() => []);
let read = 0;
const missing: string[] = [];
for (const path of paths.filter((path) => !path.includes("/GeneratedStringSymbols"))) {
  const { source, tables } = (await Bun.file(path).json()) as Found;
  for (const { key, location } of tables.Localizable ?? []) {
    read++;
    // What holds no word beside its placeholders, such as «%@\n%@», has nothing to translate.
    const hasWords = /\p{L}/u.test(key.replace(/%(\d+\$)?(lld|@)/g, ""));
    if (hasWords && !(key in catalog.strings)) missing.push(`${source}:${location.startingLine} «${key}»`);
  }
}

if (read === 0) {
  console.error(`strings: no build found in ${builds}`);
  process.exit(1);
}
if (missing.length > 0) {
  console.error(`strings: not in Wird/Resources/Localizable.xcstrings:\n${missing.join("\n")}`);
  process.exit(1);
}
console.log(`strings: the ${read} texts of the code are in the catalog`);
