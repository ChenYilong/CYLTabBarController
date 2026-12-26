// [EN] Source guard of the controller's side of the clearer glass tint and of the bar visibility: node does not load the .ets, so the calls are pinned as text.
//      It sees that the controller passes the live option, dark mode and app tint to the pure functions and builds the modifier from them (the modifier is
//      created in build(), so a change of any of these state values rebuilds it); the colour on a screen is not seen here.
// [CN] 控制器一侧“更通透玻璃着色”与栏可见性的源码守卫：Node 不加载 .ets，因此以文本钉住这些调用。它能看到控制器把实时的选项、深色模式与应用着色传给纯函数，
//      并由此构造修饰器（修饰器在 build() 中创建，故任一状态值变化都会重建）；屏幕上的颜色在这里看不到。
import test from 'node:test';
import assert from 'node:assert/strict';
import { sourceLines } from './cyl-source.mjs';

const lines = sourceLines('CYLTabBarController.ets');
const text = lines.join('\n');

function body(signature) {
  const start = lines.findIndex((line) => line.trim() === signature);
  assert.notEqual(start, -1, signature);
  const end = lines.findIndex((line, index) => index > start && line === '  }');
  return lines.slice(start + 1, end).map((line) => line.trim()).filter((line) => line !== '');
}

// [EN] Every write of the state `name` in the controller, wherever it stands and whatever the operator. [CN] 控制器中对状态 `name` 的每次写入，无论位置与运算符。
function writes(name) {
  return [...text.matchAll(new RegExp(`this\\.${name}\\s*(?:(?![<>]=)[-+*/%&|^?<>]{0,3}=(?!=)|\\+\\+|--)[^\\n]*`, 'g'))].map((match) => match[0]);
}

test('the glass tint helper passes the live option, dark mode and app tint, and the app tint still wins', () => {
  assert.deepEqual(body('private cylGlassTintColor(): ResourceColor | undefined {'), [
    'const tint = cylGlassCapsuleTint(this.cylIsDarkBar(), this.drawsPagesUnderTabBar, this.barTintColor !== undefined);',
    'return tint !== undefined ? tint : this.barTintColor;',
  ]);
});

