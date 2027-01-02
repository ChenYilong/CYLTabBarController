// [EN] Whether an item's animation counts as playing, for `cyl.animation.didStop` after `stopAnimation()`: iOS posts it only when
//      the item was playing. Kept by the item itself, since an own `animationBuilder` and a file still loading have no player.
//      A pause does not change it. Plain TypeScript, unit-tested on Node (`test/CYLAnimatedItemPlayState.test.mjs`).
// [CN] 条目的动画是否视为正在播放，用于 `stopAnimation()` 之后的 `cyl.animation.didStop`：iOS 只在条目正在播放时发出。
//      由条目自己记录，因为自定义 `animationBuilder` 与仍在加载的文件没有播放器。暂停不改变它。纯 TypeScript，在 Node 上做单元测试。

export class CYLAnimatedItemPlayState {
  /** [EN] A pass started and has not been stopped, deselected, ended or failed. [CN] 一遍播放已开始，且未被停住、取消选中、结束或失败。 */
  playing: boolean = false;

  /** [EN] A pass may start; `animates` false means nothing can play. [CN] 一遍播放可能开始；`animates` 为 false 表示没有可播放的内容。 */
  start(animates: boolean): void {
    this.playing = animates;
  }

  /** [EN] Nothing plays any more; true when something was playing. [CN] 不再播放；此前正在播放时返回 true。 */
  end(): boolean {
    const was: boolean = this.playing;
    this.playing = false;
    return was;
  }
}
