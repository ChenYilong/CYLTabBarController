// [EN] A released drag springs back as fast as on iOS (CYLAnimatedItemView.swift). [CN] 松手后的拖动回弹时长与 iOS 相同。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

test('a released drag springs back in 200 ms, as iOS', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.match(view, /private cylSpringBack\(\): void \{[^}]*duration: 200, curve: Curve\.EaseOut/);
});
