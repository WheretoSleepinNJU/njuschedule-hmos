/**
 * 课表网格里的一个课程块。
 *
 * 视觉对齐系统日历的课程表：
 * - 浅色底（课程色叠一层主题表面色，自动适配深浅色）
 * - 标题用课程色自身的深/浅变体（深色模式下自动提亮）
 * - 地点、教师分行显示；冲突课程右上角显示数量角标
 */
import { AppStore } from '../../app/AppStore';
import { Course } from '../../data/models/Models';
import { BreakpointName, isTabletBreakpoint } from '../../common/design/Breakpoints';
import { CourseBlockColors, CourseTextMetrics, FontSize, Radius } from '../../common/design/Tokens';
import { Haptics } from '../../common/ui/Haptics';
import { courseTextHeights } from './CourseBlockText';

// API 26 text.d.ts：align 控制段落位置，内容超高时 textContentAlign 默认居中。
@Extend(Text)
function courseTextStyle() {
  .textAlign(TextAlign.Start)
  .align(Alignment.TopStart)
  .textContentAlign(TextContentAlign.TOP)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
  .clip(true)
}

@ReusableV2
@ComponentV2
export struct CourseBlock {
  /** V2 全局 Store（深色外观）。 */
  @Local store: AppStore = AppStore.connect();
  @Param course: Course = new Course();
  @Param color: string = '#8AD297';
  @Param blockHeight: number = 0;
  /** 本周不上、仅淡显的课程。 */
  @Param faded: boolean = false;
  /** 同一时段的课程数量（>1 时显示角标）。 */
  @Param conflictCount: number = 0;
  @Param showTeacher: boolean = false;
  @Event onTap: () => void = () => {
  };
  @Event onLongPress: () => void = () => {
  };

  private blockColor(): string {
    return this.faded ? '#CCCCCC' : this.color;
  }

  /**
   * 课程块最终底色：课程色叠一层主题 surface（浅色 #FFFFFF / 深色 #1A1A1E）。
   * 直接在 ArkTS 侧混合成单层颜色，替代原来两层全尺寸 Row 叠加，降低 GPU 混合负载。
   */
  private blendedBackground(): string {
    const base: number[] = this.rgb(this.blockColor());
    const surface: number[] = this.store.isDark ? [26, 26, 30] : [255, 255, 255];
    const alpha: number = this.faded ? 0.55 : 0.7;
    return this.toHex([
      base[0] + (surface[0] - base[0]) * alpha,
      base[1] + (surface[1] - base[1]) * alpha,
      base[2] + (surface[2] - base[2]) * alpha
    ]);
  }

