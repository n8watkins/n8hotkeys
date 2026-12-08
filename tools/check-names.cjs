#!/usr/bin/env node
// Fails when the old product name (the pre-Traybay tray's name) appears in a tracked
// file outside the one allowed place: the line in install-helper.ps1 marked
// "legacy-contract-2", which deletes this app's own old contract 2 manifest.
// That line goes in the first N8 Hotkeys release after Traybay R2; then the
// allowlist below is emptied.
//
//   node tools/check-names.cjs
//
// The pattern is built from pieces so this file does not match itself.
'use strict';
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const pattern = new RegExp('n8' + '[ _-]?' + 'tr' + 'ay', 'i');
const allowed = [{ file: 'install-helper.ps1', marker: 'legacy-contract-2' }];

const files = execFileSync('git', ['ls-files', '-z'], { cwd: root, encoding: 'utf8' })
  .split('\0')
  .filter(Boolean);

const failures = [];
for (const file of files) {
  const full = path.join(root, file);
  if (!fs.existsSync(full)) continue;
  const buffer = fs.readFileSync(full);
  if (buffer.includes(0)) continue; // binary (icons)
  const lines = buffer.toString('utf8').split(/\r?\n/);
  lines.forEach((line, index) => {
    if (!pattern.test(line)) return;
    if (allowed.some((a) => a.file === file && line.includes(a.marker))) return;
    failures.push(`${file}:${index + 1}: ${line.trim().slice(0, 120)}`);
  });
  if (pattern.test(file)) failures.push(`${file}: the file name carries the old name`);
}

if (failures.length > 0) {
  console.error(`The old product name is left in ${failures.length} place(s):`);
  for (const failure of failures) console.error(`  ${failure}`);
  process.exit(1);
}
console.log(`No old product name in ${files.length} tracked files (allowed: ${allowed.length} marked line).`);
