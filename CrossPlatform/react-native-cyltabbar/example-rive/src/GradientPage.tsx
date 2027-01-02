// [EN] The moving day / night gradient behind a page (docs/instructions/examples.md, "Liquid Glass first ... over a moving
// day / night gradient"): the glass tab bar shows it through. The wave moves the gradient layer, not its colors; it stands
// still while Reduce Motion is on.
// [CN] 页面背后流动的日夜渐变（docs/instructions/examples.md）：玻璃 TabBar 透出它。波浪移动渐变图层而非颜色；「减弱动态效果」开启时静止。
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { AccessibilityInfo, Animated, AppState, Easing, StyleSheet, useColorScheme, useWindowDimensions, View } from 'react-native';

const LIGHT = 'linear-gradient(to bottom right, #A6FFE8, #AFDCD9, #B8B8C9)';
const DARK = 'linear-gradient(to bottom right, #00033F, #002F55, #005B6B)';

export function GradientPage({ children }: Readonly<{ children?: ReactNode }>) {
  const dark = useColorScheme() === 'dark';
  const { width } = useWindowDimensions();
  const wave = useRef(new Animated.Value(0.5)).current;
  // Unknown until read, so that the wave never starts before Reduce Motion is known. 读取前未知，避免在此之前开始流动。
  const [still, setStill] = useState(true);
  const [active, setActive] = useState(AppState.currentState !== 'background');

  useEffect(() => {
    let received = false;
    AccessibilityInfo.isReduceMotionEnabled()
      .then((value) => {
        if (!received) setStill(value);
      })
      .catch(() => {
        if (!received) setStill(false);
      });
    const motion = AccessibilityInfo.addEventListener('reduceMotionChanged', (value) => {
      received = true;
      setStill(value);
    });
    const state = AppState.addEventListener('change', (next) => setActive(next === 'active'));
    return () => {
      received = true;
      motion.remove();
      state.remove();
    };
  }, []);

  useEffect(() => {
    if (still || !active) return undefined;
    const move = (toValue: number) =>
      Animated.timing(wave, { toValue, duration: 4000, easing: Easing.inOut(Easing.sin), useNativeDriver: true });
    const loop = Animated.loop(Animated.sequence([move(1), move(0)]));
    wave.setValue(0);
    loop.start();
    return () => loop.stop();
  }, [still, active, wave]);

  return (
    <View style={styles.page}>
      <Animated.View
        pointerEvents="none"
        style={[
          styles.layer,
          { left: -width / 2, width: width * 2, backgroundImage: dark ? DARK : LIGHT },
          { transform: [{ translateX: wave.interpolate({ inputRange: [0, 1], outputRange: [-width / 2, width / 2] }) }] },
        ]}
      />
      {children}
    </View>
  );
}

const styles = StyleSheet.create({
  page: { flex: 1, overflow: 'hidden' },
  layer: { position: 'absolute', top: 0, bottom: 0 },
});
