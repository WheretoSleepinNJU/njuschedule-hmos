/**
 * 课表周视图（features/timetable）拆出的展示零件与周页面数据源。
 *
 * 从 TimetableView.ets 拆分而来，包含以下组件：
 * - WeekHeaderRow：星期/日期行，独立 @ComponentV2，主题色（今天高亮）变化时只重绘这一行；
 * - TimetableActionButton：课表悬浮操作，主题色变化只重绘该按钮；
 * - WeekPageDataSource + makeWeekPageDataSource：Swiper + LazyForEach 的 25 周页面数据源。
 *
 * 这些组件带课表周视图语义（星期行/自由时间入口/周页面数据源），只服务 features/timetable，
 * 因此不放进 common/ui（那是跨功能通用组件）。
 */
import { FLOATING_ACTION_MATERIAL } from '../../common/ui/SystemMaterial';
import { AppStore } from '../../app/AppStore';
import { LegacyConfig } from '../../common/Constants';
import { Colors, FontSize, Radius, Spacing, TimetableMetrics } from '../../common/design/Tokens';

/** 星期/日期行：单独成组件，主题色（今天高亮）变化时只重绘这一行，不重绘 25 页课表。 */
@ComponentV2
export struct WeekHeaderRow {
  @Local store: AppStore = AppStore.connect();
  @Param week: number = 1;
  @Param labels: string[] = [];
  @Param dates: string[] = [];
  @Param todayColumn: number = -1;
  @Param showDate: boolean = true;

  build() {
    Row() {
      Column() {
        Text('')
      }
      .width(TimetableMetrics.TimeColumnWidth)
      .height(TimetableMetrics.HeaderHeight)

      ForEach(this.labels, (label: string, index: number) => {
        Column({ space: 2 }) {
          Text(label)
            .fontSize(FontSize.Caption)
            .fontColor(index === this.todayColumn ? this.store.accentDisplay : Colors.TextSecondary)
            .fontWeight(index === this.todayColumn ? FontWeight.Bold : FontWeight.Normal)
          if (this.showDate && index < this.dates.length) {
            Text(this.dates[index])
              .fontSize(FontSize.Caption)
              .fontColor(index === this.todayColumn ? this.store.accentDisplay : Colors.TextTertiary)
          }
        }
        .layoutWeight(1)
        .height(TimetableMetrics.HeaderHeight)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(Color.Transparent)
      }, (label: string, index: number) => `hdr-${this.week}-${label}-${index}`)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }
}

/** 自由时间课程有数量角标，回到本周只显示图标。 */
@ComponentV2
export struct TimetableActionButton {
  @Local store: AppStore = AppStore.connect();
  @Local isOn: boolean = false;
  @Require @Param icon: Resource;
  @Require @Param label: string;
  @Param count: number = 0;
  @Event onTap: () => void = () => {};

  build() {
    Toggle({ type: ToggleType.Button, isOn: $$this.isOn }) {
      if (this.count > 0) {
        // ArkUI blendMode：仅在强调色层内用 DST_OUT 镂空，露出与回到本周相同的沉浸光感材质。
        Stack() {
          Row()
            .width('100%')
            .height('100%')
            .borderRadius(Radius.Round)
            .backgroundColor('#E6' + this.store.accentDisplay.substring(1))
          SymbolGlyph(this.icon)
            .fontSize($r('sys.float.Title_M'))
            .fontColor([this.store.accentDisplay])
            .blendMode(BlendMode.DST_OUT, BlendApplyType.OFFSCREEN)
          // 先挖出角标圆底，再绘制数字，避免数字也被混合模式擦除。
          Circle()
            .width(TimetableMetrics.FloatingBadge)
            .height(TimetableMetrics.FloatingBadge)
            .offset({ x: Spacing.Md, y: -Spacing.Md })
            .blendMode(BlendMode.DST_OUT, BlendApplyType.OFFSCREEN)
          Text(`${this.count}`)
            .fontSize(FontSize.Caption)
            .fontColor(this.store.accentDisplay)
            .offset({ x: Spacing.Md, y: -Spacing.Md })
            .hitTestBehavior(HitTestMode.None)
        }
        .width('100%')
        .height('100%')
        .blendMode(BlendMode.SRC_OVER, BlendApplyType.OFFSCREEN)
      } else {
        SymbolGlyph(this.icon)
          .fontSize($r('sys.float.Title_M'))
          .fontColor([this.store.accentDisplay])
      }
    }
    .width(TimetableMetrics.FloatingSize)
    .height(TimetableMetrics.FloatingSize)
    .padding(0)
    .borderRadius(Radius.Round)
    .systemMaterial(FLOATING_ACTION_MATERIAL)
    .accessibilityText(this.label)
    .onChange((isOn: boolean) => {
      // 这里只触发一次操作，不保留选中态。
      if (isOn) {
        this.isOn = false;
        this.onTap();
      }
    })
  }
}

/** 周页面数据源：Swiper + LazyForEach 只构建可视/缓存页，避免 25 个课表页全量构建。 */
export class WeekPageDataSource implements IDataSource {
  private listeners: DataChangeListener[] = [];
  private weeks: number[] = [];

  constructor(weeks: number[]) {
    this.weeks = weeks;
  }

  totalCount(): number {
    return this.weeks.length;
  }

  getData(index: number): number {
    return this.weeks[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const pos: number = this.listeners.indexOf(listener);
    if (pos >= 0) {
      this.listeners.splice(pos, 1);
    }
  }
}

/** 构造 1..MAX_WEEKS 的周页面数据源（供 TimetableView 的 Swiper 使用）。 */
export function makeWeekPageDataSource(): WeekPageDataSource {
  const weeks: number[] = [];
  for (let i = 1; i <= LegacyConfig.MAX_WEEKS; i++) {
    weeks.push(i);
  }
  return new WeekPageDataSource(weeks);
}
