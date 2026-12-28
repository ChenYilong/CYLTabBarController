// [EN] This example's playback card: the shared one (../../example-shared) with this page's side margin.
// [CN] 本示例的播放控制卡片：共用实现（../../example-shared）加本页面的左右外边距。
import { PlaybackControlsCard, type PlaybackControlsProps } from '../../example-shared/PlaybackControls';

export type { Playback } from '../../example-shared/PlaybackControls';

export function PlaybackControls(props: PlaybackControlsProps) {
  return <PlaybackControlsCard {...props} marginHorizontal={16} />;
}
