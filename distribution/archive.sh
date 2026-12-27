#!/bin/bash
# Archive an accepted, committed native iOS revision, and export a local IPA.
# No App Store upload, submission, prices, agreement or metadata changes.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
: "${ACCEPTED_COMMIT:?Set the exact on-device accepted final commit}"
: "${DEVELOPMENT_TEAM:?Verified Apple signing team}"
: "${BUILD_NUMBER:?Use the unused build number verified in App Store Connect}"
VERSION=3.0.0
[[ "$BUILD_NUMBER" =~ ^[1-9][0-9]*$ ]]
test "$(git rev-parse HEAD)" = "$(git rev-parse "$ACCEPTED_COMMIT")"
test -z "$(git status --porcelain)"
OUT="$PWD/.build/distribution/$VERSION-$BUILD_NUMBER-$(git rev-parse --short HEAD)"
if [[ -e "$OUT" ]]; then
  echo "Existing archive attempt: reconcile it at $OUT rather than overwriting." >&2
  exit 1
fi
mkdir -p "$OUT"
# Xcode automatically resolves the intended team's signing files with the
# signed-in account. It does not upload when destination=export.
xcodebuild archive \
  -project LasCampanadas.xcodeproj -scheme LasCampanadas -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$OUT/LasCampanadas.xcarchive" \
  -derivedDataPath "$OUT/DerivedData" -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" CODE_SIGN_STYLE=Automatic \
  MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  2>&1 | tee "$OUT/archive.log"
APP="$OUT/LasCampanadas.xcarchive/Products/Applications/LasCampanadas.app"
python3 - "$APP" "$VERSION" "$BUILD_NUMBER" <<'PY'
import plistlib,pathlib,sys
p=pathlib.Path(sys.argv[1]); version=sys.argv[2]; build=sys.argv[3]
m=plistlib.loads((p/'Info.plist').read_bytes())
assert (m['CFBundleIdentifier'],m['CFBundleShortVersionString'],m['CFBundleVersion'])==('com.yuta322.campanadas',version,build),m
assert not list(p.rglob('*.storekit')), 'Local StoreKit fixtures must never ship'
manifests=list(p.rglob('PrivacyInfo.xcprivacy'))
assert manifests,'Missing privacy manifest'
assert any(any('CA92.1' in r.get('NSPrivacyAccessedAPITypeReasons',[]) for r in plistlib.loads(f.read_bytes()).get('NSPrivacyAccessedAPITypes',[])) for f in manifests),'UserDefaults reason missing'
for e in (p/'PlugIns').glob('*.appex'):
 d=plistlib.loads((e/'Info.plist').read_bytes());assert d['CFBundleShortVersionString']==version and d['CFBundleVersion']==build
print('Archive identity, privacy manifest, embedded extensions and absence of test catalogs verified.')
PY
codesign --verify --deep --strict "$APP"
python3 - "$OUT/ExportOptions.plist" "$DEVELOPMENT_TEAM" <<'PY'
import plistlib,sys
with open(sys.argv[1],'wb') as f:
 plistlib.dump({'method':'app-store-connect','destination':'export','signingStyle':'automatic','teamID':sys.argv[2],'manageAppVersionAndBuildNumber':False},f)
PY
xcodebuild -exportArchive -archivePath "$OUT/LasCampanadas.xcarchive" \
  -exportOptionsPlist "$OUT/ExportOptions.plist" -exportPath "$OUT/export" \
  -allowProvisioningUpdates 2>&1 | tee "$OUT/export.log"
python3 - "$OUT/export" "$VERSION" "$BUILD_NUMBER" <<'PY'
import plistlib,pathlib,sys,zipfile
out=pathlib.Path(sys.argv[1]); files=list(out.glob('*.ipa'));assert len(files)==1,files
with zipfile.ZipFile(files[0]) as z:
 info=plistlib.loads(z.read('Payload/LasCampanadas.app/Info.plist'))
 assert (info['CFBundleIdentifier'],info['CFBundleShortVersionString'],info['CFBundleVersion'])==('com.yuta322.campanadas',sys.argv[2],sys.argv[3])
 assert any(x.endswith('/PrivacyInfo.xcprivacy') for x in z.namelist())
 assert not any(x.endswith('.storekit') for x in z.namelist())
print('Exported IPA:',files[0])
PY
