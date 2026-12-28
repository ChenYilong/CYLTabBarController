// [EN] Play all, a speed slider and a loop switch for the tab icon animations (docs/instructions/examples.md), as
// example/src/demo/CYLPlaybackControls.tsx. Shared by example-pag and example-rive; it is not part of the package.
// [CN] Tab 图标动画的「全部播放」、倍速滑块与循环开关（docs/instructions/examples.md），同 example/src/demo/CYLPlaybackControls.tsx。
// 由 example-pag 与 example-rive 共用；不属于发布的包。
import { useRef } from 'react';
import { PanResponder, Pressable, StyleSheet, Switch, Text, View } from 'react-native';

const MINIMUM = 0.25;
const MAXIMUM = 3;

/** [EN] In range, in steps of 0.05. [CN] 限制范围，步长 0.05。 */
function clamped(speed: number): number {
  return Math.min(MAXIMUM, Math.max(MINIMUM, Math.round(speed * 20) / 20));
}

export type Playback = Readonly<{
  speed: number;
  loops: boolean;
  onSpeed: (speed: number) => void;
  onLoops: (loops: boolean) => void;
  onPlayAll: () => void;
}>;

export type PlaybackControlsProps = Playback & Readonly<{ chinese: boolean; dark?: boolean }>;

/** [EN] `marginHorizontal`: the card's side margin on the page that shows it. [CN] `marginHorizontal`：卡片在所在页面上的左右外边距。 */
export function PlaybackControlsCard({ speed, loops, onSpeed, onLoops, onPlayAll, chinese, dark = false, marginHorizontal }: PlaybackControlsProps & Readonly<{ marginHorizontal: number }>) {
  // [EN] The slider's left edge (from the touch that lands on it) and width. [CN] 滑块左边缘（取自落点触摸）与宽度。
  const frame = useRef({ left: 0, width: 1 });
  // [EN] Where the touch landed, to tell a tap from a drag. [CN] 落点位置，用于区分点按与拖动。
  const down = useRef({ x: 0, y: 0 });
  const change = useRef(onSpeed);
  change.current = onSpeed;
  const touch = (pageX: number) => change.current(clamped(MINIMUM + ((pageX - frame.current.left) / frame.current.width) * (MAXIMUM - MINIMUM)));
  // [EN] Claimed only for a horizontal drag, so that a vertical one scrolls the page. 仅横向拖动时接管，纵向拖动仍滚动页面。
  const responder = useRef(
    PanResponder.create({
      onMoveShouldSetPanResponder: (_event, gesture) => Math.abs(gesture.dx) > 5 && Math.abs(gesture.dx) > Math.abs(gesture.dy),
      onPanResponderGrant: (event) => touch(event.nativeEvent.pageX),
      onPanResponderMove: (event) => touch(event.nativeEvent.pageX),
    }),
  ).current;
  const fraction = (speed - MINIMUM) / (MAXIMUM - MINIMUM);
  const color = { color: dark ? '#FFFFFF' : '#000000' };
  const playAll = chinese ? '全部播放' : 'Play all';
  const speedName = chinese ? '倍速' : 'Speed';
  const loopName = chinese ? '循环播放' : 'Loop';
  return (
    <View style={[styles.card, { backgroundColor: dark ? '#1C1C1E' : '#F2F2F7', marginHorizontal }]}>
      <Pressable accessibilityRole="button" accessibilityLabel={playAll} onPress={onPlayAll} style={styles.row}>
        <Text style={styles.button}>{playAll}</Text>
      </Pressable>
      <View style={styles.row}>
        <Text style={[styles.text, color]} accessibilityElementsHidden importantForAccessibility="no-hide-descendants">{speedName}</Text>
        <View
          style={styles.slider}
          onLayout={(event) => {
            frame.current.width = Math.max(1, event.nativeEvent.layout.width);
          }}
          accessible
          accessibilityRole="adjustable"
          accessibilityLabel={speedName}
          accessibilityValue={{ text: chinese ? `${speed} 倍` : `${speed} times` }}
          accessibilityActions={[{ name: 'increment' }, { name: 'decrement' }]}
          onAccessibilityAction={(event) => onSpeed(clamped(speed + (event.nativeEvent.actionName === 'increment' ? 0.25 : -0.25)))}
          {...responder.panHandlers}
          // [EN] The track and the thumb take no touches, so locationX is measured from the slider. 轨道与滑块不接收触摸，locationX 以滑块为原点。
          onTouchStart={({ nativeEvent: { pageX, pageY, locationX } }) => {
            frame.current.left = pageX - locationX;
            down.current = { x: pageX, y: pageY };
          }}
          // [EN] A tap sets the speed; a scroll cancels the touch instead of ending it. 点按设置倍速；滚动页面时触摸被取消，不会走到这里。
          onTouchEnd={({ nativeEvent: { pageX, pageY } }) => {
            if (Math.abs(pageX - down.current.x) <= 5 && Math.abs(pageY - down.current.y) <= 5) touch(pageX);
          }}
        >
          <View pointerEvents="none" style={styles.track} />
          <View pointerEvents="none" style={[styles.thumb, { left: `${fraction * 100}%` }]} />
        </View>
        <Text style={[styles.value, color]} accessibilityElementsHidden importantForAccessibility="no-hide-descendants">{`${speed}×`}</Text>
      </View>
      <View style={styles.row}>
        <Text style={[styles.text, color]} accessibilityElementsHidden importantForAccessibility="no-hide-descendants">{loopName}</Text>
        <Switch value={loops} onValueChange={onLoops} accessibilityLabel={loopName} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  card: { borderRadius: 14, paddingHorizontal: 16, marginTop: 16 },
  row: { minHeight: 48, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
  button: { color: '#0A84FF', fontSize: 17, fontWeight: '600' },
  text: { fontSize: 16 },
  value: { fontSize: 16, width: 52, textAlign: 'right' },
  slider: { flex: 1, height: 44, marginHorizontal: 16, justifyContent: 'center' },
  track: { height: 4, borderRadius: 2, backgroundColor: '#8E8E93' },
  thumb: { position: 'absolute', width: 24, height: 24, marginLeft: -12, borderRadius: 12, backgroundColor: '#FFFFFF', borderWidth: 1, borderColor: '#8E8E93' },
});
