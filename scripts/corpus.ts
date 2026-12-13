// Downloads the corpus release that corpus-pin.json names into Wird/Resources/Corpus/, and keeps it only with the SHA-256
// written there. For a new release, change both: its corpus-manifest.json has the checksum. Run from anywhere:
// `bun scripts/corpus.ts`.
import { resolve } from "node:path";
import pin from "./corpus-pin.json";

const url = `https://github.com/wird-project/corpus/releases/download/${pin.release}/corpus-en.sqlite`;
const res = await fetch(url);
if (!res.ok) {
  console.error(`corpus: HTTP ${res.status} from ${url}`);
  process.exit(1);
}
const bytes = await res.bytes();
if (new Bun.CryptoHasher("sha256").update(bytes).digest("hex") !== pin.sha256) {
  console.error(`corpus: release ${pin.release} is not the file corpus-pin.json names. Nothing was changed.`);
  process.exit(1);
}
await Bun.write(resolve(import.meta.dir, "..", "Wird", "Resources", "Corpus", "corpus-en.sqlite"), bytes);
console.log(`corpus: release ${pin.release} is in Wird/Resources/Corpus/`);
