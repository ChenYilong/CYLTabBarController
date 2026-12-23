// [EN] The method names are the iOS names on purpose (`cyl_…`, `tabBarController_…`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称（`cyl_…`、`tabBarController_…`），见 docs/Android-API-Map.md。
// [EN] kotlin:S1133: the deprecated members are the twins of deprecated iOS API, kept until iOS removes them. [CN] kotlin:S1133：已废弃的成员与 iOS 已废弃的 API 对应，在 iOS 移除前保留。
@file:Suppress("FunctionName", "kotlin:S100", "kotlin:S1133")

package com.cyl.tabbar

import android.content.Context
import android.graphics.Rect
import android.graphics.drawable.Drawable
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.TextView
import androidx.annotation.ColorInt
import androidx.fragment.app.Fragment

/**
 * [EN] `CYLPlusButtonSubclassing`: what an app's plus button provides. On iOS these are class methods of a
 *      `CYLPlusButton` subclass; on Android the subclass implements this interface (usually in a companion `object`) and
 *      registers it with `CYLPlusButton.registerPlusButton(provider)`. Every method but `plusButton()` has the iOS
 *      default. `NOT_IMPLEMENTED` (NaN) from the position methods means "not implemented": the tab bar then presets the
 *      position as iOS does (centered, or raised so that a taller button's bottom meets the bar's).
 * [CN] `CYLPlusButtonSubclassing`：App 的 PlusButton 提供的内容。iOS 上为 `CYLPlusButton` 子类的类方法；Android 上由子类实现本接口（通常是
 *      伴生 `object`），并通过 `CYLPlusButton.registerPlusButton(provider)` 注册。除 `plusButton()` 外每个方法都有 iOS 的默认值。位置方法返回
 *      `NOT_IMPLEMENTED`（NaN）表示“未实现”：TabBar 按 iOS 的方式预设位置（居中，或更高的按钮底边与 TabBar 底边对齐）。
 */
interface CYLPlusButtonSubclassing {
    /**
     * [EN] `+plusButton` (required): creates the button. [CN] 创建按钮（必须实现）。
     */
    fun plusButton(context: Context): CYLPlusButton

    /**
     * [EN] `+indexOfPlusButtonInTabBar`: the index among the tabs; `CYLPlusButton.INDEX_NOT_SET` means the middle. It is not needed with the default [keepsTabBarItemsSymmetric] (true): the plus button is always in the middle of the visible items and this index is never read, with any tab count or a child page. Only when [keepsTabBarItemsSymmetric] returns false does it act, and then, as in the previous release, an odd tab count or a child page without an index gets the middle and a warning. [CN] 在 Tab 中的下标；未设置时居中。默认的 [keepsTabBarItemsSymmetric]（true）时不需要实现：PlusButton 始终位于可见项的中间，不论 Tab 数或是否有子页面，都不会读取该下标。仅当 [keepsTabBarItemsSymmetric] 返回 false 时才生效，此时与上一个版本相同：Tab 数为奇数或有子页面却没有下标时取中间并给出警告。
     */
    fun indexOfPlusButtonInTabBar(): Int = CYLPlusButton.INDEX_NOT_SET

    /**
     * [EN] `+multiplierOfTabBarHeight:`: the center Y as a multiple of the tab bar height (0.5: centered). [CN] 中心 Y 相对 TabBar 高度的倍数（0.5 居中）。
     */
    fun multiplierOfTabBarHeight(tabBarHeight: Float): Float = CYLPlusButton.NOT_IMPLEMENTED

    /**
     * [EN] `+constantOfPlusButtonCenterYOffsetForTabBarHeight:`: a dp offset added to the center Y (> 0 down). [CN] 中心 Y 的额外偏移（dp，大于 0 向下）。
     */
    fun constantOfPlusButtonCenterYOffsetForTabBarHeight(tabBarHeight: Float): Float = CYLPlusButton.NOT_IMPLEMENTED

    /**
     * [EN] `+plusChildViewController`: the page selected by the button, or null (the button only runs its own action). [CN] 点击按钮选中的页面；null 表示只执行按钮自己的动作。
     */
    fun plusChildViewController(): Fragment? = null

    /**
     * [EN] `+shouldSelectPlusChildViewController`. [CN] 点击是否选中子页面。
     */
    fun shouldSelectPlusChildViewController(): Boolean = plusChildViewController() != null

    /**
     * [EN] `+tabBarContext`: must match `CYLTabBarController.context`. [CN] 需与 `CYLTabBarController.context` 一致。
     */
    fun tabBarContext(): String = CYLPlusButton.DEFAULT_TAB_BAR_CONTEXT

