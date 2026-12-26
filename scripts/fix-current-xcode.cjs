// RN 0.70/0.71 Yoga uses a deprecated space before user-defined literal suffixes.
// New Xcode treats this as an error; preserve the operators, remove only that space.
const fs = require('node:fs');
const path = require('node:path');
const p = path.join(__dirname, '..', 'node_modules', 'react-native', 'ReactCommon', 'yoga', 'yoga', 'YGValue.h');
if (fs.existsSync(p)) {
const before = fs.readFileSync(p, 'utf8');
const after = before.replace(/operator"" (_pt|_percent)\b/g, 'operator""$1');
if (after !== before) fs.writeFileSync(p, after);
}


// Older Expo Dev Menu relied on an Objective-C macro removed from Swift import.
const menu = path.join(__dirname, '..', 'node_modules', 'expo-dev-menu', 'ios', 'DevMenuViewController.swift');
if (fs.existsSync(menu)) {
  const before = fs.readFileSync(menu, 'utf8');
  const after = before.replace('let isSimulator = TARGET_IPHONE_SIMULATOR > 0',
    '#if targetEnvironment(simulator)\n    let isSimulator = true\n    #else\n    let isSimulator = false\n    #endif');
  if (after !== before) fs.writeFileSync(menu, after);
}
