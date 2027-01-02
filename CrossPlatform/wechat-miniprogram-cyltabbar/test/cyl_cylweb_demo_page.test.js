/**
 * [EN] The example's cylweb page: Discover (pages/web) opens it, and its web-view shows the cylweb example page served by
 *      CrossPlatform/cylweb/example/serve.mjs.
 * [CN] 示例的 cylweb 页面：由发现页（pages/web）打开，其 web-view 显示由 CrossPlatform/cylweb/example/serve.mjs 提供的 cylweb 示例页。
 */
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');

const miniprogram = path.join(__dirname, '../example/miniprogram');
const read = (file) => fs.readFileSync(path.join(miniprogram, file), 'utf8');
const load = (file, globals) => {
  let definition;
  new Function('Page', 'wx', read(file))((value) => { definition = value; }, globals);
  return definition;
};

test('Discover has a cylweb row that opens the cylweb page', () => {
  assert.ok(JSON.parse(read('app.json')).pages.includes('pages/cylweb/index'));
  assert.match(read('pages/web/index.wxml'), /bindtap="cyl_openCylweb"[^>]*aria-role="button"[^>]*aria-label="cylweb"/);
  assert.match(read('pages/web/index.js'), /cyl_openCylweb\(\) \{\s*wx\.navigateTo\(\{ url: '\/pages\/cylweb\/index' \}\);/);
});

test('the web-view shows the served cylweb example, and its scripts load', async () => {
  const { data } = load('pages/cylweb/index.js', {});
  assert.match(read('pages/cylweb/index.wxml'), /<web-view[^>]*src="\{\{url\}\}"/);
  const serve = await import(pathToFileURL(path.join(__dirname, '../../cylweb/example/serve.mjs')).href);
  const server = await serve.cylServe(0);
  try {
    const url = new URL(data.url);
    url.port = server.address().port;
    const page = await fetch(url);
    assert.equal(page.status, 200);
    const scripts = [...(await page.text()).matchAll(/<script src="([^"]+)"/g)].map((match) => match[1]);
    assert.deepEqual(scripts, ['../src/cyl_animated_item.js']);
    for (const script of scripts) {
      const answer = await fetch(new URL(script, url));
      assert.equal(answer.status, 200, script);
      assert.match(answer.headers.get('content-type'), /javascript/);
    }
    assert.equal((await fetch(`${url.origin}/..%2fwechat-miniprogram-cyltabbar%2fpackage.json`)).status, 404, 'nothing outside cylweb');
  } finally {
    server.closeAllConnections();
    server.close();
  }
});