    /**
     * [EN] `+alignsTitleWithTabBarItemTitles`: the plus title on the tab titles' line, with their font and colors. [CN] PlusButton 标题与 Tab 标题同一中心线、相同字体与颜色。
     */
    fun alignsTitleWithTabBarItemTitles(): Boolean = false

    /**
     * [EN] `+keepsTabBarItemsSymmetric`: true (the default, also when not implemented) keeps the bar symmetric around the plus button:
     *      both sides hold the same number of items, tabs that do not fit fold into "More", and `indexOfPlusButtonInTabBar()` does not
     *      act. false restores the previous release, except the fixes named under
     *      "What changes for existing apps" in docs/PlusButton-Symmetry.md.
     * [CN] 为 true（默认，未实现时同样为 true）时 TabBar 以 PlusButton 为中心左右对称：两侧项数相同，放不下的 Tab 折叠进「更多」，
     *      `indexOfPlusButtonInTabBar()` 不再生效。为 false 时恢复上一个版本的行为，docs/PlusButton-Symmetry.md 的 “What changes for existing apps” 中列出的修复除外。
     */
    fun keepsTabBarItemsSymmetric(): Boolean = true

    /**
     * [EN] `+tabBarItemIdentifier` (#408): the identifier of the plus button; null: the class name. [CN] PlusButton 的标识；null 为类名。
     */
    fun tabBarItemIdentifier(): String? = null

    /**
     * [EN] `+contentImage` / `+selectedContentImage` / `+selectedContentView`: the normal and selected content. [CN] 常态与选中态的内容。
     */
    fun contentImage(): Drawable? = null
    fun selectedContentImage(): Drawable? = null
    fun selectedContentView(context: Context): View? = null

    /**
     * [EN] `+matchedTabBarContext:`: whether this button serves `context`. [CN] 该按钮是否服务于 `context`。
     */
    fun matchedTabBarContext(context: String?): Boolean = (context ?: CYLPlusButton.DEFAULT_TAB_BAR_CONTEXT) == tabBarContext()
}

/**
 * [EN] `CYLPlusButton`: the big center button of a tab bar: an image (`setImageDrawable`) with an optional title under
 *      it (`cyl_plusButtonWithImage(...)`, `cyl_updateTitle(...)`), a touchable area larger than its bounds (#91), a
 *      badge like any view, and a selected state (its own page, `selectedContentImage` / `selectedContentView`).
 *      Subclass it, implement `CYLPlusButtonSubclassing` and register: `CYLPlusButton.registerPlusButton(MyPlusButton.Provider)`.
 * [CN] `CYLPlusButton`：TabBar 中间的大按钮：图片（`setImageDrawable`）加可选的标题（`cyl_plusButtonWithImage(...)`、`cyl_updateTitle(...)`）、
 *      大于边界的可点击区域（#91）、像任何视图一样的角标，以及选中态（自己的页面、`selectedContentImage` / `selectedContentView`）。
 *      子类化并实现 `CYLPlusButtonSubclassing`，然后注册：`CYLPlusButton.registerPlusButton(MyPlusButton.Provider)`。
 */
open class CYLPlusButton(context: Context) : FrameLayout(context), CYLBadgeHosting {
    private var cyl_touchListenerInSlot: View.OnTouchListener? = null

    /**
     * [EN] Remembers the touch listener that sits on the button: the view class has no getter, and the tab bar must tell its own long press from
     *      the listener of the app. [CN] 记住按钮上的触摸监听器：View 类没有 getter，而 TabBar 必须分清自己的长按与 App 的监听器。
     */
    @android.annotation.SuppressLint("ClickableViewAccessibility")
    override fun setOnTouchListener(l: View.OnTouchListener?) {
        cyl_touchListenerInSlot = l
        super.setOnTouchListener(l)
        // [EN] A listener the app sets later goes under the long press too. [CN] App 之后设置的监听器同样位于长按之下。
        if (l !is CYLTabBar.PlusLongPress) (parent as? CYLTabBar)?.cyl_syncPlusLongPress()
    }

    /**
     * [EN] The touch listener on the button now, or null. [CN] 按钮上当前的触摸监听器，没有则为 null。
     */
    internal fun cyl_touchListener(): View.OnTouchListener? = cyl_touchListenerInSlot

    /** [EN] The button itself hosts its badge. [CN] 按钮自身承载其角标。 */
    override val cylBadgeAnchorView: ViewGroup get() = this
    override val cylBadgeIconView: View get() = imageView
    override val cylBadgePlacesBadge: Boolean get() = true


    /**
     * [EN] The image (`imageView`) and the title (`titleLabel`), like `UIButton`. [CN] 图片与标题，与 `UIButton` 相同。
     */
    val imageView: ImageView = ImageView(context).apply { scaleType = ImageView.ScaleType.CENTER_INSIDE }
    val titleLabel: TextView = TextView(context).apply { gravity = Gravity.CENTER; textSize = 10f; maxLines = 1; visibility = View.GONE }

