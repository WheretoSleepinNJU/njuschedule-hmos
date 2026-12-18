// fp 转 vp 后行高可能有小数，消除临界值相减时的浮点误差。
function wholeLines(height: number, line: number): number {
  return Math.max(0, Math.floor(height / line + 1e-9));
}

/** 依次返回课名、地点、教师的高度（vp）。短课名不占空行，长课名优先保留三行。 */
export function courseTextHeights(height: number, needs: number[], lines: number[], gap: number,
  padding: number = 0): number[] {
  // ArkUI 的测量结果经过像素取整，向上取整可能把单行误算成两行。
  const counts: number[] = needs.map((need: number, i: number) =>
    need > 0 ? Math.max(1, Math.round(need / lines[i])) : 0);
  const placeMinimum: number = counts[1] > 0 ? lines[1] + gap : 0;
  const titleGoal: number = Math.min(3, counts[0]) * lines[0];
  // 优先让出上下留白。放不下三行时，保留一行地点后尽量多显示课名。
  const available: number = Math.min(height, Math.max(height - padding, titleGoal + placeMinimum));
  const titleReserve: number = Math.min(titleGoal,
    wholeLines(available - placeMinimum, lines[0]) * lines[0]);

  // 地点先使用预留之外的空间，课名可继续扩展，教师只用余量。
  const place = Math.min(counts[1], wholeLines(available - occupied(titleReserve, gap), lines[1])) * lines[1];
  const remaining = available - occupied(place, gap);
  const title = Math.min(counts[0], wholeLines(remaining, lines[0])) * lines[0];
  const teacher = Math.min(counts[2], wholeLines(remaining - occupied(title, gap), lines[2])) * lines[2];
  return [title, place, teacher];
}

function occupied(height: number, gap: number): number {
  return height > 0 ? height + gap : 0;
}
