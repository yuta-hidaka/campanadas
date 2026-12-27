# AdMob delivery recovery (2026-12-27)

## Verification and release blockers
- Confirmed live AdMob IDs for both platforms, actual dependency installation and Expo config introspection. Test ads only on developer devices; no production ad clicks or artificial traffic.
- Google Play Console reports all apps removed on 2026-01-26 due to developer identity verification, with trader status also undeclared. Account owner must resolve both before publishing.
- App Store Connect reports 27 territories blocked by TRADER_STATUS_NOT_PROVIDED for this app (148 available); owner declaration and any required verification must precede EU release.
- Current Xcode 27.3 requires iOS deployment target >=15 for compilation. Legacy Boost/RN build probes have used IPHONEOS_DEPLOYMENT_TARGET=15.0 and GCC_PREPROCESSOR_DEFINITIONS='$(inherited) BOOST_NO_CXX98_FUNCTION_BASE=1'. These are diagnostic build overrides; published minimum OS is not changed without release validation.
- Do not merge before signed builds and test-ad rendering on physical devices; Android physical device not attached.

- Android config updated to compile/target API 36 and build tools 36.0.0 in accordance with Google Play's 2026-08-31 new-update requirement. Expo config introspection passed; native Android build, behavior, signing, and physical test are pending. API 36 configuration alone does not prove publishability of the old React Native stack.
