# Las Campanadas

Open LasCampanadas.xcodeproj in Xcode. The iPhone and iPad app uses SwiftUI,
ActivityKit, AVFoundation and StoreKit 2 on iOS 17 or later. Expo remains for
Android. The native app has no advertising SDKs or tracking.

## Live event

Open LasCampanadas before 23:59:36 local time on December 31. The optional
local reminders run on Dec 30 at 18:00, Dec 31 at 18:00, 23:00, 23:50
and 23:58, then Jan 1 at midnight. Open the app on Dec 31 from 18:00
for the countdown. On iOS 26+, enabling reminders also requests a scheduled
Live Activity for the upcoming Dec 31 at 18:00. Its alert replaces the
evening notification if accepted. A reminder cannot launch
audio on its own. Once playback begins, the continuous recording can play
while locked. A Live Activity shows the countdown and remaining grapes when
enabled. Force quitting stops playback. TEST uses a separate 72-second run.
The celebration replaces the countdown throughout January 1 in local time.
Support and sharing appear after playback or from 00:00:47 on a fresh launch. No feature requires payment.

## Verification

- PhoneRehearsal builds CampanadasTest separately. Tap TEST and go Home
  during the bells. Return during the finale and again after playback.
  Tap Test alerts and Live Activity, then go Home or lock the phone.
  The six sample alerts fire at 7, 10, 13, 16, 20 and 25 seconds.
  Focus settings may silence them. End test cancels outstanding samples.
- The Apple purchase screen test uses the local Tips.storekit fixture with
  the development build. Its price has no effect on App Store pricing.
- Use Product > Test in PhoneRehearsal to test the Home transitions.
  Use LasCampanadas on a simulator for the StoreKit consumable unit test.
- Run swift test and swift run CampanadasCoreCheck for the shared logic.
- Regenerate the checked-in project with xcodegen generate after changing
  project.yml. Production and development each embed their own widget.

## Developer support

The app reads localized prices from StoreKit. Device language and the
App Store billing currency are independent. The two consumables have these
target prices in the local test catalogs.

| Product ID | EUR | USD | JPY |
| --- | ---: | ---: | ---: |
| com.yuta322.campanadas.tip.newyear | 1 | 1 | 100 |
| com.yuta322.campanadas.tip.newyear.large | 5 | 5 | 500 |

Show one small unit, one large unit and two large units. Reveal six large
units under More. Each choice uses one purchase and shows its full total.
The share sheet contains only the localized New Year greeting and year.
It is available even if the store is offline.

## Distribution

Use LasCampanadas with com.yuta322.campanadas. Verify available price
points, territory settings and approved prices for both product IDs in App
Store Connect before submitting. Local catalogs have no effect on production.
The release app does not link StoreKitTest or ship test catalogs.
