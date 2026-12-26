# Las Campanadas

Open LasCampanadas.xcodeproj in Xcode. The iPhone and iPad app uses SwiftUI,
ActivityKit, AVFoundation and StoreKit 2 on iOS 17 or later. Expo remains for
Android. The native app has no advertising SDKs or tracking.

## Live event

Open LasCampanadas before 23:59:36 local time on December 31. The optional
annual notification at 23:58 is a reminder to open the app. It cannot launch
audio on its own. Once playback begins, the continuous recording can play
while locked. A Live Activity shows the countdown and remaining grapes when
enabled. Force quitting stops playback. TEST uses a separate 72-second run.
The optional production tip appears on January 1 after the finale, or from
00:01 for a new launch. No feature requires payment.

## Verification

- PhoneRehearsal builds CampanadasTest separately. Tap TEST and go Home
  during the bells. Return during the finale and again after playback.
  The optional eight-second notification can be tested separately.
- The Apple purchase screen test uses the local Tips.storekit fixture with
  the development build. Its price has no effect on App Store pricing.
- Use Product > Test in PhoneRehearsal to test the Home transitions.
  Use LasCampanadas on a simulator for the StoreKit consumable unit test.
- Run swift test and swift run CampanadasCoreCheck for the shared logic.
- Regenerate the checked-in project with xcodegen generate after changing
  project.yml. Production and development each embed their own widget.

## Distribution

Use LasCampanadas with com.yuta322.campanadas. Configure the consumable
com.yuta322.campanadas.tip.newyear in App Store Connect, approve pricing
and territories, and submit for review. The release app does not link
StoreKitTest or ship the test catalog.
