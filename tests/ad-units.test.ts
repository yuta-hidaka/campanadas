import { expect, test } from "bun:test";
import { adUnit, productionUnits } from "../modules/adUnits";
test("debug requests use official demo IDs, production uses the exact platform and format", () => {
  for (const platform of ["ios","android"] as const) {
    for (const format of ["banner","interstitial"] as const) {
      expect(adUnit(platform,format,true,"demo")).toBe("demo");
      expect(adUnit(platform,format,false,"demo")).toBe(productionUnits[platform][format]);
      expect(productionUnits[platform][format]).toMatch(/^ca-app-pub-8220669417943263\/\d+$/);
    }
  }
  expect(new Set(Object.values(productionUnits).flatMap(Object.values)).size).toBe(4);
  expect(adUnit("web","banner",false,"demo")).toBeUndefined();
});
