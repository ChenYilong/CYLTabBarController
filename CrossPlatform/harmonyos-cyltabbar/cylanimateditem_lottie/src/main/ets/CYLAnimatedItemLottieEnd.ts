/**
 * [EN] Reports one end for each pass of a @ohos/lottie `AnimationItem`. A frame that arrives before lottie has handled
 *      the end of a play-once pass schedules the end again, so `complete` is posted twice. `_play` is posted whenever a
 *      paused animation starts again (also by the app's own calls on the item), which arms the next report. lottie
 *      posts `_play` but leaves it out of its typed event names.
 *      The end is reported one timer turn later, after a second end that lottie has scheduled, so that one cannot stop a pass
 *      the app starts in `ended`; a pass started before that turn drops it.
 * [CN] @ohos/lottie 的 `AnimationItem` 每一遍只上报一次结束。lottie 处理完单次播放的结束之前如果又来了一帧，结束会被再次安排，
 *      因此 `complete` 发出两次。暂停的动画重新开始时（App 自己在该对象上调用时也一样）会发出 `_play`，从而开启下一次上报。
 *      lottie 会发出 `_play`，但其类型声明的事件名中没有它。结束在下一个定时器回合上报，排在 lottie 已安排的第二次结束之后，
 *      因此后者不会停住 App 在 `ended` 中开始的一遍；在该回合之前开始的新一遍会取消这次上报。
 */
export function cylLottieOneEndPerPass(listen: (event: string, callback: () => void) => void, ended: () => void,
  later: (run: () => void) => void = (run: () => void) => {
    setTimeout(run, 0);
  }): void {
  let reported: boolean = false;
  let pass: number = 0;
  listen('_play', () => {
    reported = false;
    pass += 1;
  });
  listen('complete', () => {
    if (!reported) {
      reported = true;
      const finished: number = pass;
      later(() => {
        if (finished === pass) {
          ended();
        }
      });
    }
  });
}
