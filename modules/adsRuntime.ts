import { useEffect, useState } from "react";
import { Platform } from "react-native";
import mobileAds, { AdsConsent, AdsConsentPrivacyOptionsRequirementStatus, TestIds } from "react-native-google-mobile-ads";
import { adUnit } from "./adUnits";

export const bannerUnit = adUnit(Platform.OS, "banner", __DEV__, TestIds.BANNER);
export const interstitialUnit = adUnit(Platform.OS, "interstitial", __DEV__, TestIds.INTERSTITIAL);
export const nonPersonalized = { requestNonPersonalizedAdsOnly: true };
type AdState = { ready: boolean; privacyRequired: boolean };
let current: AdState = { ready: false, privacyRequired: false };
let initialization: Promise<boolean> | undefined;
let sdkStarted: Promise<unknown> | undefined;
const listeners = new Set<(state: AdState) => void>();
function publish(next: AdState) {
  current = next;
  listeners.forEach((listener) => listener(next));
}
async function reconcileConsent() {
  const info = await AdsConsent.getConsentInfo();
  const privacyRequired = info.privacyOptionsRequirementStatus ===
    AdsConsentPrivacyOptionsRequirementStatus.REQUIRED;
  if (!info.canRequestAds) {
    publish({ ready: false, privacyRequired });
    return false;
  }
  sdkStarted ??= mobileAds().initialize();
  await sdkStarted;
  publish({ ready: true, privacyRequired });
  return true;
}
export function initializeAds(): Promise<boolean> {
  if (!bannerUnit) return Promise.resolve(false);
  if (!initialization) {
    initialization = (async () => {
      if (__DEV__) {
        // Debug builds use exclusively Google's demo unit IDs.
        sdkStarted ??= mobileAds().initialize();
        await sdkStarted;
        publish({ ready: true, privacyRequired: false });
      } else {
        try { await AdsConsent.gatherConsent(); }
        catch (error) { console.warn("[AdMob] Consent update failed", error); }
        if (!await reconcileConsent()) {
          console.warn("[AdMob] Ad requests not authorized by consent state");
          return false;
        }
      }
      console.info("[AdMob] SDK initialized", __DEV__ ? "test ads" : "production");
      return true;
    })().catch((error) => {
      publish({ ready: false, privacyRequired: current.privacyRequired });
      console.warn("[AdMob] Initialization failed", error);
      return false;
    });
  }
  return initialization;
}

export function useAdState() {
  const [state, setState] = useState(current);
  useEffect(() => {
    listeners.add(setState);
    setState(current);
    void initializeAds();
    return () => { listeners.delete(setState); };
  }, []);
  return state;
}
export function useAdsReady() { return useAdState().ready; }

export async function showAdPrivacyOptions() {
  if (!current.privacyRequired) return;
  try {
    await AdsConsent.showPrivacyOptionsForm();
    await reconcileConsent();
  } catch (error) {
    // Fail closed if the consent state cannot be confirmed.
    publish({ ready: false, privacyRequired: current.privacyRequired });
    console.warn("[AdMob] Privacy options failed", error);
  }
}
