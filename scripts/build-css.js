#!/usr/bin/env node
/* Build the shipped stylesheets.
 *
 * `styles.css` (and its ten siblings) are the SOURCE: commented, one declaration
 * per line, readable. The page loads `<name>.min.css`, which this script writes by
 * removing comments and collapsing whitespace runs to a single space — nothing
 * else. No rule merging, no value rewriting, no reordering: the cascade and every
 * declaration are byte-for-byte the ones in the source.
 *
 * That is 32–37% of the CSS on the wire, almost all of it comments:
 * measured 872 KB / 192 KB gzip → 650 KB / 122 KB gzip.
 *
 * Each output carries `source-sha256` of its source in a header comment;
 * tests/jscheck.js compares the stamps so a stylesheet edited without a rebuild
 * fails the check instead of shipping the previous copy.
 *
 *   node scripts/build-css.js
 */
'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const ROOT = path.join(__dirname, '..');
const html = fs.readFileSync(path.join(ROOT, 'index.html'), 'utf8');

// Every stylesheet the document actually loads, in link order.
const sheets = [...html.matchAll(/<link[^>]+href="(\.\/)?([\w.-]+\.min\.css)"/g)].map(m => m[2]);

function minify(css) {
  let out = '';
  let i = 0;
  const n = css.length;
  let space = false;
  while (i < n) {
    const c = css[i];
    // comment
    if (c === '/' && css[i + 1] === '*') {
      const end = css.indexOf('*/', i + 2);
      i = end < 0 ? n : end + 2;
      space = true;
      continue;
    }
    // quoted string: copy verbatim, whitespace included
    if (c === '"' || c === "'") {
      if (space && out && !/[\s{(:;,]$/.test(out)) out += ' ';
      space = false;
      let j = i + 1;
      while (j < n) {
        if (css[j] === '\\') { j += 2; continue; }
        if (css[j] === c) { j++; break; }
        j++;
      }
      out += css.slice(i, j);
      i = j;
      continue;
    }
    // unquoted url(...): copy verbatim
    if ((c === 'u' || c === 'U') && /^url\(/i.test(css.slice(i, i + 4))) {
      if (space && out && !/[\s{(:;,]$/.test(out)) out += ' ';
      space = false;
      let j = i + 4;
      let depth = 1;
      while (j < n && depth) {
        if (css[j] === '(') depth++;
        else if (css[j] === ')') depth--;
        j++;
      }
      out += css.slice(i, j);
      i = j;
      continue;
    }
    if (/\s/.test(c)) { space = true; i++; continue; }
    if (space) {
      if (out && !/[\s{(:;,]$/.test(out) && !/[)};,]$/.test(c)) out += ' ';
      space = false;
    }
    out += c;
    i++;
  }
  return out.trim();
}

let savedRaw = 0;
let savedGz = 0;
const zlib = require('zlib');

for (const out of sheets) {
  const src = out.replace(/\.min\.css$/, '.css');
  const srcPath = path.join(ROOT, src);
  if (!fs.existsSync(srcPath)) {
    console.error(`MISSING SOURCE: ${src} (index.html loads ${out})`);
    process.exit(1);
  }
  const css = fs.readFileSync(srcPath, 'utf8');
  const min = minify(css);
  const sha = crypto.createHash('sha256').update(fs.readFileSync(srcPath)).digest('hex');
  const header = `/* ${out} — generated from ${src} by scripts/build-css.js. Do not edit.\n   source-sha256: ${sha} */\n`;
  fs.writeFileSync(path.join(ROOT, out), header + min);
  savedRaw += css.length - min.length;
  savedGz += zlib.gzipSync(css).length - zlib.gzipSync(min).length;
  console.log(`${out.padEnd(20)} ${String(css.length).padStart(7)} → ${String(min.length).padStart(7)}  (${sha.slice(0, 8)})`);
}
console.log(`\n${sheets.length} stylesheets · ${(savedRaw / 1024).toFixed(0)} KB raw / ${(savedGz / 1024).toFixed(0)} KB gzip saved`);
