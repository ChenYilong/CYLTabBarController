/**
 * [EN] The page of the second window of CYLKeyboardTabBar.test: a search field, whose keyboard is not the one of the tab bar's window.
 * [CN] CYLKeyboardTabBar.test 中第二个窗口的页面：一个搜索框，其键盘不属于 TabBar 所在的窗口。
 */
@Entry
@Component
struct KeyboardOtherWindowFixture {
  build() {
    Column() {
      Search({ placeholder: 'Search' })
        .width('90%')
        .height(40)
        .id('cyl-test-other-window-field')
    }
    .width('100%')
    .height('100%')
    .padding({ top: 24 })
    .backgroundColor('#A6FFE8')
  }
}
