/**
 * [EN] The engine components (the optional packages cyl-lottie / cyl-pag / cyl-rive / cyl-svga) document their methods as
 *      `cyl_play`, `cyl_playFromStart`…, and an app may have any version of them installed; a component of your own may use the
 *      `cylPlay` form. The item calls every engine through `cylEngineMethod`, so both forms work.
 * [CN] 引擎组件（可选包 cyl-lottie / cyl-pag / cyl-rive / cyl-svga）文档中的方法名是 `cyl_play`、`cyl_playFromStart` 等，应用可能
 *      安装任意版本；自定义组件也可能使用 `cylPlay` 形式。条目通过 `cylEngineMethod` 调用引擎，两种写法都可用。
 */
const CYL_PACKAGE_METHOD_NAMES = {
  cylPlay: 'cyl_play',
  cylPause: 'cyl_pause',
  cylStop: 'cyl_stop',
  cylRest: 'cyl_rest',
  cylPlayFromStart: 'cyl_playFromStart',
  cylSetProgress: 'cyl_setProgress',
  cylGoToAndStop: 'cyl_goToAndStop',
  cylLottieAnimation: 'cyl_animation',
}

/** [EN] The engine's method `name`, bound to it, in either form; null when the engine has neither. [CN] 引擎的 `name` 方法（任一写法，已绑定引擎）；都没有时返回 null。 */
function cylEngineMethod(engine, name) {
  if (!engine) return null
  const method = [name, CYL_PACKAGE_METHOD_NAMES[name]].find((key) => typeof engine[key] === 'function')
  return method ? (...args) => engine[method](...args) : null
}

module.exports = { cylEngineMethod }
