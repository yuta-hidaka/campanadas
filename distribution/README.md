# Las Campanadas — iOS 3.0.0 distribution

Prepared December 26, 2026. **Draft release assets, not yet submitted.** Merge this independently prepared distribution directory into the final native branch after design/review-path acceptance. Do not publish a build from this preparation branch; its native source is the pre-design baseline.

## Identity and submission

- Existing App Store app: Las Campanadas, Apple ID 1548170263, bundle ID com.yuta322.campanadas.
- Proposed version: 3.0.0 (current native project setting); candidate build 300 only if unused in App Store Connect.
- Preserve the existing free price; the two optional consumables are described in in-app-purchases.json. Validate live price tiers and territories before setting/confirming them. No actual pricing changes have been applied.
- The metadata directories contain en-US, es-ES, ja. Validate copy against the final design and functionality. Existing site privacy/support pages are confirmed live. Do not publish a new app record.
- In App Store Connect check Business: Paid Apps Agreement active, tax/banking requirements, and DSA trader status. Check App Information: updated age rating, content rights, category and privacy policy/data collection accuracy. The native iOS version's source currently has no ad SDK/analytics/tracking, but confirm the final archive and any other Apple platforms before declaring data collection. Review export compliance (Apple system-only encryption vs nonexempt encryption) based on final code; do not invent compliance declarations.
- Public lookup confirms JP/US/GB/MX/AR version 1.2.4; ES/DE/FR returned no listing. DSA is a possible cause, not verified. Restore lawful availability in Spain and other intended EU countries after account verification. Do not certify trader status or disclose contact details without warranted authorization.

## Archive and exact build verification

After real-device acceptance, record the commit, use the verified Apple team and unused ASC build number. On Mac mini:
```sh
ACCEPTED_COMMIT=<accepted SHA> DEVELOPMENT_TEAM=<team> BUILD_NUMBER=<unused number> ./distribution/archive.sh
```
This creates a local archive and IPA in .build/distribution. It verifies bundle ID, version and build, privacy reasons and absence of test catalogs; no upload is performed. Xcode may require an authenticated Apple Developer account and distribution signing. In case of upload timeout, reconcile the existing build in App Store Connect before retrying. Use the same accepted archive for upload and select that exact valid processed build. Export compliance must be answered based on final code.

## Actual store screenshots

Use the final native UI, never the HTML mock or old UI. iPhone 17 Pro / iPhone 17 screenshots must be 1206×2622 (or Apple's permitted 1179×2556). Required iPad screenshot because target supports iPad: iPad Pro 13-inch (M5) 2064×2752 (or permitted 2048×2732). Capture portrait screens in Spanish, English and Japanese: countdown/clock, rehearsal or twelve grapes, celebration/fireworks, optional support. Review support IAP screenshots separately. Avoid personal notifications or Apple payment confirmation screens in public store images. Check readability on actual assets; omit unfinished/local test-only UI from marketing screenshots. Device tests already support countdown language checks and celebration StoreKit capture; validate updated UI after design change.

## Review and expedited review

After confirming production rehearsal reaches celebration/support/share on any date, paste final corrected app-review-notes.txt. Attach first consumables to the same app-version submission (only if first of that type). Ensure the sandbox can load and buy both products with no real charge. Submit the valid app/build and required IAPs. For the genuine New Year event, request expedited review only once the submission has been sent to App Review; expedited-review-request.txt is the draft. Automatic release upon approval is recommended due to the narrow seasonal window, subject to the owner's release instructions and actual acceptance.

## Verified signing preflight (2026-12-26 22:19 JST)

On Mac mini, Xcode 27.3 successfully archived the pre-design baseline and exported a local App Store Connect IPA. The resulting IPA was inspected: bundle ID com.yuta322.campanadas, version 3.0.0, build 300. This demonstrates that distribution signing and export work for the existing app and team. The baseline IPA and archive were deliberately removed after verification; never upload them. Logs remain in .build/signing-preflight-20261226. Final archive must be made from the accepted design revision and actual ASC-verified unused build number. No external submission or pricing change was performed.
