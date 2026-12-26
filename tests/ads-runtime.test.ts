import {test,expect} from "bun:test";
import {readFileSync} from "node:fs";
import {adUnit} from "../modules/adUnits";
const path=new URL("../modules/adsRuntime.ts",import.meta.url);
const src=readFileSync(path,"utf8").replace(/^import .*;\r?$/gm,"").replace(/^export /gm,"");
const emitted=new Bun.Transpiler({loader:"ts"}).transformSync(src);
function runtime({debug=false,allowed=true,privacy=false,fail=false,revoked=false}={}){
 const log:string[]=[];
 const mobileAds=()=>({initialize:async()=>{log.push("initialize");}});
 const AdsConsent={
  gatherConsent:async()=>{log.push("gather");if(fail)throw Error("network");},
  getConsentInfo:async()=>({canRequestAds:allowed,privacyOptionsRequirementStatus:privacy?"REQUIRED":"NOT_REQUIRED"}),
  showPrivacyOptionsForm:async()=>{log.push("privacy");if(revoked)allowed=false;},
 };
 const run=new Function("useEffect","useState","Platform","mobileAds","AdsConsent","AdsConsentPrivacyOptionsRequirementStatus","TestIds","__DEV__","adUnit",
  emitted+"\nreturn {initializeAds, showAdPrivacyOptions, bannerUnit, interstitialUnit, current:()=>current};");
 const api=run(()=>{},()=>{}, {OS:"ios"},mobileAds,AdsConsent,{REQUIRED:"REQUIRED"},{BANNER:"demo-banner",INTERSTITIAL:"demo-interstitial"},debug,adUnit);
 return {api,log};
}
test("debug loads demo ids only, initializes once without production consent",async()=>{
 const {api,log}=runtime({debug:true});
 expect(await Promise.all([api.initializeAds(),api.initializeAds()])).toEqual([true,true]);
 expect(api.bannerUnit).toBe("demo-banner");expect(api.interstitialUnit).toBe("demo-interstitial");
 expect(log).toEqual(["initialize"]);
});
test("production waits for consent before initializing, privacy choice revocation disables requests",async()=>{
 const {api,log}=runtime({privacy:true,revoked:true});
 expect(await api.initializeAds()).toBe(true);
 expect(log).toEqual(["gather","initialize"]);
 expect(api.current()).toEqual({ready:true,privacyRequired:true});
 await api.showAdPrivacyOptions();
 expect(api.current().ready).toBe(false);
 expect(log).toEqual(["gather","initialize","privacy"]);
});
test("denied or unresolved consent never initializes or enables production ads",async()=>{
 const {api,log}=runtime({allowed:false,fail:true});
 expect(await api.initializeAds()).toBe(false);
 expect(api.current().ready).toBe(false);
 expect(log).toEqual(["gather"]);
});
