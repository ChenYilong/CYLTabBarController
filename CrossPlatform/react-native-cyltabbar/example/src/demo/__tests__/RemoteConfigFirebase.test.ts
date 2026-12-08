/**
 * Tests of the demo's Firebase SDK source (src/demo/RemoteConfigFirebase.ts): only remote values count, nothing published keeps the defaults,
 * and without React Native Firebase configured (no google-services.json; no native module in Jest) there is no source.
 * 演示的 Firebase SDK 来源的测试：只计远程值，没有发布内容时保留默认值；未配置 React Native Firebase（没有 google-services.json；Jest 中没有原生模块）时没有该来源。
 */
import { describe, expect, it } from '@jest/globals';

import { firebaseSourceIfConfigured, remoteValuesOf } from '../RemoteConfigFirebase';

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
});
