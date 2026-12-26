import React from "react";
import { Pressable, Text } from "react-native";
import { showAdPrivacyOptions, useAdState } from "./adsRuntime";

const labels: Record<string, string> = {
  ja: "広告のプライバシー設定", es: "Opciones de privacidad", en: "Privacy choices",
  zh: "隐私选项", ko: "개인정보 보호 설정", de: "Datenschutzoptionen",
  fr: "Options de confidentialité", pt: "Opções de privacidade",
  it: "Opzioni sulla privacy", ru: "Настройки конфиденциальности",
  sv: "Integritetsalternativ", hi: "गोपनीयता के विकल्प",
};
export default function AdPrivacyOptions() {
  const { privacyRequired } = useAdState();
  if (!privacyRequired) return null;
  return <Pressable accessibilityRole="button" onPress={() => void showAdPrivacyOptions()}
    style={{alignSelf:"center", padding:8}}>
    <Text style={{color:"#3478BA", fontSize:12}}>{labels[localeLanguage()] ?? labels.en}</Text>
  </Pressable>;
}

function localeLanguage() {
  try { return Intl.DateTimeFormat().resolvedOptions().locale.split("-")[0]; }
  catch { return "en"; }
}
