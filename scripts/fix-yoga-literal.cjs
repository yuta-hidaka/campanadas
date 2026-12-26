// RN 0.70/0.71 Yoga uses a deprecated space before user-defined literal suffixes.
// New Xcode treats this as an error; preserve the operators, remove only that space.
const fs = require('node:fs');
const path = require('node:path');
const p = path.join(__dirname, '..', 'node_modules', 'react-native', 'ReactCommon', 'yoga', 'yoga', 'YGValue.h');
if (!fs.existsSync(p)) process.exit(0);
const before = fs.readFileSync(p, 'utf8');
const after = before.replace(/operator"" (_pt|_percent)\b/g, 'operator""$1');
if (after !== before) fs.writeFileSync(p, after);
