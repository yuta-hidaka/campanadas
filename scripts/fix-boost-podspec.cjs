// React Native 0.70/0.71 used a retired Boost JFrog URL.
// Preserve the upstream SHA-256; only change the download host to Boost's official archive.
const fs = require('node:fs');
const path = require('node:path');
const p = path.join(__dirname, '..', 'node_modules', 'react-native', 'third-party-podspecs', 'boost.podspec');
if (!fs.existsSync(p)) process.exit(0);
const source = fs.readFileSync(p, 'utf8');
const old = 'https://boostorg.jfrog.io/artifactory/main/release/1.76.0/source/boost_1_76_0.tar.bz2';
const archive = 'https://archives.boost.io/release/1.76.0/source/boost_1_76_0.tar.bz2';
if (source.includes(old)) {
  if (!source.includes('f0397ba6e982c4450f27bf32a2a83292aba035b827a5623a14636ea583318c41')) {
    throw new Error('Unexpected Boost checksum; refusing to change the source.');
  }
  fs.writeFileSync(p, source.replace(old, archive));
}