  /** '#RRGGBB' → [r,g,b]；非法返回中性灰。 */
  private rgb(hex: string): number[] {
    if (hex.length !== 7 || hex.charAt(0) !== '#') {
      return [128, 128, 128];
    }
    const value: number = Number.parseInt(hex.substring(1), 16);
    if (Number.isNaN(value)) {
      return [128, 128, 128];
    }
    return [(value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF];
  }

  private toHex(rgb: number[]): string {
    const part = (v: number): string => {
      const clamped: number = Math.max(0, Math.min(255, Math.round(v)));
      const text: string = clamped.toString(16);
      return text.length === 1 ? `0${text}` : text;
    };
    return `#${part(rgb[0])}${part(rgb[1])}${part(rgb[2])}`;
  }

  /** 课程色 → 标题色：浅色模式压暗，深色模式提亮，保证与浅底/深底都有对比。 */
  private titleColor(): string {
    if (this.faded) {
      return CourseBlockColors.TextSecondary;
    }
    const base: number[] = this.rgb(this.color);
    const target: number[] = this.store.isDark ? [255, 255, 255] : [26, 26, 26];
    const ratio: number = this.store.isDark ? 0.62 : 0.55;
    const mixed: number[] = [
      base[0] + (target[0] - base[0]) * ratio,
      base[1] + (target[1] - base[1]) * ratio,
      base[2] + (target[2] - base[2]) * ratio
    ];
    return this.toHex(mixed);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      CourseTextColumn({
        wide: isTabletBreakpoint(this.store.breakpoint as BreakpointName),
        blockHeight: this.blockHeight,
        title: this.course.name,
        place: this.course.classroom,
        teacher: this.showTeacher ? this.course.teacher : '',
        titleColor: this.titleColor(),
        detailColor: this.store.isDark ? CourseBlockColors.TextSecondaryDark : CourseBlockColors.TextSecondary,
        hasBadge: this.conflictCount > 1
      })

      if (this.conflictCount > 1) {
        Row() {
          Blank()
          Text(`${this.conflictCount}`)
            .fontSize(9)
            .fontColor('#FFFFFF')
            .backgroundColor('#99000000')
            .borderRadius(Radius.Round)
            .width(CourseTextMetrics.BadgeSize)
            .height(CourseTextMetrics.BadgeSize)
            .textAlign(TextAlign.Center)
            .margin({ top: 2, right: 2 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)
        .alignItems(VerticalAlign.Top)
        .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height(this.blockHeight)
    .backgroundColor(this.blendedBackground())
    .borderRadius(Radius.Sm)
    .clip(true)
    .clickEffect({ level: ClickEffectLevel.LIGHT })
    .onClick(() => {
      this.onTap();
    })
    .gesture(LongPressGesture({ repeat: false }).onAction(() => {
      Haptics.longPress();
      this.onLongPress();
    }))
  }
}

// ArkUI 自定义布局（API 26 common.d.ts）：测量顺序和显示顺序分离，不在布局回调写状态。
@ComponentV2
struct CourseTextColumn {
  @Require @Param wide: boolean;
  @Require @Param blockHeight: number;
  @Require @Param title: string;
  @Require @Param place: string;
  @Require @Param teacher: string;
  @Require @Param titleColor: string;
  @Require @Param detailColor: string;
  @Require @Param hasBadge: boolean;

  private titleLine(): number {
    return this.wide ? CourseTextMetrics.WideTitleLine : CourseTextMetrics.TitleLine;
  }

  private detailLine(): number {
    return this.wide ? CourseTextMetrics.DetailLine : CourseTextMetrics.CompactDetailLine;
  }

  onMeasureSize(self: GeometryInfo, children: Measurable[], constraint: ConstraintSizeOptions): SizeResult {
    const width: number = constraint.maxWidth as number;
    const height: number = this.blockHeight;
    const inner: number = Math.max(0, width - CourseTextMetrics.Left - CourseTextMetrics.Right);
    // Text.lineHeight 数值单位为 fp，自定义布局的测量结果为 vp。
    const ui = this.getUIContext();
    const title: number = ui.px2vp(ui.fp2px(this.titleLine()));
    const detail: number = ui.px2vp(ui.fp2px(this.detailLine()));
    // 三个 Text 的顺序固定。缺失的字段直接分配零高度，不测量空字符串。
    const natural: ConstraintSizeOptions = { minWidth: inner, maxWidth: inner, minHeight: 0, maxHeight: height };
    const needs: number[] = [
      children[0].measure(natural).height,
      this.place ? children[1].measure(natural).height : 0,
      this.teacher ? children[2].measure(natural).height : 0
    ];
    const sizes: number[] = courseTextHeights(height, needs, [title, detail, detail],
      CourseTextMetrics.Gap, CourseTextMetrics.Top + CourseTextMetrics.Bottom);
    children.forEach((child: Measurable, i: number) => {
      if (sizes[i] !== needs[i] || sizes[i] === 0) {
        child.measure({ minWidth: inner, maxWidth: inner, minHeight: sizes[i], maxHeight: sizes[i] });
      }
    });
    return { width, height };
  }

  onPlaceChildren(self: GeometryInfo, children: Layoutable[], constraint: ConstraintSizeOptions): void {
    // 只有相邻的可见文字之间需要间距。
    let used: number = -CourseTextMetrics.Gap;
    children.forEach((child: Layoutable) => {
      if (child.measureResult.height > 0) {
        used += child.measureResult.height + CourseTextMetrics.Gap;
      }
    });
    let y: number = Math.max(0, Math.min(CourseTextMetrics.Top, this.blockHeight - used));
    children.forEach((child: Layoutable) => {
      child.layout({ x: CourseTextMetrics.Left, y });
      if (child.measureResult.height > 0) {
        y += child.measureResult.height + CourseTextMetrics.Gap;
      }
    });
  }

  build() {
    this.texts()
  }

  @Builder
  private texts() {
    Text(this.title)
      .courseTextStyle()
      .fontSize(this.wide ? CourseTextMetrics.WideTitle : FontSize.BodySm)
      .lineHeight(this.titleLine())
      .fontWeight(FontWeight.Medium)
      .fontColor(this.titleColor)
      .padding({ right: this.hasBadge ? CourseTextMetrics.BadgeSize : 0 })
    Text(this.place)
      .courseTextStyle()
      .fontSize(this.wide ? FontSize.BodySm : FontSize.Caption)
      .lineHeight(this.detailLine())
      .fontColor(this.detailColor)
    Text(this.teacher)
      .courseTextStyle()
      .fontSize(this.wide ? CourseTextMetrics.WideTeacher : FontSize.Caption)
      .lineHeight(this.detailLine())
      .fontColor(this.detailColor)
  }
}
