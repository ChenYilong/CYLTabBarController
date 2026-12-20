import { describe, it, expect } from '@ohos/hypium';
import { cylIconRenderingMode, cylStaticIconTintColor, cylIconFillColorOf, CYLFlatDesignTintColor, CYLFlatDesignUnselectedColor, cylTabBarBackgroundColor,
  CYLFlatDesignDarkBackgroundColor } from 'cyl-tab-bar-controller';
import { cylAnimatedItemContrast } from 'cyl-animated-item';

/**
 * [EN] The tint of a static tab icon (docs/Tab-Item-Colors.md, #787): a template icon takes the bar's selected / unselected tint without
 *      explicit icon colors (flat style: system blue / gray), an explicit icon color wins, an original icon is never tinted, and the
 *      automatic mode (the default) tints only with an explicit color.
 * [CN] 静态 Tab 图标的着色：模板图标在没有显式图标颜色时取 TabBar 的选中 / 未选中着色（扁平样式：系统蓝 / 灰），显式图标颜色优先，
 *      original 图标从不着色，automatic（默认）只有显式颜色时才着色。
 */
export default function cylIconRenderingModeTest() {
  describe('CYLIconRenderingMode', () => {
    it('normalizes the mode: case-insensitive, unknown is automatic', 0, () => {
      expect(cylIconRenderingMode('template')).assertEqual('template');
      expect(cylIconRenderingMode('Template')).assertEqual('template');
      expect(cylIconRenderingMode('ORIGINAL')).assertEqual('original');
      expect(cylIconRenderingMode('automatic')).assertEqual('automatic');
      expect(cylIconRenderingMode('bogus')).assertEqual('automatic');
      expect(cylIconRenderingMode(undefined)).assertEqual('automatic');
    });

    it('template without icon colors: the selected icon is the selected tint, the unselected one the unselected tint', 0, () => {
      expect(cylStaticIconTintColor('template', undefined, CYLFlatDesignTintColor)).assertEqual(CYLFlatDesignTintColor);
      expect(cylStaticIconTintColor('template', undefined, CYLFlatDesignUnselectedColor)).assertEqual(CYLFlatDesignUnselectedColor);
    });

    it('template with an explicit icon color: the explicit color wins', 0, () => {
      expect(cylStaticIconTintColor('template', '#FF2D55', CYLFlatDesignTintColor)).assertEqual('#FF2D55');
    });

    it('original: never tinted, even with an explicit icon color', 0, () => {
      expect(cylStaticIconTintColor('original', undefined, CYLFlatDesignTintColor)).assertEqual('');
      expect(cylStaticIconTintColor('original', '#FF2D55', CYLFlatDesignTintColor)).assertEqual('');
    });

    it('automatic (and unset): tinted only by an explicit icon color', 0, () => {
      expect(cylStaticIconTintColor('automatic', undefined, CYLFlatDesignTintColor)).assertEqual('');
      expect(cylStaticIconTintColor(undefined, undefined, CYLFlatDesignTintColor)).assertEqual('');
      expect(cylStaticIconTintColor(undefined, '#FF2D55', CYLFlatDesignTintColor)).assertEqual('#FF2D55');
    });

    it('FlatDesign unselected (D2): an unset mode without an icon color takes the unselected tint; original and an explicit color still win', 0, () => {
      expect(cylStaticIconTintColor(undefined, undefined, CYLFlatDesignUnselectedColor, true)).assertEqual(CYLFlatDesignUnselectedColor);
      expect(cylStaticIconTintColor('automatic', undefined, CYLFlatDesignUnselectedColor, true)).assertEqual(CYLFlatDesignUnselectedColor);
      expect(cylStaticIconTintColor('original', undefined, CYLFlatDesignUnselectedColor, true)).assertEqual('');
      expect(cylStaticIconTintColor(undefined, '#FF2D55', CYLFlatDesignUnselectedColor, true)).assertEqual('#FF2D55');
    });

    it('classic bar background (D3): unset follows the color mode, a set color is kept', 0, () => {
      expect(cylTabBarBackgroundColor('', false)).assertEqual('#F8F8F8');
      expect(cylTabBarBackgroundColor('', true)).assertEqual(CYLFlatDesignDarkBackgroundColor);
      expect(cylTabBarBackgroundColor('#336699', true)).assertEqual('#336699');
    });

    it('dark mode: the unselected colors the gallery passes read at least 3:1 on the dark bars', 0, () => {
      // [EN] Template icons in the gallery take these colors (pages/GalleryScene.ets): classic '#808080' and FlatDesign on '#1C1C1E'. [CN] 场景展示中的模板图标取这些颜色（pages/GalleryScene.ets）：经典样式 '#808080'、扁平样式，背景为 '#1C1C1E'。
      const bar: string = cylTabBarBackgroundColor('', true) as string;
      expect(bar).assertEqual('#1C1C1E');
      expect(cylAnimatedItemContrast('#808080', bar) >= 3).assertTrue();
      expect(cylAnimatedItemContrast(CYLFlatDesignUnselectedColor as string, CYLFlatDesignDarkBackgroundColor) >= 3).assertTrue();
    });

    it('fill color: the tint for a tinted icon (SVG fill art), none for an untinted one', 0, () => {
      expect(cylIconFillColorOf('#FF2D55')).assertEqual('#FF2D55');
      expect(cylIconFillColorOf(0xFF9500)).assertEqual(0xFF9500);
      expect(cylIconFillColorOf('')).assertEqual(undefined);
      expect(cylIconFillColorOf(cylStaticIconTintColor('original', '#FF2D55', CYLFlatDesignTintColor))).assertEqual(undefined);
      expect(cylIconFillColorOf(cylStaticIconTintColor('automatic', undefined, CYLFlatDesignTintColor))).assertEqual(undefined);
      expect(cylIconFillColorOf(cylStaticIconTintColor('template', '#FF2D55', CYLFlatDesignTintColor))).assertEqual('#FF2D55');
    });
  });
}
