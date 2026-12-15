// [EN] Unit tests of the HarmonyOS demo's Firebase REST part (entry/src/main/ets/demo/remoteconfig/CYLFirebaseRest.ts). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/entry/test/*.test.mjs
// [CN] 鸿蒙演示 Firebase REST 部分的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/entry/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const rest = await import('../src/main/ets/demo/remoteconfig/CYLFirebaseRest.ts');
const logic = await import('../src/main/ets/demo/remoteconfig/CYLRemoteConfigSkinLogic.ts');
const web = { projectId: 'demo-project', apiKey: 'AIza-test', appId: '1:123:web:abc' };

test('the settings need the three values and a Web app id', () => {
  assert.deepEqual(rest.cylFirebaseWebConfigOf(JSON.stringify({ ...web, authDomain: 'x' })), web);
  assert.equal(rest.cylFirebaseWebConfigOf(JSON.stringify({ ...web, appId: '1:123:android:abc' })), undefined, 'an Android app id');
  assert.equal(rest.cylFirebaseWebConfigOf(JSON.stringify({ projectId: 'p', appId: '1:1:web:1' })), undefined, 'no API key');
  assert.equal(rest.cylFirebaseWebConfigOf('not json'), undefined);
  assert.equal(rest.cylFirebaseWebConfigOf(undefined), undefined, 'no file');
});

test('the request is the SDKs\' fetch call, with the key in a header', () => {
  const request = rest.cylFirebaseFetchRequest(web, 'i'.repeat(22));
  assert.equal(request.url, 'https://firebaseremoteconfig.googleapis.com/v1/projects/demo-project/namespaces/firebase:fetch');
  assert.equal(request.headers['X-Goog-Api-Key'], 'AIza-test');
  assert.equal(request.headers['Referer'], undefined);
  assert.deepEqual(JSON.parse(request.body), { appId: '1:123:web:abc', appInstanceId: 'i'.repeat(22), sdkVersion: 'cyl-remote-config-demo-harmonyos' });
  assert.equal(rest.cylFirebaseFetchRequest(web, 'x', 'https://example.com/').headers['Referer'], 'https://example.com/');
  const restricted = rest.cylFirebaseWebConfigOf(JSON.stringify({ ...web, referer: 'https://chenyilong1010.web.app/' }));
  assert.equal(rest.cylFirebaseFetchRequest(restricted, 'x').headers['Referer'], 'https://chenyilong1010.web.app/', "the settings' referer");
  assert.match(rest.cylRandomInstanceId(), /^[A-Za-z0-9]{22}$/);
});

test('an answer becomes the skin overlay; nothing published or an HTTP error keeps the defaults', () => {
  const template = readFileSync(new URL('../src/main/resources/rawfile/RemoteConfigDemo/template.json', import.meta.url), 'utf8');
  const entries = logic.cylValuesFromTemplate(template);
  const values = rest.cylValuesFromFetchAnswer(200, JSON.stringify({ entries, state: 'UPDATE' }));
  assert.equal(logic.cylOverlayOf(values, 2).skin, 'campaign');
  assert.throws(() => rest.cylValuesFromFetchAnswer(200, '{"state":"NO_TEMPLATE"}'), /NO_TEMPLATE/);
  assert.throws(() => rest.cylValuesFromFetchAnswer(403, '{"error":{"status":"PERMISSION_DENIED"}}'), /HTTP 403/);
});
