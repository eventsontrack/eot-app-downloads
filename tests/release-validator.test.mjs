import test from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("..", import.meta.url));
const validator = join(root, "scripts", "validate-release-manifest.mjs");
const sha = "a".repeat(64);

function runPreflight(manifest, release) {
  const dir = mkdtempSync(join(tmpdir(), "eot-preflight-test-"));
  try {
    const manifestPath = join(dir, "release-manifest.json");
    const releasePath = join(dir, "release.json");
    writeFileSync(manifestPath, JSON.stringify(manifest));
    writeFileSync(releasePath, JSON.stringify(release));
    return spawnSync(process.execPath, [validator, manifestPath, releasePath], {
      encoding: "utf8",
      timeout: 10_000
    });
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

function validAndroidFixture() {
  const tag = "v1.0.0";
  const asset = "EOT-Android-v1.0.0.apk";
  return {
    manifest: {
      schemaVersion: 1,
      tag,
      version: "1.0.0",
      releaseDate: "2027-01-01",
      source: {
        releaseId: "floot-web-release-id",
        sourceDigest: sha
      },
      appIcon: { verified: true },
      platforms: {
        android: {
          included: true,
          distribution: "apk",
          asset,
          downloadUrl: "https://github.com/eventsontrack/eot-app-downloads/releases/download/" + tag + "/" + asset,
          sha256: sha,
          packageId: "in.eventsontrack.app",
          versionCode: "100",
          minOS: "Android 8.0+",
          architecture: "Universal",
          signatureVerified: true
        }
      }
    },
    release: {
      tagName: tag,
      isDraft: true,
      assets: [{ name: asset }, { name: "release-manifest.json" }]
    }
  };
}

test("accepts a complete Android draft release", () => {
  const fixture = validAndroidFixture();
  const result = runPreflight(fixture.manifest, fixture.release);
  assert.equal(result.status, 0, result.stderr || result.stdout);
  assert.match(result.stdout, /preflight PASSED/i);
});

test("rejects a published release during draft preflight", () => {
  const fixture = validAndroidFixture();
  fixture.release.isDraft = false;
  const result = runPreflight(fixture.manifest, fixture.release);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /DRAFT GitHub Release/i);
});

test("rejects an absent or malformed SHA-256 checksum", () => {
  const fixture = validAndroidFixture();
  fixture.manifest.platforms.android.sha256 = "not-a-checksum";
  const result = runPreflight(fixture.manifest, fixture.release);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /SHA-256 hash/i);
});

test("rejects a generic direct IPA URL for iOS", () => {
  const fixture = validAndroidFixture();
  fixture.manifest.platforms.ios = {
    included: true,
    distribution: "app_store",
    url: "https://example.com/eot.ipa",
    bundleId: "in.eventsontrack.app",
    buildNumber: "1",
    minOS: "iOS 16+",
    signatureVerified: true
  };
  const result = runPreflight(fixture.manifest, fixture.release);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /apps.apple.com or testflight.apple.com/i);
});

test("rejects an asset URL that does not point to this repository release", () => {
  const fixture = validAndroidFixture();
  fixture.manifest.platforms.android.downloadUrl = "https://example.com/EOT.apk";
  const result = runPreflight(fixture.manifest, fixture.release);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /exactly match this repository/i);
});
