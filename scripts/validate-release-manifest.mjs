#!/usr/bin/env node
import fs from "node:fs";

const [manifestPath, releasePath] = process.argv.slice(2);
if (!manifestPath || !releasePath) {
  console.error("Usage: node scripts/validate-release-manifest.mjs <release-manifest.json> <github-release.json>");
  process.exit(2);
}

const errors = [];
const readJson = (path) => JSON.parse(fs.readFileSync(path, "utf8"));
let manifest;
let release;
try {
  manifest = readJson(manifestPath);
  release = readJson(releasePath);
} catch (error) {
  console.error("Could not read release metadata: " + error.message);
  process.exit(2);
}

const fail = (message) => errors.push(message);
const isSha256 = (value) => /^[a-f0-9]{64}$/i.test(String(value || ""));
const isHttps = (value) => {
  try { return new URL(value).protocol === "https:"; } catch { return false; }
};
const isAppleStoreUrl = (value) => {
  try {
    const url = new URL(value);
    return url.protocol === "https:" && ["apps.apple.com", "testflight.apple.com"].includes(url.hostname);
  } catch { return false; }
};
const tag = String(release.tagName || release.tag_name || "");
const assetNames = new Set((release.assets || []).map((asset) => asset.name));
const exactAssetUrl = (name) =>
  "https://github.com/eventsontrack/eot-app-downloads/releases/download/" +
  tag + "/" + encodeURIComponent(name);

if (release.isDraft !== true && release.is_draft !== true) {
  fail("Preflight must run against a DRAFT GitHub Release; do not publish before it passes.");
}
if (!/^v\d+\.\d+\.\d+$/.test(tag)) fail("GitHub release tag must use vMAJOR.MINOR.PATCH.");
if (manifest.schemaVersion !== 1) fail("schemaVersion must be 1.");
if (manifest.tag !== tag) fail("Manifest tag does not match the GitHub release tag.");
if (!/^\d+\.\d+\.\d+$/.test(String(manifest.version || ""))) fail("Manifest version must use MAJOR.MINOR.PATCH.");
if (manifest.tag !== "v" + manifest.version) fail("Manifest tag must be v + manifest version.");
if (!/^\d{4}-\d{2}-\d{2}$/.test(String(manifest.releaseDate || ""))) fail("releaseDate must use YYYY-MM-DD.");
if (!isSha256(manifest.source?.sourceDigest)) fail("source.sourceDigest must be the SHA-256 digest of the exact saved app source used for this release.");

const platforms = manifest.platforms || {};
const included = ["android", "ios", "windows", "macos"].filter((name) => platforms[name]?.included === true);
if (included.length === 0) fail("At least one platform must be marked included=true.");
if (included.length > 0 && manifest.appIcon?.verified !== true) {
  fail("Set appIcon.verified=true only after checking the exact original EOT emblem is embedded in the actual native package(s).");
}

function checkBinary(platform, allowedDistributions, extensions) {
  const item = platforms[platform];
  if (!item || item.included !== true) return;
  if (!allowedDistributions.includes(item.distribution)) fail(platform + ": unsupported distribution " + (item.distribution || "(missing)") + ".");
  if (!item.asset || !assetNames.has(item.asset)) fail(platform + ": asset '" + (item.asset || "(missing)") + "' is not attached to the draft release.");
  if (item.asset && !extensions.some((ext) => item.asset.toLowerCase().endsWith(ext))) {
    fail(platform + ": asset extension must be one of " + extensions.join(", ") + ".");
  }
  if (!isSha256(item.sha256)) fail(platform + ": provide the SHA-256 hash of the exact final asset.");
  if (!isHttps(item.downloadUrl) || item.downloadUrl !== exactAssetUrl(item.asset)) {
    fail(platform + ": downloadUrl must exactly match this repository's GitHub Release asset URL.");
  }
  if (!String(item.minOS || "").trim()) fail(platform + ": minimum supported OS version is required.");
  if (!String(item.architecture || "").trim()) fail(platform + ": CPU architecture is required.");
  if (item.signatureVerified !== true) fail(platform + ": publisher signature must be checked on the final asset.");
}

const android = platforms.android;
if (android?.included === true) {
  if (android.distribution === "apk") {
    checkBinary("android", ["apk"], [".apk"]);
    if (android.packageId !== "in.eventsontrack.app") fail("android: packageId must match the app's configured ID in.eventsontrack.app.");
    if (!/^\d+$/.test(String(android.versionCode || ""))) fail("android: versionCode must be a numeric Android version code.");
  } else if (android.distribution === "play_store") {
    if (!isHttps(android.downloadUrl) || !String(android.downloadUrl).startsWith("https://play.google.com/store/apps/")) {
      fail("android: Play Store distribution requires the official Google Play app URL.");
    }
    if (android.packageId !== "in.eventsontrack.app") fail("android: packageId must match the app's configured ID in.eventsontrack.app.");
    if (android.signatureVerified !== true) fail("android: verify the production Play App Signing identity.");
  } else {
    fail("android: distribution must be apk or play_store.");
  }
}

const ios = platforms.ios;
if (ios?.included === true) {
  if (!["app_store", "testflight"].includes(ios.distribution)) fail("ios: public distribution must use app_store or testflight.");
  if (!isAppleStoreUrl(ios.url)) fail("ios: use an official HTTPS apps.apple.com or testflight.apple.com URL; do not publish a generic IPA link.");
  if (ios.distribution === "app_store" && !String(ios.url).startsWith("https://apps.apple.com/")) fail("ios: App Store distribution requires an apps.apple.com URL.");
  if (ios.distribution === "testflight" && !String(ios.url).startsWith("https://testflight.apple.com/")) fail("ios: TestFlight distribution requires a testflight.apple.com URL.");
  if (!String(ios.bundleId || "").trim()) fail("ios: bundleId is required.");
  if (!String(ios.buildNumber || "").trim()) fail("ios: buildNumber is required.");
  if (!String(ios.minOS || "").trim()) fail("ios: minimum supported iOS version is required.");
  if (ios.signatureVerified !== true) fail("ios: confirm the App Store Connect/TestFlight signed build and its bundle identity.");
}

const windows = platforms.windows;
if (windows?.included === true) {
  checkBinary("windows", ["msix", "exe", "msi", "zip"], [".msix", ".msixbundle", ".exe", ".msi", ".zip"]);
}

const macos = platforms.macos;
if (macos?.included === true) {
  if (macos.distribution === "mac_app_store") {
    if (!isAppleStoreUrl(macos.url) || !String(macos.url).startsWith("https://apps.apple.com/")) {
      fail("macos: Mac App Store distribution requires an official apps.apple.com URL.");
    }
    if (macos.signatureVerified !== true) fail("macos: confirm the Mac App Store signed app identity.");
  } else {
    checkBinary("macos", ["dmg", "pkg", "zip"], [".dmg", ".pkg", ".zip"]);
    if (macos.notarized !== true) fail("macos: public Developer ID distribution must be notarized.");
  }
}

if (errors.length) {
  console.error("EOT release preflight FAILED:");
  for (const error of errors) console.error("- " + error);
  process.exit(1);
}

console.log("EOT release preflight PASSED for " + tag + ".");
console.log("Included platforms: " + included.join(", "));
console.log("This validates release metadata and attached files only; it does not build or sign app packages.");
