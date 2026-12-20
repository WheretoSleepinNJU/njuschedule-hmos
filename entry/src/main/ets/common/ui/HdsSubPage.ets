/**
 * 子页面标题栏的统一配置（全局唯一入口）。
 *
 * 直接用系统预置 `HdsNavDestination` 的标题栏：自带动态模糊、随滚动显隐/材质与返回按钮，
 * 不需要每个页面自绘标题栏。新子页面统一按下面方式使用：
 *
 * ```
 * HdsNavDestination() {
 *   Scroll(this.scroller) { ... }
 * }
 * .titleBar(hdsSubPageTitleBar('标题'))      // 可选第二参数副标题、第三参数菜单项
 * .onBackPressed(hdsSubPageBackPressed)     // 返回键：宽屏先退回 Stack 再出栈
 * .bindToScrollable([this.scroller])
 * ```
 *
 * 按华为《像素单位》建议，用组件的 UIContext 转换窗口边距，避免全局调用的上下文歧义。
 * 页面滚动内容顶部要预留 `HdsMetrics.contentTopInset(this.getUIContext().px2vp(this.store.windowTopInset))`，
 * 让内容从标题栏下方开始、继续滚动时进入标题栏下方产生模糊。
 */
import { hdsMaterial, HdsNavigationMenuContentOptions, HdsNavigationTitle, HdsNavigationTitleBarOptions,
  ScrollEffectType } from '@kit.UIDesignKit';
import { LengthMetrics } from '@kit.ArkUI';
import { AppState } from '../../app/AppState';
import { Spacing } from '../design/Tokens';
import { IS_2IN1 } from '../DeviceType';
import { ShellRouter } from '../ShellRouter';

/** 通用标题栏材质与内容，半模态不占用窗口三键区域。 */
export function hdsTitleBar(title: string, subtitle: string, menu?: HdsNavigationMenuContentOptions):
  HdsNavigationTitleBarOptions {
  const titleObj: HdsNavigationTitle = { mainTitle: title };
  if (subtitle !== '') {
    titleObj.subTitle = subtitle;
  }
  return {
    avoidLayoutSafeArea: true,
    content: {
      title: titleObj,
      menu: menu
    },
    style: {
      scrollEffectOpts: {
        scrollEffectType: ScrollEffectType.GRADIENT_BLUR
      },
      systemMaterialEffect: {
        materialType: hdsMaterial.MaterialType.ADAPTIVE,
        materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
      }
    }
  };
}

/** PC 全宽页面和分栏右页避让窗口三键，分栏左页传入 0。 */
export function hdsSubPageTitleBar(title: string, subtitle: string = '',
  menu?: HdsNavigationMenuContentOptions, windowInset?: number): HdsNavigationTitleBarOptions {
  const options = hdsTitleBar(title, subtitle, menu);
  if (IS_2IN1) {
    const inset = windowInset ?? AppState.store().titleButtonInsetVp;
    // API 26 分栏时省略 padding 会沿用全宽时的三键留白，显式恢复窄栏默认边距。
    options.padding = { end: LengthMetrics.vp(inset > 0 ? inset + Spacing.Sm : Spacing.Lg) };
  }
  return options;
}

/**
 * 给标准 HDS 标题栏追加 bottomBar 自定义区域。
 *
 * 不强制 IMMERSIVE 材质或前景色：hdsSubPageTitleBar 已使用官方推荐的
 * ADAPTIVE 材质 + GRADIENT_BLUR，由系统按设备能力自适应并自动处理前景色。
 * 参考：HDS 沉浸光感指南「推荐使用系统自适应的沉浸光感」。
 */
export function hdsTitleBarBottomBar(options: HdsNavigationTitleBarOptions,
  height: number, content: () => void): void {
  options.content!.bottomBuilder = {
    builder: content,
    height: height
  };
}

/**
 * 子页面系统返回键的统一处理：图标由 HDS 默认返回按钮提供（与系统一致），
 * 这里只接管返回逻辑——宽屏分栏回首页需要先退回 Stack，不能交给默认 pop。
 */
export function hdsSubPageBackPressed(): boolean {
  ShellRouter.back();
  return true;
}
