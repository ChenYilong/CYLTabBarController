/**
 * Tests of the demo's Firebase SDK source (src/demo/RemoteConfigFirebase.ts): only remote values count, nothing published keeps the defaults,
 * and without React Native Firebase configured (no google-services.json; no native module in Jest) there is no source.
 * 演示的 Firebase SDK 来源的测试：只计远程值，没有发布内容时保留默认值；未配置 React Native Firebase（没有 google-services.json；Jest 中没有原生模块）时没有该来源。
 */
import { describe, expect, it } from '@jest/globals';

import { firebaseSourceIfConfigured, iosFirebaseSourceIfConfigured, remoteValuesOf } from '../RemoteConfigFirebase';

const value = (text: string, source: string) => ({ asString: () => text, getSource: () => source });

describe('the Firebase SDK source', () => {
  it('takes only the values the server sent', () => {
    expect(remoteValuesOf({ CYLTabBarControllerThemeIdentifier: value('Dark', 'remote'), local: value('x', 'default') })).toEqual({
      CYLTabBarControllerThemeIdentifier: 'Dark',
    });
  });

  it('treats nothing published as an error, so the defaults stay', () => {
    expect(() => remoteValuesOf({ local: value('x', 'static') })).toThrow('nothing published');
  });

  it('is absent without a configured Firebase', () => {
    expect(firebaseSourceIfConfigured()).toBeUndefined();
  });

  it('on iOS, is absent without the app module or without a default app', () => {
    expect(iosFirebaseSourceIfConfigured(undefined)).toBeUndefined();
    const native = { isConfigured: () => false, fetchAndActivate: async () => ({}), startListening: () => {}, stopListening: () => {} };
    expect(iosFirebaseSourceIfConfigured(native)).toBeUndefined();
  });

  it('on iOS, returns the remote values and treats nothing published as an error', async () => {
    let values: Record<string, string> = { CYLTabBarControllerThemeIdentifier: 'Dark' };
    const calls: number[][] = [];
    const native = {
      isConfigured: () => true,
      fetchAndActivate: async (interval: number, timeout: number) => {
        calls.push([interval, timeout]);
        return values;
      },
      startListening: () => {},
      stopListening: () => {},
    };
    const source = iosFirebaseSourceIfConfigured(native);
    await expect(source?.fetch()).resolves.toEqual({ CYLTabBarControllerThemeIdentifier: 'Dark' });
    expect(calls[0]?.[1]).toBe(30);
    values = {};
    await expect(source?.fetch()).rejects.toThrow('nothing published');
  });

  it('on iOS, forwards real-time updates and stops listening on unsubscribe', () => {
    const listeners: Record<string, (body: { message?: string }) => void> = {};
    let removed = 0;
    let listening = false;
    const native = {
      isConfigured: () => true,
      fetchAndActivate: async () => ({}),
      startListening: () => { listening = true; },
      stopListening: () => { listening = false; },
    };
    const emitter = {
      addListener: (event: string, listener: (body: { message?: string }) => void) => {
        listeners[event] = listener;
        return { remove: () => { removed += 1; } };
      },
    };
    let updates = 0;
    const stop = iosFirebaseSourceIfConfigured(native, emitter)!.listen(() => { updates += 1; });
    expect(listening).toBe(true);
    listeners.CYLRemoteConfigUpdate?.({});
    expect(updates).toBe(1);
    stop();
    expect(listening).toBe(false);
    expect(removed).toBe(2);
  });
});
