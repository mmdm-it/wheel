// THE ANDROID WRAPPER (O-347, Howell 2026-12-08: "I am now willing to let the
// Android app be a wrapper"): the app carries what the public door serves and
// nothing else, through the same gates, and asks the phone for nothing.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = p => readFileSync(new URL('../' + p, import.meta.url), 'utf8');
const live = s => s.split('\n').filter(l => !/^\s*(#|\/\/)/.test(l)).join('\n');

test('the app\'s cargo leaves by the cleared gates and carries no draft', () => {
  const sh = live(read('android/pack-assets.sh'));
  assert.match(sh, /node scripts\/deploy-pd-filter\.mjs data\/gutenberg "\$OUT\/data\/gutenberg"/);
  assert.match(sh, /node scripts\/deploy-pd-filter\.mjs data\/catechism "\$OUT\/data\/catechism" "\$CHURCH_VOLUME_VERSION"/);
  assert.match(sh, /node scripts\/scrub-notes\.mjs data\/calendarium "\$OUT\/data\/calendarium"/);
  assert.match(sh, /--exclude='data\/'/, 'the engine pass copies no data of its own accord');
  assert.doesNotMatch(sh, /encyclopedia/, 'O-346: the draft leaves by the room\'s door and no other');
  assert.doesNotMatch(sh, /\b(ssh|scp|curl)\b|namecheap/, 'packing sends nothing anywhere');
  assert.match(sh, /node scripts\/stamp-door-head\.mjs public index\.html "\$OUT\/index\.html"/);
});

test('the app asks the phone for nothing, the network included', () => {
  const xml = read('android/AndroidManifest.xml').replace(/<!--[\s\S]*?-->/g, '');
  assert.doesNotMatch(xml, /uses-permission/);
  assert.match(xml, /android:allowBackup="false"/);
});

test('the page is answered from the package and from nowhere else', () => {
  const java = live(read('android/src/com/bibliacatholica/app/MainActivity.java'));
  assert.match(java, /static final String HOST = "bibliacatholica\.com";/);
  assert.match(java, /if \(!"https"\.equals\(u\.getScheme\(\)\) \|\| !HOST\.equals\(u\.getHost\(\)\)\) return refuse\(404/);
  assert.match(java, /if \(path\.contains\("\.\."\)\) return refuse\(404/);
  assert.match(java, /setAllowFileAccess\(false\)/);
  assert.doesNotMatch(java, /addJavascriptInterface/, 'the page is given no handle on the phone');
});

test('no door of the mirror is sent the wrapper or its staged cargo', () => {
  const sh = read('scripts/mirror-room.sh');
  const ex = sh.slice(sh.indexOf('EX=('), sh.indexOf('\n)', sh.indexOf('EX=(')));
  assert.match(ex, /--exclude='android\/'/);
});
