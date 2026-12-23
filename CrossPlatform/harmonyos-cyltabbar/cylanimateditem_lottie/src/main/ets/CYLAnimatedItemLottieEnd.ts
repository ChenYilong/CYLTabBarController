/**
 * [EN] Reports one end for each pass of a @ohos/lottie `AnimationItem`. A frame that arrives before lottie has handled
 *      the end of a play-once pass schedules the end again, so `complete` is posted twice. `_play` is posted whenever a
 *      paused animation starts again (also by the app's own calls on the item), which arms the next report. lottie
 *      posts `_play` but leaves it out of its typed event names.
 * [CN] @ohos/lottie 的 `AnimationItem` 每一遍只上报一次结束。lottie 处理完单次播放的结束之前如果又来了一帧，结束会被再次安排，
 *      因此 `complete` 发出两次。暂停的动画重新开始时（App 自己在该对象上调用时也一样）会发出 `_play`，从而开启下一次上报。
 *      lottie 会发出 `_play`，但其类型声明的事件名中没有它。
 */
export function cylLottieOneEndPerPass(listen: (event: string, callback: () => void) => void, ended: () => void): void {
  let reported: boolean = false;
  listen('_play', () => {
    reported = false;
  });
  listen('complete', () => {
    if (!reported) {
      reported = true;
      ended();
    }
  });
}
