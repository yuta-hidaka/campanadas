import * as StoreReview from "expo-store-review";
import React, { useEffect } from "react";
import { SafeAreaView, StyleSheet } from "react-native";
import { BannerAd, BannerAdSize } from "react-native-google-mobile-ads";
import AdPrivacyOptions from "./modules/AdPrivacyOptions";
import { bannerUnit, nonPersonalized, useAdsReady } from "./modules/adsRuntime";
import Count from "./screens/Count";

export default function App() {
  const adsReady = useAdsReady();
  useEffect(() => {
    (async () => {
      if (!__DEV__ && (await StoreReview.hasAction())) {
        StoreReview.requestReview();
      }
    })().catch((error) => console.warn("[Review]", error));
  }, []);
  return (
    <SafeAreaView style={styles.container}>
      <Count />
      <AdPrivacyOptions />
      {adsReady && bannerUnit && <BannerAd size={BannerAdSize.ANCHORED_ADAPTIVE_BANNER}
        unitId={bannerUnit} requestOptions={nonPersonalized}
        onAdLoaded={() => console.info("[AdMob] Banner loaded")}
        onAdFailedToLoad={(error) => console.warn("[AdMob] Banner failed", error)} />}
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  container: {
    display: "flex",
    flexDirection: "column",
    flex: 1,
    justifyContent: "flex-start",
    alignItems: "center",
  },
  bottomBanner: {
    position: "absolute",
    bottom: 0,
  },
});
