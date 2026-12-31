# Release checksums

Each downloadable binary release should include a `SHA256SUMS.txt` file generated from the final installer files.

Example format:

```text
<64-character SHA-256 digest>  EOT-Android-vX.Y.Z.apk
<64-character SHA-256 digest>  EOT-Windows-x64-vX.Y.Z.exe
<64-character SHA-256 digest>  EOT-macOS-universal-vX.Y.Z.dmg
```

These are format examples only, not real checksums. Never copy placeholder digests into a release.

The repository's SHA-1 Git object format is separate from SHA-256 file-integrity checks. Use SHA-256 for installer verification.