test('the capsule modifier takes its tint from the helper, in the Liquid Glass branch only', () => {
  const uses = text.match(/new CYLLiquidGlassCapsuleModifier\([^\n]*/g) ?? [];
  assert.equal(uses.length, 1, 'one modifier paints the capsule and the minimized ball');
  for (const use of uses) {
    assert.match(use, /^new CYLLiquidGlassCapsuleModifier\(this\.cylGlassTintColor\(\), /, use);
    assert.match(use, /this\.cylIsDarkBar\(\)\)/, use);
  }
  assert.equal(/CYLLiquidGlassCapsuleModifier\(this\.barTintColor/.test(text), false);
});

test('the bar visibility and the keyboard factor go through the pure functions', () => {
  assert.deepEqual(body('private cylBarVisible(): boolean {'), ['return cylBarShown(this.tabBarHidden, this.scrollHidden, this.keyboardCoversTabBar);']);
  const start = lines.findIndex((line) => line.trim() === 'private cylKeyboardListener: (height: number) => void = (height: number) => {');
  assert.notEqual(start, -1, 'the keyboard listener');
  const end = lines.findIndex((line, index) => index > start && line === '  };');
  const listener = lines.slice(start + 1, end).map((line) => line.trim()).filter((line) => line !== '');
  const stores = 'this.keyboardCoversTabBar = cylKeyboardCoversTabBar(height, this.cylKeyboardMovesPage);';
  assert.ok(listener.includes(stores), 'the listener stores the predicate');
  assert.deepEqual(writes('keyboardCoversTabBar'), [stores], 'nothing else in the controller writes it');
  assert.ok(listener.indexOf('this.cylKeyboardMovesPage = this.cylReadKeyboardMovesPage();') === listener.indexOf(stores) - 1, 'the listener reads the mode before it');
  assert.ok(body('private cylReadKeyboardMovesPage(): boolean {').includes('return cylKeyboardMovesPage(this.getUIContext().getKeyboardAvoidMode());'), 'the mode is read from the window');
  assert.equal(/!this\.keyboardCoversTabBar/.test(body('private cylBarVisible(): boolean {').join('\n')), false);
});

// [EN] Issue list #63 and #64; what is on the screen is tested on the device (CYLKeyboardTabBar.test.ets). [CN] 问题清单 #63 与 #64；屏幕上的结果在设备上测试（CYLKeyboardTabBar.test.ets）。
test('no bar above the keyboard: it keeps its place in a page that is moved, and a node around the row is hidden, so the container does not slide', () => {
  assert.deepEqual(body('private cylContainerSafeAreaTypes(): SafeAreaType[] {'), [
    'const types: SafeAreaType[] = this.cylGlassFloats() ? [] : [SafeAreaType.SYSTEM];',
    'if (this.cylKeyboardMovesPage) {',
    'types.push(SafeAreaType.KEYBOARD);',
    '}',
    'return types;',
  ]);
  assert.deepEqual(writes('cylKeyboardHidesTabBar'), ['this.cylKeyboardHidesTabBar = shown;', 'this.cylKeyboardHidesTabBar = shown;'], 'later and at once, in the height listener only');
  assert.match(text, /\n\s*\.id\('cyl-tab-bar'\)\n\s*\}\n\s*\.visibility\(this\.cylKeyboardHidesTabBar \? Visibility\.Hidden : Visibility\.Visible\)\n\s*\}\n/, 'on the node around the row, not in the chain of the row');
  assert.equal((text.match(/\.expandSafeArea\(this\.cylContainerSafeAreaTypes\(\), /g) ?? []).length, 1, 'on the container');
});

// [EN] ArkUI lays out a resized page right after the event and before the next frame writes the state. [CN] ArkUI 在该事件之后立即为缩小的页面布局，早于下一帧写入状态。
test('the height event writes the hidden state at once, and the avoid area of the keyboard is only the way back', () => {
  const listener = (signature) => {
    const start = lines.findIndex((line) => line.trim() === signature);
    assert.notEqual(start, -1, signature);
    return lines.slice(start + 1, lines.findIndex((line, index) => index > start && line === '  };')).map((line) => line.trim()).filter((line) => line !== '');
  };
  assert.deepEqual(listener('private cylKeyboardHeightListener: (height: number) => void = (height: number) => {'), [
    'this.cylKeyboardListener(height);',
    'if (height > 0) {',
    'this.getUIContext().animateTo({ duration: 0 }, () => {});',
    '}',
  ]);
  assert.deepEqual(listener('private cylAvoidAreaListener: (options: window.AvoidAreaOptions) => void = (options: window.AvoidAreaOptions) => {'), [
    'if (options.type !== window.AvoidAreaType.TYPE_KEYBOARD || options.area.bottomRect.height > 0 || !this.cylKeyboardShown) {',
    'return;',
    '}',
    'if (this.cylKeyboardMovesPage) {',
    'this.cylWindowListener();',
    '} else {',
    'this.cylReadKeyboardAgain();',
    '}',
  ]);
  for (const [event, listener] of [['keyboardHeightChange', 'cylKeyboardHeightListener'], ['avoidAreaChange', 'cylAvoidAreaListener'], ['windowEvent', 'cylWindowListener']]) {
    assert.ok(text.includes(`found.on('${event}', this.${listener});`), `${event} is followed`);
    assert.ok(body('private cylRemoveKeyboardListener(): void {').includes(`this.cylKeyboardWindow?.off('${event}', this.${listener});`), `${event} is removed`);
  }
});

// [EN] getLastWindow gives the top window of the app, which can be a sub-window above the page. [CN] getLastWindow 返回 App 最上层的窗口，它可能是页面上方的子窗口。
test('the controller listens to its own window: found by name, the top window of the app only as the fallback', () => {
  assert.deepEqual(body('private async cylFindOwnWindow(context: Context): Promise<window.Window | undefined> {'), [
    'try {',
    'const name = this.getUIContext().getWindowName();',
    'if (name !== undefined) {',
    'return window.findWindow(name);',
    '}',
    '} catch (error) {',
    '}',
    'try {',
    'return await window.getLastWindow(context);',
    '} catch (error) {',
    'return undefined;',
    '}',
  ]);
  assert.equal((text.match(/getLastWindow\(/g) ?? []).length, 1, 'nothing else in the controller asks for the top window');
  const observe = body('private cylObserveKeyboard(): void {');
  const found = observe.indexOf('this.cylFindOwnWindow(context).then((found: window.Window | undefined) => {');
  assert.ok(found >= 0, 'the listeners are attached to it');
  assert.ok(observe.indexOf('const area = found.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);') > found, 'the height of the gesture bar comes from it');
});

test('a keyboard found by reading the window is read again, and every timer of the keyboard ends with a height event and with the controller', () => {
  const block = (start, end) => { const from = lines.findIndex((line) => line.trim() === start); assert.notEqual(from, -1, start); return lines.slice(from + 1, lines.findIndex((line, index) => index > from && line === end)).map((line) => line.trim()); };
  // [EN] A window event only brings the bar back; a window that cannot be read any more counts as no keyboard. [CN] 窗口事件只会恢复 TabBar；无法再读取的窗口视为没有键盘。
  assert.deepEqual(block('private cylWindowListener: () => void = () => {', '  };'), ['if (this.cylKeyboardShown && this.cylReadKeyboardHeight() === 0) {', 'this.cylKeyboardListener(0);', '}']);
  assert.deepEqual(block('private cylReadKeyboardHeight(): number {', '  }').filter((line) => line !== ''), [
    'try {',
    'return this.cylKeyboardWindow?.getWindowAvoidArea(window.AvoidAreaType.TYPE_KEYBOARD).bottomRect.height ?? 0;',
    '} catch (error) {',
    'return 0;',
    '}',
  ]);
  assert.deepEqual(block('private cylReadKeyboardAgain(): void {', '  }'), ['clearTimeout(this.cylKeyboardReadTimer);', 'this.cylKeyboardReadTimer = setTimeout(this.cylWindowListener, CYLKeyboardAnimationDuration);']);
  const observe = body('private cylObserveKeyboard(): void {');
  const first = observe.indexOf('const height = this.cylReadKeyboardHeight();');
  assert.deepEqual(observe.slice(first, first + 5), ['const height = this.cylReadKeyboardHeight();', 'if (height > 0) {', 'this.cylKeyboardListener(height);', 'this.cylReadKeyboardAgain();', '}'], 'a keyboard that is up already is read once');
  const height = block('private cylKeyboardListener: (height: number) => void = (height: number) => {', '  };');
  for (const timer of ['cylKeyboardTimer', 'cylKeyboardReadTimer']) {
    assert.ok(height.includes(`clearTimeout(this.${timer});`), `${timer}: a height event`);
    assert.ok(body('private cylRemoveKeyboardListener(): void {').includes(`clearTimeout(this.${timer});`), `${timer}: the controller goes`);
  }
});

test('the hit layers: for every Liquid Glass bar, with the pages under it or not, as large as the capsule or the ball and as the raised part of the plus button, under the container; they keep a touch from the pages, not from the containers around the controller', () => {
  const start = lines.findIndex((line) => line === '        if (this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass) {');
  assert.notEqual(start, -1, 'the style alone shows the layers');
  const end = lines.findIndex((line, index) => index > start && line === '        }');
  assert.deepEqual(lines.slice(start + 1, end).map((line) => line.trim()), [
    'Column()',
    '.width(this.cylBallWidth)',
    '.height(this.cylBallHeight)',
    '.position({ left: this.cylBallX - this.cylRootX, bottom: this.cylGlassBarBottom() })',
    '.hitTestBehavior(HitTestMode.Default)',
    '.visibility(this.cylKeyboardHidesTabBar ? Visibility.None : Visibility.Visible)',
    ".id('cyl-glass-ball-hit')",
    'if (this.plusButton !== undefined && !this.glassCollapsed) {',
    'Column()',
    '.width(this.plusButton.imageSize ?? 54)',
    '.height(cylRaisedHeight(this.cylBallY, this.cylPlusImageTop(), this.plusButton.imageSize ?? 54))',
    '.position({',
    'left: this.cylPlusImageX - this.cylRootX,',
    'bottom: this.cylGlassBarBottom() + this.cylBallHeight + Math.max(0, this.cylBallY - this.cylPlusImageTop() - (this.plusButton.imageSize ?? 54)),',
    '})',
    '.hitTestBehavior(HitTestMode.Default)',
    '.visibility(this.cylKeyboardHidesTabBar ? Visibility.None : Visibility.Visible)',
    ".id('cyl-glass-plus-hit')",
    '}',
  ]);
  const container = lines.findIndex((line) => line.trim() === ".id('cyl-tab-bar-container')");
  assert.ok(start < container, 'the layer is declared before (under) the container');
  // [EN] The container and the layers share one distance from the bottom. The container floats by `position` over pages that end at the bar, and the area ArkUI reports leaves that out, so a layer
  //      placed from the reported height would lie on what is above the controller. [CN] 容器与图层使用同一个到底部的距离。页面止于 TabBar 之上时，容器通过 `position` 悬浮，而 ArkUI 报告的区域不包含它，
  //      因此按报告的高度放置的图层会盖在控制器上方的内容上。
  assert.equal(lines.filter((line) => line.trim() === 'bottom: this.cylGlassBarBottom(),').length, 1, 'the padding of the container');
  assert.deepEqual(body('private cylGlassBarBottom(): number {'), ['return Math.max(4, CYLLiquidGlassTokens.BAR_BOTTOM_MARGIN - this.glassGestureBarHeight);']);
  // [EN] The image is moved by `offset` exactly when its title is not aligned; the reported area leaves `offset` out as well, so the layer adds it under the same condition.
  // [CN] 标题不对齐时，图片才通过 `offset` 移动；报告的区域同样不包含 `offset`，因此图层在同一条件下加上它。
  assert.deepEqual(body('private cylPlusImageTop(): number {'), ['return this.cylPlusImageY + (this.cylPlusAlignsTitle() ? 0 : (this.plusButton?.centerYOffset ?? 0));']);
  assert.equal(lines.filter((line) => line.trim() === '.offset({ y: this.cylPlusAlignsTitle() || this.cylInBall(CYLPlusButtonPageIndex) ? 0 : (this.plusButton?.centerYOffset ?? 0) })').length, 1, 'the offset of the image');
  assert.equal(text.includes('CYLLiquidGlassContainerModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass, this.cylGlassFloats())'), true, 'the container modifier takes no ball argument: it stays touch-transparent');
});

// [EN] Where the one write stands (the Row's area change, the controller's) is pinned in CYLCapsuleFillWiring.test.mjs. [CN] 唯一写入所在的位置（Row 的与控制器的区域变化）由 CYLCapsuleFillWiring.test.mjs 钉住。
test('the ball position and the left edge of the controller have one write each in the whole controller', () => {
  for (const [name, axis] of [['cylBallX', 'x'], ['cylBallY', 'y'], ['cylPlusImageX', 'x'], ['cylPlusImageY', 'y'], ['cylRootX', 'x']]) {
    assert.deepEqual(writes(name), [`this.${name} = Number(area.globalPosition.${axis});`]);
  }
  assert.deepEqual([...writes('cylBallWidth'), ...writes('cylBallHeight')], ['this.cylBallWidth = Number(area.width);', 'this.cylBallHeight = Number(area.height);']);
});
