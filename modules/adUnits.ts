export type AdPlatform = 'ios' | 'android';
export type AdFormat = 'banner' | 'interstitial';
export const productionUnits = {
  ios: { banner: 'ca-app-pub-8220669417943263/1171112255', interstitial: 'ca-app-pub-8220669417943263/7232574839' },
  android: { banner: 'ca-app-pub-8220669417943263/3425191760', interstitial: 'ca-app-pub-8220669417943263/9947750974' },
} as const;
export function adUnit(platform: string, format: AdFormat, debug: boolean, demo: string): string | undefined {
  if (platform !== 'ios' && platform !== 'android') return undefined;
  return debug ? demo : productionUnits[platform][format];
}
