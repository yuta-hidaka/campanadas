# Las Campanadas

Open LasCampanadas.xcodeproj in Xcode. The iPhone and iPad app uses SwiftUI,
AVFoundation and StoreKit 2 on iOS 17 or later. The Expo project remains for
Android. The native app does not load JavaScript, advertising SDKs or tracking.

## Run

- LasCampanadas uses the local Gregorian calendar. Keep the app foregrounded.
  Preparation starts at 23:59:36 on December 31, followed by the cuartos,
  twelve strikes every three seconds from midnight and the cheer at 00:00:34.
- TEST rehearses the minute cycle without purchases. The live event takes priority.
- Rehearsal runs the full crossing in a Debug simulator from 23:59:35 with
  Tips.storekit. Wait for the cheer to finish before trying the optional tip.
  The local price is a fixture and has no effect on App Store pricing.

## Verify

Run `swift test` for calendar, chime, audio callback and purchase state tests.
Run `swift run CampanadasCoreCheck` for a smoke test with the bundled sounds.
Use Product > Test in the LasCampanadas scheme with an iPhone simulator for
the StoreKit consumable test. Regenerate the checked-in project with
`xcodegen generate` after changing project.yml.

## Distribution

Use the LasCampanadas scheme and the existing com.yuta322.campanadas signing
identity. Configure the consumable com.yuta322.campanadas.tip.newyear in App
Store Connect, select approved pricing and territories, and submit it for review.
No product means no purchase button. During the crossing, only a successful
playback callback enables the tip. A fresh launch from 00:01 through the rest
of January 1 also permits tipping. No content or features require payment.

## Standalone iPhone rehearsal

Use the PhoneRehearsal scheme in Debug. The separate CampanadasTest app
starts at 23:59:35 when you tap 年越しを始める. Keep it in the foreground.
After the audio finishes, cancel or confirm the simulated tip. 最初に戻る
resets the run. This build uses a local confirmation alert and never calls
StoreKit to purchase. Run Product > Test on a simulator to exercise the
full sequence including cancellation and retry. Use the Rehearsal scheme
for the separate StoreKit purchase sheet test.
