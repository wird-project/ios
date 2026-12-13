---
name: testflight
description: Upload a build of Wird to TestFlight, add it to the external group «Beta», submit it to Beta App Review, or read a build's review status. Use only when the owner asks for an upload, a release to testers, or the state of a build; never as a follow-up of your own to finished work.
---

# TestFlight

An upload cannot be taken back, and the internal group «Friends» gets every build as soon as Apple has processed it.
Asked only for a build's state, do step 6 alone.

## 1. The tree

Clean and committed. If the changes are not committed yet, follow `CLAUDE.md` § How we work first. Read the last
uploaded build from App Store Connect (step 6's command) and compare it with `CURRENT_PROJECT_VERSION`.

## 2. Every test

`test_sim` without a filter, and `swift_package_test` on `WirdKit`. A run on this same code counts; don't repeat it.

## 3. The build number

Raise `CURRENT_PROJECT_VERSION` by one in `Config/Project.xcconfig`. Commit: `chore: build N for TestFlight`.

## 4. Archive

```sh
A="$HOME/Library/Developer/Xcode/Archives/$(date +%F)/Wird N.xcarchive"; mkdir -p "$(dirname "$A")"
xcodebuild archive -project Wird.xcodeproj -scheme Wird -configuration TestFlight -destination 'generic/platform=iOS' -archivePath "$A"
```

The configuration `TestFlight` carries the debug sheet. The App Store's build is an archive without `-configuration`.

Then check all three:

- `CFBundleVersion` in the archive's `Info.plist` is N.
- `Products/Applications/Wird.app` holds no `quran-en.sqlite` or `quran-ar.sqlite`.
- The tree is still clean and on the same commit: other sessions share this folder.

## 5. Upload

With an options plist in the scratchpad: `method` `app-store-connect`, `destination` `upload`, `signingStyle`
`automatic`, `manageAppVersionAndBuildNumber` `false`, and `teamID` from the archive's `Info.plist`.

```sh
xcodebuild -exportArchive -archivePath "$A" -exportOptionsPlist <plist> -exportPath <scratchpad>/export -allowProvisioningUpdates
```

This signs with Xcode's own account. The API key cannot sign an upload, so pass no `-authenticationKey…`. If it is
refused, the owner uploads the archive from Xcode's Organizer.

## 6. App Store Connect

`scripts/asc.ts` calls its API. `CLAUDE.local.md` says where the key's ID, its issuer and the id of «Beta» are;
they never go in this repo.

```sh
export ASC_KEY_ID=… ASC_ISSUER_ID=…
bun .claude/skills/testflight/scripts/asc.ts GET '/v1/builds?sort=-uploadedDate&limit=3'
```

- Wait in the background until the build's `processingState` is `VALID`.
- Its review: `GET /v1/builds/{id}/buildBetaDetail`, `externalBuildState`.
- Where a stored model gained something since the last store in `WirdKit/Tests/WirdStoreTests/Fixtures`, add one that
  this build's code wrote, and its number to `StoreVersionTests`.

## 7. The external testers

Only when the owner has said this build goes to them.

1. `POST /v1/betaGroups/{Beta}/relationships/builds` with `{"data":[{"type":"builds","id":"…"}]}`
2. `POST /v1/betaAppReviewSubmissions` with the build as its `build` relationship.
3. Read both back.

## 8. Tell the owner

The build, its state, and what could not be tested: App Attest does not exist in the simulator, so the Qurʾān's first
download runs only on an iPhone. Where that code or the first open changed, ask the owner to install the build fresh
and go through the first open, and say that deleting the app erases what is not backed up.
