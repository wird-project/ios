import { expect, test } from "bun:test";
import { existsSync, mkdirSync, mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

/** Runs a build phase's script in a project of its own, with the variables Xcode gives. */
function run(script: string, files: Record<string, string>, environment: Record<string, string> = {}) {
  const root = mkdtempSync(join(tmpdir(), "bundle-"));
  mkdirSync(join(root, "app"));
  for (const [path, text] of Object.entries(files)) {
    mkdirSync(resolve(root, path, ".."), { recursive: true });
    writeFileSync(join(root, path), text.replaceAll("$ROOT", root));
  }
  const { exitCode, stdout, stderr } = Bun.spawnSync(["/bin/sh", resolve(import.meta.dir, script)], {
    env: {
      ...process.env, CONFIGURATION: "Debug", SRCROOT: root, TARGET_BUILD_DIR: root,
      UNLOCALIZED_RESOURCES_FOLDER_PATH: "app", SCRIPT_OUTPUT_FILE_LIST_0: join(root, "list"), ...environment,
    },
  });
  return { exitCode, said: `${stdout}${stderr}`, has: (name: string) => existsSync(join(root, "app", name)) };
}

const quran = (daysOld: number) => ({
  "quran/quran-manifest.json": JSON.stringify({ checked_at: new Date(Date.now() - daysOld * 864e5).toISOString() }),
  "quran/quran-ar.sqlite": "ar",
  "quran/quran-en.sqlite": "en",
});

// `plutil` reads the manifest and the pin, and the Mac's `date` a day, so the check on Linux leaves these out.
const onAMac = test.skipIf(process.platform !== "darwin");

onAMac("a Debug build carries a Qurʾān of at most 7 days", () => {
  const fresh = run("bundle-quran", quran(6.9));
  expect([fresh.exitCode, fresh.has("quran-ar.sqlite"), fresh.has("quran-en.sqlite")]).toEqual([0, true, true]);

  const old = run("bundle-quran", quran(7.1));
  expect([old.exitCode, old.has("quran-ar.sqlite")]).toEqual([1, false]);
  expect(old.said).toContain("error: the Qurʾān in quran/ is older than 7 days");

  const undated = run("bundle-quran", { ...quran(0), "quran/quran-manifest.json": "{}" });
  expect([undated.exitCode, undated.has("quran-ar.sqlite")]).toEqual([1, false]);
});

test("without quran/ a Debug build warns and goes on, and an old copy leaves it", () => {
  const without = run("bundle-quran", { "app/quran-ar.sqlite": "old" });
  expect([without.exitCode, without.has("quran-ar.sqlite")]).toEqual([0, false]);
  expect(without.said).toContain("warning: there is no Qurʾān");
});

test("no other build carries the Qurʾān", () => {
  for (const CONFIGURATION of ["Release", "TestFlight"]) {
    const build = run("bundle-quran", quran(0), { CONFIGURATION });
    expect([build.exitCode, build.has("quran-ar.sqlite"), build.has("quran-en.sqlite")]).toEqual([0, false, false]);
  }
});

onAMac("a build stops without the corpus, or with another than the pinned one", () => {
  const corpus = "Wird/Resources/Corpus/corpus-en.sqlite";
  const sha256 = new Bun.CryptoHasher("sha256").update("pinned").digest("hex");
  const pin = { "scripts/corpus-pin.json": JSON.stringify({ release: 1, sha256 }) };
  expect(run("check-corpus", { ...pin, [corpus]: "pinned" }).exitCode).toBe(0);

  const missing = run("check-corpus", pin);
  expect([missing.exitCode, missing.said.includes("there are no adhkār")]).toEqual([1, true]);
  const other = run("check-corpus", { ...pin, [corpus]: "another" });
  expect([other.exitCode, other.said.includes("is not the release")]).toEqual([1, true]);
});

test("every declared font is copied, and a missing one stops the build", () => {
  const list = { list: "$ROOT/app/p1.woff2\n$ROOT/app/p2.woff2\n" };
  const whole = run("bundle-fonts", { ...list, "fonts/p1.woff2": "1", "fonts/p2.woff2": "2" });
  expect([whole.exitCode, whole.has("p1.woff2"), whole.has("p2.woff2")]).toEqual([0, true, true]);

  const short = run("bundle-fonts", { ...list, "fonts/p1.woff2": "1" });
  expect([short.exitCode, short.said.includes("p2.woff2 is missing")]).toEqual([1, true]);
  expect(run("bundle-fonts", { list: "", "fonts/p1.woff2": "1" }).exitCode).toBe(1);
  expect(run("bundle-fonts", list).exitCode).toBe(1);
});