    /**
     * [EN] `touchableAreaOutsets`: extra touchable dp on each side (#91). [CN] 四边额外可点击的 dp（#91）。
     */
    var touchableAreaOutsets: CYLEdgeInsets = CYLEdgeInsets.zero
        set(value) { field = value; (parent as? View)?.invalidate() }
    /**
     * [EN] `touchableAreaScale`: the touchable area as a multiple of the bounds. [CN] 可点击区域相对边界的倍数。
     */
    var touchableAreaScale: Float = 1f
        set(value) { field = value; (parent as? View)?.invalidate() }
    /**
     * [EN] `showsTouchableArea`: draws the touchable area (debugging). [CN] 绘制可点击区域（调试）。
     */
    var showsTouchableArea: Boolean = false
        set(value) { field = value; (parent as? View)?.invalidate() }
    @ColorInt var touchableAreaColor: Int = 0x33FF0000
    /**
     * [EN] `cyl_appliesCenterYOffsetWithoutTitle`: the center Y offset also applies to a button without a title. [CN] 没有标题的按钮也应用中心 Y 偏移。
     */
    var cyl_appliesCenterYOffsetWithoutTitle: Boolean = false
    /**
     * [EN] The title under the button (`cyl_title`); null for none. [CN] 按钮下方的标题；null 表示没有。
     */
    var cyl_title: String? = null
        private set
    var cyl_selectedTitle: String? = null
        private set
    @ColorInt var cyl_selectedTitleColor: Int? = null
        private set
    /**
     * [EN] `cyl_tabBarItemIdentifier` (#408): the provider's, else the class name. [CN] 标识（#408）：提供者给出的，否则为类名。
     */
    var cyl_tabBarItemIdentifier: String = javaClass.name
    /**
     * [EN] `cyl_plusViewControllerEverAdded`: the child page was added to a tab bar controller. [CN] 子页面已加入过 TabBarController。
     */
    var cyl_plusViewControllerEverAdded: Boolean = false
        internal set
    /**
     * [EN] `reportsTapsToDelegate`: whether a tap on this plus button is reported through
     *      `CYLTabBarControllerDelegate.tabBarController_didSelectControl` (true by default, as on iOS). False keeps its taps
     *      out of that method; its own action and its page still run.
     * [CN] 点击此 PlusButton 是否通过 `CYLTabBarControllerDelegate.tabBarController_didSelectControl` 报告（默认 true，与 iOS 相同）。
     *      false 时不进入该方法；它自己的动作与页面仍正常执行。
     */
    var reportsTapsToDelegate: Boolean = true
    internal var provider: CYLPlusButtonSubclassing? = null
        set(value) {
            field = value
            value?.tabBarItemIdentifier()?.let { cyl_tabBarItemIdentifier = it }
            value?.contentImage()?.let { if (normalImage == null) setImageDrawable(it) }
            selectedImage = value?.selectedContentImage() ?: selectedImage
        }
    internal var tabLabelHidden = false
    private var normalImage: Drawable? = null
    private var selectedImage: Drawable? = null
    private var selectedContent: View? = null

