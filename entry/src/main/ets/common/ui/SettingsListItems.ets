/**
 * 跨功能复用的列表行组件。
 *
 * 设置页、教务导入、课程列表和课程编辑共用同一套卡片/行样式。
 */
import { Colors, FontSize, Radius, SettingsIconMetrics, Spacing } from '../design/Tokens';
import { AppStore } from '../../app/AppStore';
import { PRESSED_SURFACE } from './PressableSurface';

/** 设置分组卡片：官方设置应用样式，圆角 24、内边距 4。 */
@ComponentV2
export struct SettingsItemGroup {
  /** 可选分类标题，显示在卡片上方。 */
  @Param title: string = '';
  /** 卡片背景；默认使用应用表面色。 */
  @Param surfaceColor: ResourceColor = Colors.Surface;
  @BuilderParam content: () => void;

  build() {
    Column({ space: Spacing.Sm }) {
      if (this.title !== '') {
        Text(this.title)
          .fontSize(FontSize.ListDetail)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TextSecondary)
          .width('100%')
          .padding({ left: Spacing.Md, right: Spacing.Md })
      }
      Column() {
        this.content()
      }
      .width('100%')
      .padding(4)
      .borderRadius(Radius.Xxl)
      .backgroundColor(this.surfaceColor)
    }
    .width('100%')
  }
}

/** 组内分隔线默认与带图标条目的标题对齐。 */
@ComponentV2
export struct SettingsItemDivider {
  @Param startMargin: number = Spacing.Sm + SettingsIconMetrics.Size + Spacing.Md;

  build() {
    Divider()
      .strokeWidth(1)
      .color(Colors.OutlineLight)
      .margin({ left: this.startMargin, right: Spacing.Sm })
  }
}

@ComponentV2
struct SettingsIcon {
  @Require @Param icon: Resource;
  @Param backdrop: Resource | undefined = undefined;
  @Param muted: boolean = false;

  build() {
    if (this.backdrop !== undefined) {
      Stack() {
        SymbolGlyph(this.icon)
          .fontSize(SettingsIconMetrics.Glyph)
          .fontColor([Color.White])
      }
      .width(SettingsIconMetrics.Size)
      .height(SettingsIconMetrics.Size)
      .borderRadius(Radius.Round)
      .backgroundColor(this.backdrop)
    } else {
      SymbolGlyph(this.icon)
        .fontSize(SettingsIconMetrics.PlainGlyph)
        .fontColor([this.muted ? $r('sys.color.icon_tertiary') : $r('sys.color.icon_secondary')])
        .width(SettingsIconMetrics.Size)
    }
  }
}

/** 开关行：左侧标题/说明，右侧 Toggle。 */
@ComponentV2
export struct SettingsSwitchRow {
  /** V2 全局 Store（主题色 / 避让区）。 */
  @Local store: AppStore = AppStore.connect();
  /** 行首图标（HarmonyOS 系统图标库 sys.symbol.*）。 */
  @Param icon: Resource | undefined = undefined;
  @Param iconBackground: Resource | undefined = undefined;
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param isOn: boolean = false;
  @Event onToggle: (isOn: boolean) => void = () => {
  };

  build() {
    Row({ space: Spacing.Md }) {
      if (this.icon !== undefined) {
        SettingsIcon({ icon: this.icon, backdrop: this.iconBackground })
      }
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(FontSize.ListTitle)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TextPrimary)
          .width('100%')
        if (this.subtitle !== '') {
          Text(this.subtitle)
            .fontSize(FontSize.ListDetail)
            .fontColor(Colors.TextSecondary)
            .width('100%')
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: this.isOn })
        .selectedColor(this.store.accentDisplay)
        .switchPointColor(Colors.Surface)
        .onChange((isOn: boolean) => {
          this.onToggle(isOn);
        })
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({ left: Spacing.Sm, right: Spacing.Sm })
    .borderRadius(Radius.Xl)
    .backgroundColor(Colors.Surface)
    .alignItems(VerticalAlign.Center)
  }
}

/** 设置行：跳转/信息/动作通用。图标 + 标题/说明 + 可选右侧值/箭头。 */
@ComponentV2
export struct SettingsRow {
  /** 行首图标（HarmonyOS 系统图标库 sys.symbol.*）。 */
  @Param icon: Resource | undefined = undefined;
  @Param mutedIcon: boolean = false;
  @Param iconBackground: Resource | undefined = undefined;
  @Param title: string = '';
  @Param subtitle: string = '';
  /** ArkUI TextOverflow.MARQUEE 仅在副标题超宽时单行循环滚动。 */
  @Param subtitleOverflow: TextOverflow = TextOverflow.Ellipsis;
  @Param trailingText: string = '';
  /** 右侧箭头（跳转型页面用 true）。 */
  @Param showArrow: boolean = true;
  /** 外部网页链接：右侧显示“打开网页”符号；应用内跳转仍显示箭头。 */
  @Param externalLink: boolean = false;
  @Event onTap: () => void = () => {
  };

  build() {
    Row({ space: Spacing.Md }) {
      if (this.icon !== undefined) {
        SettingsIcon({ icon: this.icon, backdrop: this.iconBackground, muted: this.mutedIcon })
      }
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(FontSize.ListTitle)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TextPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (this.subtitle !== '') {
          Text(this.subtitle)
            .fontSize(FontSize.ListDetail)
            .fontColor(Colors.TextSecondary)
            .maxLines(2)
            .textOverflow({ overflow: this.subtitleOverflow })
            .width('100%')
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.trailingText !== '') {
        Text(this.trailingText)
          .fontSize(FontSize.ListDetail)
          .fontColor(Colors.TextSecondary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .constraintSize({ maxWidth: 160 })
      }
      if (this.showArrow) {
        if (this.externalLink) {
          SymbolGlyph($r('sys.symbol.arrow_up_right'))
            .fontSize(18)
            .fontColor([Colors.TextTertiary])
        } else {
          Image($r('sys.media.ohos_ic_public_arrow_right'))
            .width(12)
            .height(24)
            .fillColor(Colors.TextTertiary)
        }
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({ left: Spacing.Sm, right: Spacing.Sm })
    .borderRadius(Radius.Xl)
    .attributeModifier(PRESSED_SURFACE)
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.onTap();
    })
  }
}
