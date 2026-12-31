# EOT Production Source Snapshot — 31 December 2026

This record captures the source versions observed during pre-release preparation. It is not a build record and must not be interpreted as proof that any native installer contains this source.

## Current published web release

- Floot project: Events On Track
- Project ID: 80b4765a-9800-45c7-b65a-a11362693d5c
- Published web URL: https://events-on-track.floot.app
- Published release ID: 1798648161028abd7faf6-5029-4c56-97ff-b070e2e87e3d
- Published at: 2026-12-30T16:29:20.543Z
- Published source digest (SHA-256): 3787aa0bfe72ac1891af33d498de92ca26ea51d8ac00fc1b09d472e7adb031d8
- Published source file count: 311

## Saved source observed after publication

- Latest save timestamp observed: 2026-12-30T16:32:04.731Z
- The project was saved again after the web release above.
- The exact saved-source digest was not available in the free-plan read-only snapshot. Do not assume that it is byte-for-byte identical to the published release.

## Older native build — do not distribute as current

- Last successful native build completed: 2026-12-03T10:53:32.340Z
- Build source release ID: 1796295150242d1688954-d2a7-4ee1-9268-a0e7f2767bb8
- Build source digest (SHA-256): 296080222c3a9d40abe5dfadadaac99e14b6418f0c56d840e67fc1d5c59ba8de
- Build source saved at: 2026-12-03T10:42:35.460Z
- The December 3 build is older than the December 30 web release and later saved code. Do not upload it as the current public release.

## Native build protection

The owner's monthly native-build allowance was fully used at the time of this audit (2 of 2). Do not invoke mobile/native or desktop packaging until the owner explicitly authorizes a specific build operation after the allowance resets.

Before the next build:
1. Finish and save all intended app and admin work.
2. Confirm the final saved project version and source digest.
3. Confirm the native build will package that exact saved version, not the older December 3 snapshot.
4. Verify the exact original EOT square emblem is embedded in each target package.
5. Record the resulting build source release ID and digest and compare them against the frozen source snapshot.
6. Only then publish the real installer assets and add URLs to the existing EOT release desk.