    init {
        addView(imageView, LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT, Gravity.CENTER))
        addView(titleLabel, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT, Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL))
        isClickable = true
        isFocusable = true
        cyl_refreshDefaultContentDescription()
    }

    /**
     * [EN] The description the app set itself, which wins over the default one. [CN] App 自己设置的描述，优先于默认描述。
     */
    private var appContentDescription: CharSequence? = null
    private var settingDefaultContentDescription = false

    /**
     * [EN] What TalkBack says, as iOS `-accessibilityLabel`: the description the app set, else the title shown, else
     *      "Plus button" in [CYLLocalization.language]. Set as the view's description (lint asks not to override the getter),
     *      again whenever the title or the selection changes; null gives the default back.
     * [CN] TalkBack 朗读的内容，与 iOS `-accessibilityLabel` 相同：App 设置的描述，其次为显示的标题，否则为 [CYLLocalization.language]
     *      中的“加号按钮”。作为视图的描述设置（lint 建议不要重写 getter），标题或选中状态变化时重新设置；设为 null 时恢复默认描述。
     */
    override fun setContentDescription(contentDescription: CharSequence?) {
        if (settingDefaultContentDescription) {
            super.setContentDescription(contentDescription)
            return
        }
        appContentDescription = contentDescription
        if (contentDescription != null) super.setContentDescription(contentDescription) else cyl_refreshDefaultContentDescription()
    }

    private fun cyl_refreshDefaultContentDescription() {
        if (appContentDescription != null) return
        settingDefaultContentDescription = true
        try {
            setContentDescription(currentTitle?.takeIf { it.isNotEmpty() } ?: CYLLocalization.string(context, R.string.cyl_plus_button))
        } finally {
            settingDefaultContentDescription = false
        }
    }

    /**
     * [EN] `setImage:forState:UIControlStateNormal`. [CN] 常态图片。
     */
    open fun setImageDrawable(drawable: Drawable?) {
        normalImage = drawable
        if (!isSelected || selectedImage == null) imageView.setImageDrawable(drawable)
        requestLayout()
    }

    /**
     * [EN] `setImage:forState:UIControlStateSelected`. [CN] 选中态图片。
     */
    fun setSelectedImageDrawable(drawable: Drawable?) {
        selectedImage = drawable
        if (isSelected && drawable != null) imageView.setImageDrawable(drawable)
    }

    /**
     * [EN] `setImage:forState:` by state. [CN] 按状态设置图片。
     */
    fun setImageForState(drawable: Drawable?, selected: Boolean) = if (selected) setSelectedImageDrawable(drawable) else setImageDrawable(drawable)

    val currentImage: Drawable? get() = imageView.drawable
    val currentTitle: String? get() = if (isSelected) cyl_selectedTitle ?: cyl_title else cyl_title

    /**
     * [EN] `setTitle:forState:` for the normal state (and the selected one when `selectedTitle` is null). [CN] 设置标题。
     */
    fun setTitle(title: String?, selectedTitle: String? = null, @ColorInt selectedTitleColor: Int? = null) {
        cyl_title = title
        cyl_selectedTitle = selectedTitle
        cyl_selectedTitleColor = selectedTitleColor
        applyTitle()
    }

    private fun applyTitle() {
        titleLabel.text = currentTitle ?: ""
        cyl_refreshDefaultContentDescription()
        titleLabel.visibility = if (cyl_showsTitleInTabBarItem()) View.VISIBLE else View.GONE
        if (isSelected && cyl_selectedTitleColor != null) titleLabel.setTextColor(cyl_selectedTitleColor!!)
        requestLayout()
    }

    override fun setSelected(selected: Boolean) {
        super.setSelected(selected)
        cyl_refreshDefaultContentDescription()
        // [EN] As iOS (docs/PlusButton.md): with a page of its own on Liquid Glass, the plus button keeps its normal image
        //      while selected; the selection shows under it. FlatDesign and the classic bar keep the selected image.
        // [CN] 与 iOS 相同（docs/PlusButton.md）：液态玻璃下 PlusButton 有自己的页面时，选中后仍显示普通图片，选中效果显示在其下方。
        //      扁平样式与经典样式仍使用选中图片。
        val keepsNormalImage = provider?.plusChildViewController() != null &&
            (parent as? CYLTabBar)?.styleRenderer is CYLLiquidGlassTabBarStyle
        imageView.setImageDrawable(if (selected && selectedImage != null && !keepsNormalImage) selectedImage else normalImage)
        val content = selectedContent ?: provider?.selectedContentView(context)?.also { selectedContent = it; addView(it, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)) }
        content?.visibility = if (selected) View.VISIBLE else View.GONE
        imageView.visibility = if (selected && content != null) View.INVISIBLE else View.VISIBLE
        applyTitle()
    }

    /**
     * [EN] `-touchableRect`: the bounds grown by the scale and the outsets, in the parent's coordinates. [CN] 按倍数与 outsets 放大后的可点击矩形（父视图坐标）。
     */
    open fun touchableRect(): Rect {
        val density = resources.displayMetrics.density
        val rect = Rect(left, top, right, bottom)
        val extraW = ((width * touchableAreaScale - width) / 2).toInt()
        val extraH = ((height * touchableAreaScale - height) / 2).toInt()
        rect.inset(-extraW, -extraH)
        rect.left -= (touchableAreaOutsets.left * density).toInt()
        rect.top -= (touchableAreaOutsets.top * density).toInt()
        rect.right += (touchableAreaOutsets.right * density).toInt()
        rect.bottom += (touchableAreaOutsets.bottom * density).toInt()
        return rect
    }

    /**
     * [EN] `-touchableRectInView:`: the touchable rect in `view`'s coordinates. [CN] `view` 坐标系中的可点击矩形。
     */
    fun touchableRectInView(view: View): Rect {
        val rect = touchableRect()
        val parentView = parent as? View ?: return rect
        val mine = IntArray(2).also { parentView.getLocationInWindow(it) }
        val theirs = IntArray(2).also { view.getLocationInWindow(it) }
        rect.offset(mine[0] - theirs[0], mine[1] - theirs[1])
        return rect
    }

    /**
     * [EN] `-isLayoutCentered`: the button is centered on its slot (its frame was not moved by the app). [CN] 按钮在其 slot 上居中（App 未移动其 frame）。
     */
    open fun isLayoutCentered(): Boolean = translationX == 0f

    /**
     * [EN] `-hitTestInteractiveSubview:withEvent:`: the touchable rect decides, in the parent's coordinates. [CN] 由可点击矩形决定（父视图坐标）。
     */
    open fun hitTestInteractiveSubview(event: MotionEvent): Boolean = touchableRect().contains((event.x + left).toInt(), (event.y + top).toInt())

    /**
     * [EN] `-setTabLabelHidden:`. [CN] 隐藏 / 显示标题。
     */
    fun setTabLabelHidden(hidden: Boolean) {
        tabLabelHidden = hidden
        applyTitle()
    }

    /**
     * [EN] `-cyl_showsTitleInTabBarItem`. [CN] 标题是否显示。
     */
    fun cyl_showsTitleInTabBarItem(): Boolean = !cyl_title.isNullOrEmpty() && !tabLabelHidden

    /**
     * [EN] `-cyl_updateTitle:image:selectedImage:` (#601, #757): in place; the tab bar places the button again. [CN] 原地更新（#601、#757）；TabBar 重新放置按钮。
     */
    fun cyl_updateTitle(title: String?, image: Drawable?, selectedImage: Drawable?) {
        if (title != null || image == null) setTitle(title, cyl_selectedTitle, cyl_selectedTitleColor)
        if (image != null) setImageDrawable(image)
        if (selectedImage != null) setSelectedImageDrawable(selectedImage)
        (parent as? CYLTabBar)?.requestLayout()
    }

    /**
     * [EN] `-cyl_setNeedsTitleAlignment`: the tab bar aligns the title again (`alignsTitleWithTabBarItemTitles`). [CN] TabBar 重新对齐标题。
     */
    fun cyl_setNeedsTitleAlignment() {
        (parent as? CYLTabBar)?.requestLayout()
    }

    /**
     * [EN] `-cyl_alignsTitleWithTabBarItemTitles`. [CN] 标题是否与 Tab 标题对齐。
     */
    fun cyl_alignsTitleWithTabBarItemTitles(): Boolean = provider?.alignsTitleWithTabBarItemTitles() ?: false

    /**
     * [EN] `-cyl_keepsTabBarItemsSymmetric`: the provider's answer, true when there is no provider. [CN] 提供者的答案；没有提供者时为 true。
     */
    fun cyl_keepsTabBarItemsSymmetric(): Boolean = provider?.keepsTabBarItemsSymmetric() ?: true

    /**
     * [EN] `-plusChildViewControllerButtonClicked:`: selects the child page, when there is one, and tells the delegate. [CN] 选中子页面（如有）并通知代理。
     */
    open fun plusChildViewControllerButtonClicked() {
        (parent as? CYLTabBar)?.tabBarController()?.cyl_plusButtonTapped(this)
    }

    /**
     * [EN] `-multiplierOfTabBarHeight:` / `-constantOfPlusButtonCenterYOffsetForTabBarHeight:` on the instance: the provider's, or the preset. [CN] 实例上的位置方法：提供者的值，否则预设。
     */
    fun multiplierOfTabBarHeight(tabBarHeight: Float): Float {
        val provided = provider?.multiplierOfTabBarHeight(tabBarHeight) ?: NOT_IMPLEMENTED
        if (!provided.isNaN()) return provided
        // [EN] Preset: centered; a button taller than the bar is raised so that its bottom meets the bar's. [CN] 预设：居中；高于 TabBar 的按钮底边与 TabBar 底边对齐。
        val density = resources.displayMetrics.density
        val heightDp = (if (measuredHeight > 0) measuredHeight else height) / density
        return if (heightDp > tabBarHeight && tabBarHeight > 0) (tabBarHeight - heightDp / 2) / tabBarHeight else 0.5f
    }

    fun constantOfPlusButtonCenterYOffsetForTabBarHeight(tabBarHeight: Float): Float {
        val provided = provider?.constantOfPlusButtonCenterYOffsetForTabBarHeight(tabBarHeight) ?: NOT_IMPLEMENTED
        return if (provided.isNaN()) 0f else provided
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        super.onMeasure(widthMeasureSpec, heightMeasureSpec)
        val density = resources.displayMetrics.density
        var width = measuredWidth
        var height = measuredHeight
        if (width < minimumWidth) width = minimumWidth
        if (height < minimumHeight) height = minimumHeight
        if (cyl_showsTitleInTabBarItem()) {
            titleLabel.measure(MeasureSpec.UNSPECIFIED, MeasureSpec.UNSPECIFIED)
            width = maxOf(width, titleLabel.measuredWidth)
            if (imageView.drawable != null) height = maxOf(height, imageView.drawable.intrinsicHeight + titleLabel.measuredHeight + (2 * density).toInt())
        }
        setMeasuredDimension(width, height)
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        val titleHeight = if (cyl_showsTitleInTabBarItem()) titleLabel.measuredHeight else 0
        val imageHeight = imageView.drawable?.intrinsicHeight?.coerceAtMost(height - titleHeight) ?: (height - titleHeight)
        val imageWidth = imageView.drawable?.intrinsicWidth?.coerceAtMost(width) ?: width
        val imageTop = (height - titleHeight - imageHeight) / 2
        imageView.layout((width - imageWidth) / 2, imageTop, (width + imageWidth) / 2, imageTop + imageHeight)
        // [EN] Measured at the button's width, so the title is centered under the icon: measured at its text width and laid out
        //      wider, a TextView draws its text at the left of the box.
        // [CN] 按按钮宽度测量，使标题在图标下方居中：按文字宽度测量后再以更宽的范围布局时，TextView 会把文字画在左侧。
        if (titleHeight > 0) titleLabel.measure(MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(titleHeight, MeasureSpec.EXACTLY))
        // [EN] A button with only a background image (no icon) shows its title on the image, at its center, as iOS does
        //      (Example-PAG's "Menu"); below it, a white selected title would vanish on the bar.
        // [CN] 只有背景图片（没有图标）的按钮把标题显示在图片中心，与 iOS 相同（Example-PAG 的 "Menu"）；若放在下方，白色的选中标题会在 TabBar 上看不见。
        val titleTop = if (imageView.drawable == null && background != null) (height - titleHeight) / 2 else height - titleHeight
        titleLabel.layout(0, titleTop, width, titleTop + titleHeight)
        selectedContent?.layout(0, 0, width, height)
        cyl_tabButtonReplacement()?.let { replacement ->
            // [EN] A view of `cyl_replaceTab...` / `cyl_coverTab...`: centered on the icon (on the button for isTabButton), moved by its offset (translation). [CN] `cyl_replaceTab...` / `cyl_coverTab...` 的视图：居中于图标（isTabButton 时为按钮），再按偏移（translation）移动。
            val view = replacement.view
            view.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED), MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
            val centerX = width / 2
            val centerY = if (replacement.isTabButton) height / 2 else (imageView.top + imageView.bottom) / 2
            view.layout(centerX - view.measuredWidth / 2, centerY - view.measuredHeight / 2, centerX + view.measuredWidth / 2, centerY + view.measuredHeight / 2)
        }
        // [EN] Badges sit on the icon's top-right corner plus `cylBadgeCenterOffset`, as on the tab buttons. [CN] 角标位于图标右上角并加上 `cylBadgeCenterOffset`，与 Tab 按钮相同。
        val density = resources.displayMetrics.density
        val state = cylBadgeState
        // [EN] The one badge rule: a title and no icon takes the badge on the title's top right corner. [CN] 单一角标规则：只有标题、没有图标时角标位于标题右上角。
        val onTitle = titleHeight > 0 && showsOnlyItsTitle()
        val anchorRight = if (onTitle) titleLabel.left + (titleLabel.width + titleTextWidth()) / 2f else imageView.right.toFloat()
        val anchorTop = if (onTitle) titleLabel.top else imageView.top
        for (index in 0 until childCount) {
            val badge = getChildAt(index) as? CYLBadgeView ?: continue
            if (badge.measuredWidth == 0) badge.measure(MeasureSpec.UNSPECIFIED, MeasureSpec.UNSPECIFIED)
            val badgeLeft = (anchorRight - badge.measuredWidth / 2 + state.centerOffset.horizontal * density).toInt()
            val badgeTop = (anchorTop - badge.measuredHeight / 2 + state.centerOffset.vertical * density).toInt()
            badge.layout(badgeLeft, badgeTop, badgeLeft + badge.measuredWidth, badgeTop + badge.measuredHeight)
        }
    }

    /**
     * [EN] Nothing stands for an icon: no image, animation or background, and no view a subclass added. Anything else keeps the badge where the icon is.
     * [CN] 没有任何东西充当图标：没有图片、动画或背景图，子类也没有添加视图。其他情况角标保持在图标位置。
     */
    private fun showsOnlyItsTitle(): Boolean =
        imageView.drawable == null && background == null && cyl_tabBarItemAnimationView == null && titleLabel.text.isNotEmpty() &&
            (0 until childCount).map { getChildAt(it) }.all { it === imageView || it === titleLabel || it === selectedContent || it is CYLBadgeView }

    private fun titleTextWidth(): Float = minOf(titleLabel.paint.measureText(titleLabel.text.toString()), titleLabel.width.toFloat())

    companion object {
        const val INDEX_NOT_SET = -1
        /**
         * [EN] "Not implemented" for the position methods. [CN] 位置方法的“未实现”。
         */
        const val NOT_IMPLEMENTED = Float.NaN
        const val DEFAULT_TAB_BAR_CONTEXT = "CYLTabBarController"
        /**
         * [EN] `CYLExternPlusButton`: the plus button of the default context. [CN] 默认 context 的 PlusButton。
         */
        @JvmStatic val CYLExternPlusButton: CYLPlusButton? get() = plusButtonForTabBarContext(DEFAULT_TAB_BAR_CONTEXT)
        @JvmStatic val CYLPlusChildViewController: Fragment? get() = plusChildViewControllerForTabBarContext(DEFAULT_TAB_BAR_CONTEXT)

        private val providers = LinkedHashMap<String, CYLPlusButtonSubclassing>()
        private val buttons = LinkedHashMap<String, CYLPlusButton>()

        /**
         * [EN] `+registerPlusButton`: registers the provider under its `tabBarContext()`; call it before the tab bar controller is created. [CN] 按 `tabBarContext()` 注册；在创建 TabBarController 之前调用。
         */
        @JvmStatic
        fun registerPlusButton(provider: CYLPlusButtonSubclassing) {
            synchronized(providers) {
                providers[provider.tabBarContext()] = provider
                buttons.remove(provider.tabBarContext())
            }
            CYLTabBarController.cyl_tabBarControllerForContext(provider.tabBarContext())?.let {
                it.tabBar.cyl_reloadTabButtons()
                it.cyl_refreshTabOrder()
            }
        }

        /**
         * [EN] `+registerSubclass` (deprecated): the same as `registerPlusButton`. [CN] 已弃用，同 `registerPlusButton`。
         */
        @Deprecated("Use registerPlusButton", ReplaceWith("registerPlusButton(provider)"))
        @JvmStatic
        fun registerSubclass(provider: CYLPlusButtonSubclassing) = registerPlusButton(provider)

        @JvmStatic
        fun removePlusButton() = removePlusButtonForTabBarContext(DEFAULT_TAB_BAR_CONTEXT)

        /**
         * [EN] `+removePlusButtonForTabBarContext:`: the tab bars of that context drop the button. [CN] 该 context 的 TabBar 移除按钮。
         */
        @JvmStatic
        fun removePlusButtonForTabBarContext(context: String?) {
            val key = context ?: DEFAULT_TAB_BAR_CONTEXT
            synchronized(providers) {
                providers.remove(key)
                buttons.remove(key)
            }
            CYLTabBarController.cyl_tabBarControllerForContext(key)?.let {
                it.tabBar.cyl_reloadTabButtons()
                it.cyl_refreshTabOrder()
            }
        }

        /**
         * [EN] `+plusButtonForTabBarContext:`: the button created for a context, or null. [CN] 某 context 已创建的按钮，没有则为 null。
         */
        @JvmStatic
        fun plusButtonForTabBarContext(context: String?): CYLPlusButton? = synchronized(providers) { buttons[context ?: DEFAULT_TAB_BAR_CONTEXT] }

        /**
         * [EN] Creates (or returns) the plus button of `context` for a tab bar. [CN] 为 TabBar 创建（或返回）该 context 的 PlusButton。
         */
        @JvmStatic
        fun plusButtonForTabBarContext(context: String?, viewContext: Context): CYLPlusButton? {
            val key = context ?: DEFAULT_TAB_BAR_CONTEXT
            synchronized(providers) {
                val provider = providers[key] ?: return null
                return buttons.getOrPut(key) { provider.plusButton(viewContext).also { it.provider = provider } }
            }
        }

        @JvmStatic
        fun plusChildViewControllerForTabBarContext(context: String?): Fragment? =
            synchronized(providers) { providers[context ?: DEFAULT_TAB_BAR_CONTEXT]?.plusChildViewController() }

        @JvmStatic
        fun hasPlusButtonForTabBarContext(context: String?): Boolean = synchronized(providers) { providers.containsKey(context ?: DEFAULT_TAB_BAR_CONTEXT) }

        @JvmStatic
        fun hasPlusChildViewControllerForTabBarContext(context: String?): Boolean = plusChildViewControllerForTabBarContext(context) != null

        /**
         * [EN] `+plusButtonWidthForTabBarContext:`: the button's width in dp, or 0. [CN] 按钮宽度（dp），没有则为 0。
         */
        @JvmStatic
        fun plusButtonWidthForTabBarContext(context: String?): Float {
            val button = plusButtonForTabBarContext(context) ?: return 0f
            val width = if (button.width > 0) button.width else button.measuredWidth
            return width / button.resources.displayMetrics.density
        }

        /**
         * [EN] `+indexForTabbarItemsCount:`: the slot index for `count` items beside the plus button ("More" counted): the middle while the
         *      button keeps the bar symmetric (`keepsTabBarItemsSymmetric()`, the default), else the registered index, else the middle (a
         *      warning with an odd count, where iOS throws). The tab bar itself asks `CYLPlusButtonLayout`, which knows the number of tabs.
         * [CN] `count` 个项（含「更多」）时的 slot 下标：按钮保持 TabBar 对称（`keepsTabBarItemsSymmetric()`，默认）时为中间；否则为注册的下标，
         *      没有则居中（Tab 数为奇数时警告；iOS 会抛出异常）。TabBar 自身询问知道 Tab 数的 `CYLPlusButtonLayout`。
         */
        @JvmStatic
        fun indexForTabbarItemsCount(count: Int, context: String? = null): Int {
            val symmetric = synchronized(providers) { providers[context ?: DEFAULT_TAB_BAR_CONTEXT] }?.keepsTabBarItemsSymmetric() ?: true
            if (symmetric) return CYLPlusButtonLayout.plusIndexOfSlots(count, true, INDEX_NOT_SET)
            val index = requestedPlusIndex(context)
            warnIfPlusIndexIsMissing(context, index, count)
            return CYLPlusButtonLayout.plusIndexOfSlots(count, false, index)
        }

        /**
         * [EN] The index the provider of `context` asks for (`indexOfPlusButtonInTabBar()`), [INDEX_NOT_SET] without one. Read only while
         *      the button does not keep the bar symmetric. [CN] `context` 的提供者请求的下标（`indexOfPlusButtonInTabBar()`），没有时为 [INDEX_NOT_SET]。
         *      仅在按钮不保持 TabBar 对称时读取。
         */
        internal fun requestedPlusIndex(context: String?): Int =
            synchronized(providers) { providers[context ?: DEFAULT_TAB_BAR_CONTEXT] }?.indexOfPlusButtonInTabBar() ?: INDEX_NOT_SET

        /**
         * [EN] The previous release's warning: no index with an odd count of items or a plus page. Silent while the bar is symmetric. [CN] 上一个版本的警告：
         *      项数为奇数或有 PlusButton 页面却没有下标。TabBar 对称时不打印。
         */
        internal fun warnIfPlusIndexIsMissing(context: String?, index: Int, count: Int) {
            val provider = synchronized(providers) { providers[context ?: DEFAULT_TAB_BAR_CONTEXT] }
            if (index == INDEX_NOT_SET && provider != null && (count % 2 == 1 || provider.plusChildViewController() != null)) {
                android.util.Log.w("CYLPlusButton", "indexOfPlusButtonInTabBar() is required with an odd tab count or a plus child view controller; the middle is used.")
            }
        }

        @JvmStatic
        fun providerForTabBarContext(context: String?): CYLPlusButtonSubclassing? = synchronized(providers) { providers[context ?: DEFAULT_TAB_BAR_CONTEXT] }

        @JvmStatic
        fun matchedTabBarContext(context: String?): Boolean = hasPlusButtonForTabBarContext(context)

        @JvmStatic
        fun isPlusButtonView(view: View?): Boolean = view is CYLPlusButton

        /**
         * [EN] `+cyl_plusButtonWithImage:title:selectedTitle:selectedTitleColor:`: a ready-made plus button with a title under its image. [CN] 现成的 PlusButton，图片下方带标题。
         */
        @JvmStatic
        fun cyl_plusButtonWithImage(context: Context, image: Drawable?, title: String?, selectedTitle: String?, @ColorInt selectedTitleColor: Int?): CYLPlusButton {
            return CYLPlusButton(context).apply {
                setImageDrawable(image)
                setTitle(title, selectedTitle, selectedTitleColor)
            }
        }

        /**
         * [EN] `+tabBarContextForOwner:` / `+plusButtonForOwner:` / `+plusChildViewControllerForOwner:` / `+plusButtonWidthForOwner:`. [CN] 按所属 TabBarController 查询。
         */
        @JvmStatic fun tabBarContextForOwner(owner: CYLTabBarController): String = owner.context ?: DEFAULT_TAB_BAR_CONTEXT
        @JvmStatic fun plusButtonForOwner(owner: CYLTabBarController): CYLPlusButton? = owner.tabBar.plusButton
        @JvmStatic fun plusChildViewControllerForOwner(owner: CYLTabBarController): Fragment? = plusChildViewControllerForTabBarContext(tabBarContextForOwner(owner))
        @JvmStatic fun plusButtonWidthForOwner(owner: CYLTabBarController): Float = plusButtonWidthForTabBarContext(tabBarContextForOwner(owner))
    }
}
