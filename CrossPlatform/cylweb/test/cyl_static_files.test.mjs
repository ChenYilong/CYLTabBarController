// [EN] The example server serves only the files it lists: a request cannot name a path outside them.
// [CN] 示例服务器只提供它列出的文件：请求无法指定列表之外的路径。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { cylServe, cylStaticFiles } from '../example/serve.mjs';

function status(port, path) {
  return new Promise((resolve, reject) => {
    http.get({ host: '127.0.0.1', port, path }, (response) => { response.resume(); resolve(response.statusCode); }).on('error', reject);
  });
}

test('the listed files are the src and example files, keyed by URL path, with no `..` in a key', async () => {
  const files = await cylStaticFiles();
  assert.ok(files.has('/src/cyl_animated_item.js'));
  assert.ok(files.has('/example/index.html'));
  for (const key of files.keys()) assert.doesNotMatch(key, /\.\./);
});

test('a request for a path outside the listed files gets 404; a listed file gets 200', async () => {
  const server = await cylServe(0);
  const { port } = server.address();
  try {
    for (const path of ['/../package.json', '/%2e%2e/package.json', '/src/../../package.json', '/package.json']) {
      assert.equal(await status(port, path), 404, path);
    }
    assert.equal(await status(port, '/example/index.html'), 200);
  } finally {
    server.close();
  }
});
