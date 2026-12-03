#!/usr/bin/env node
// ============================================================================
// JS SYNTAX CHECK
//
// The app is a single ~1.2MB HTML file with an inline <script>, so there is no
// build step and no bundler to catch a typo. This extracts every inline script
// and parses it, which catches the class of error that otherwise only shows up
// as a blank screen in the browser.
//
// Lives in tests/ rather than scratch/ because it is a permanent guard, not a
// one-off probe — scratch gets pruned and this would silently stop running.
// ============================================================================
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const target = process.argv[2] ||
  path.join(__dirname, '..', 'index.html');
const html = fs.readFileSync(target, 'utf8');

// Match <script> blocks that have no src attribute (i.e. inline).
const re = /<script(?![^>]*\bsrc=)[^>]*>([\s\S]*?)<\/script>/gi;
let m, n = 0, bad = 0;

while((m = re.exec(html)) !== null){
  n++;
  const code = m[1];
  if(!code.trim()) continue;
  try{
    // Constructing the script does a full parse without executing it.
    new vm.Script(code, { filename: `${path.basename(target)}#inline-${n}` });
  }catch(err){
    bad++;
    // Point at the offending line relative to the extracted block, and also
    // find the approximate offset in the HTML so it can be located directly.
    const lineMatch = /(\d+)/.exec(err.stack || '');
    console.error(`\nSYNTAX ERROR in inline script #${n}: ${err.message}`);
    if(lineMatch){
      const ln = parseInt(lineMatch[1], 10);
      const lines = code.split('\n');
      for(let i = Math.max(0, ln - 3); i < Math.min(lines.length, ln + 2); i++){
        console.error(`  ${String(i + 1).padStart(5)} | ${lines[i]}`);
      }
    }
  }
}

if(bad){
  console.error(`\nJS SYNTAX CHECK FAILED — ${bad} of ${n} inline script(s) did not parse`);
  process.exit(1);
}
console.log(`JS OK — ${n} inline script(s) parsed (${path.basename(target)})`);

// ---- external scripts -------------------------------------------------------
// The game logic lives in app.js now (1.2MB), not inline. An inline-only check
// would have reported "JS OK" with a broken app, so every local <script src>
// next to the HTML is parsed too. Remote CDN tags (supabase) are skipped: they
// are not ours to validate and cannot be read offline.
const dir = path.dirname(target);
const srcs = [...html.matchAll(/<script[^>]*\bsrc="([^"]+)"/gi)]
  .map(m => m[1])
  .filter(u => !/^https?:|^\/\//i.test(u))
  .map(u => u.replace(/^\.\//, ''))
  .filter(u => u.endsWith('.js'));

let ext = 0, extBad = 0;
for(const rel of srcs){
  const file = path.join(dir, rel);
  if(!fs.existsSync(file)){ console.error(`\nMISSING SCRIPT: ${rel} is referenced by the document but not on disk`); extBad++; continue; }
  ext++;
  try{
    new vm.Script(fs.readFileSync(file, 'utf8'), { filename: rel });
  }catch(err){
    extBad++;
    console.error(`\nSYNTAX ERROR in ${rel}: ${err.message}`);
    const ln = parseInt(/(\d+)/.exec(err.stack || '') || 0, 10);
    if(ln){
      const linesAdd = fs.readFileSync(file, 'utf8').split('\n');
      for(let i = Math.max(0, ln - 3); i < Math.min(linesAdd.length, ln + 2); i++){
        console.error(`  ${String(i + 1).padStart(5)} | ${linesAdd[i]}`);
      }
    }
  }
}
if(extBad){
  console.error(`\nJS SYNTAX CHECK FAILED — ${extBad} external script(s) did not parse`);
  process.exit(1);
}
console.log(`JS OK — ${ext} external script(s) parsed (${srcs.join(', ')})`);

// ---- shipped bundle freshness ----------------------------------------------
// app.min.js is generated (scripts/build-js.sh) and its first line carries a
// sha256 of app.js. Editing app.js without rebuilding would ship the previous
// bundle while every check above still passes — the page loads a file the
// tests never parsed. Compare the stamps and fail loudly instead.
const bundle = path.join(dir, 'app.min.js');
const source = path.join(dir, 'app.js');
if(fs.existsSync(bundle) && fs.existsSync(source)){
  const crypto = require('crypto');
  const head = fs.readFileSync(bundle, 'utf8').slice(0, 300);
  const m = /source-sha256:\s*([0-9a-f]{64})/.exec(head);
  const sha = crypto.createHash('sha256').update(fs.readFileSync(source)).digest('hex');
  if(!m){
    console.error('\nBUNDLE STAMP MISSING — app.min.js has no source-sha256 header; rebuild with scripts/build-js.sh');
    process.exit(1);
  }
  if(m[1] !== sha){
    console.error('\nBUNDLE STALE — app.js changed since app.min.js was built.');
    console.error(`  app.js      ${sha}`);
    console.error(`  app.min.js  ${m[1]}`);
    console.error('  Run ./scripts/build-js.sh and commit both files.');
    process.exit(1);
  }
  console.log(`BUNDLE OK — app.min.js is built from the current app.js (${sha.slice(0, 12)})`);
}
// ---- shipped stylesheets ----------------------------------------------------
// Same contract as the JS bundle: `<name>.css` is the source, `<name>.min.css`
// is what the page loads, and its header carries the sha256 of the source.
// A stylesheet edited without `node scripts/build-css.js` fails here rather
// than shipping the previous copy — the file the browser parses is then one the
// tests never saw.
const cssLinks = [...html.matchAll(/<link[^>]+href="(?:\.\/)?([\w.-]+\.min\.css)"/g)].map(m => m[1]);
let cssBad = 0;
for(const rel of cssLinks){
  const minPath = path.join(dir, rel);
  const srcPath = path.join(dir, rel.replace(/\.min\.css$/, '.css'));
  if(!fs.existsSync(minPath)){ console.error(`\nMISSING STYLESHEET: ${rel} is linked but not on disk (node scripts/build-css.js)`); cssBad++; continue; }
  if(!fs.existsSync(srcPath)){ console.error(`\nMISSING SOURCE: ${rel.replace(/\.min\.css$/, '.css')}`); cssBad++; continue; }
  const head = fs.readFileSync(minPath, 'utf8').slice(0, 300);
  const m = /source-sha256:\s*([0-9a-f]{64})/.exec(head);
  const sha = require('crypto').createHash('sha256').update(fs.readFileSync(srcPath)).digest('hex');
  if(!m || m[1] !== sha){
    console.error(`\nSTYLESHEET STALE: ${rel} was not rebuilt from ${path.basename(srcPath)}`);
    console.error('  Run node scripts/build-css.js and commit both files.');
    cssBad++;
  }
}
if(cssBad){ process.exit(1); }
console.log(`CSS OK — ${cssLinks.length} minified stylesheet(s) match their sources`);
