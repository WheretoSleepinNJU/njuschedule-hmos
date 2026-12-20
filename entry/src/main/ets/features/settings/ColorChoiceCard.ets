import { AppStore } from '../../app/AppStore';
import { Colors, FontSize, Radius, Spacing } from '../../common/design/Tokens';
import { PRESSED_SURFACE } from '../../common/ui/PressableSurface';

/** 主题与课程配色共用设置卡片，选中标记与文字分开布局。 */
@ComponentV2
export struct ColorChoiceCard {
  @Local store: AppStore = AppStore.connect();
  @Param name: string = '';
  @Param desc: string = '';
  @Param selected: boolean = false;
  @Event onTap: () => void = () => {
  };
  @BuilderParam preview: () => void;

  build() {
    Column({ space: Spacing.Sm }) {
      this.preview()
      Row({ space: Spacing.Xs }) {
        Text(this.name)
          .fontSize(FontSize.ListTitle)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TextPrimary)
          .maxLines(1)
          .layoutWeight(1)
        if (this.selected) {
          SymbolGlyph($r('sys.symbol.checkmark'))
            .fontSize(FontSize.ListTitle)
            .fontColor([this.store.accentDisplay])
        }
      }
      .width('100%')
      Text(this.desc)
        .fontSize(FontSize.ListDetail)
        .fontColor(Colors.TextSecondary)
        .width('100%')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding(Spacing.Md)
    .borderRadius(Radius.Xxl)
    .attributeModifier(PRESSED_SURFACE)
    .accessibilitySelected(this.selected)
    .onClick(this.onTap)
  }
}

@ComponentV2
export struct ThemePreview {
  @Param hex: string = '';

  /** 色板示意：用该配色的深浅变体拼出类似「聊天气泡」的示意。 */
  build() {
    Column({ space: 5 }) {
      Row({ space: 6 }) {
        Row()
          .layoutWeight(1)
          .height(10)
          .borderRadius(5)
          .backgroundColor(Colors.Surface)
        Row()
          .layoutWeight(1)
          .height(10)
          .borderRadius(5)
          .backgroundColor(this.hex)
          .opacity(0.25)
        Row()
          .layoutWeight(1)
          .height(18)
          .borderRadius(9)
          .backgroundColor(this.hex)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 6 }) {
        Row()
          .width(56)
          .height(8)
          .borderRadius(4)
          .backgroundColor(this.hex)
        Blank()
        Row()
          .width(26)
          .height(26)
          .borderRadius(13)
          .backgroundColor(this.hex)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row()
        .width(44)
        .height(8)
        .borderRadius(4)
        .backgroundColor(this.hex)
        .opacity(0.25)
    }
    .width('100%')
    .height(76)
    .padding(10)
    .backgroundColor(Colors.SurfaceHigh)
    .borderRadius(Radius.Md)
  }

}
