/**
 * 一级 Tab 页面容器。
 *
 * 根 HdsNavigation 不显示标题栏，由每个 Tab 的 HdsNavDestination 提供
 * 系统材质标题栏和滚动模糊绑定。三个一级 Tab 共用这一套结构。
 */
import { HdsNavDestination, HdsNavigationTitleBarOptions } from '@kit.UIDesignKit';

@ComponentV2
export struct HdsTabPage {
  @Require @Param titleBar: HdsNavigationTitleBarOptions;
  /** 当前页面的滚动容器，用于标题栏滚动模糊联动。 */
  @Param scrollables: Scroller[] = [];
  @BuilderParam content: () => void = this.emptyContent;

  @Builder
  private emptyContent() {
  }

  build() {
    HdsNavDestination() {
      this.content()
    }
    .titleBar(this.titleBar)
    .hideBackButton(this.titleBar.content?.backIcon === undefined)
    .bindToScrollable(this.scrollables)
    .width('100%')
    .height('100%')
  }
}
