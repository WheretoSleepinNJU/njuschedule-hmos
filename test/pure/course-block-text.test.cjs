const { test } = require('node:test');
const assert = require('node:assert/strict');
const { courseTextHeights } = require('../.build/features/timetable/CourseBlockText.cjs');

const layout = (height, needs) => courseTextHeights(height, needs, [20, 16, 16], 2);

test('小块保留一行地点后尽可能多显示课名', () => {
  assert.deepEqual(layout(38, [100, 80, 16]), [20, 16, 0]);
  assert.deepEqual(layout(70, [100, 80, 16]), [40, 16, 0]);
  assert.deepEqual(layout(32, [100, 80, 16]), [0, 32, 0]);
});

test('长课名优先保留三行，之后地点优先扩展，地点短时课名可超过三行', () => {
  assert.deepEqual(layout(78, [120, 80, 16]), [60, 16, 0]);
  assert.deepEqual(layout(114, [120, 80, 16]), [60, 48, 0]);
  assert.deepEqual(layout(114, [120, 16, 16]), [80, 16, 0]);
  assert.deepEqual(layout(114, [20.1, 80, 16]), [20, 80, 0]);
});

test('可压缩留白以容纳三行课名，短课名不强占三行', () => {
  assert.deepEqual(courseTextHeights(80, [100, 32, 0], [20, 16, 16], 2, 7), [60, 16, 0]);
  assert.deepEqual(courseTextHeights(64, [80, 42, 0], [16, 14, 14], 2, 7), [48, 14, 0]);
  assert.deepEqual(courseTextHeights(96, [16, 56, 14], [16, 14, 14], 2, 7), [16, 56, 0]);
});

test('短地点释放空间给课名，教师最后显示', () => {
  assert.deepEqual(layout(78, [100, 16, 16]), [60, 16, 0]);
  assert.deepEqual(layout(78, [40, 16, 16]), [40, 16, 16]);
  assert.deepEqual(layout(60, [100, 0, 16]), [60, 0, 0]);
});

test('不同高度只排完整行，文字和间距之和不超出内容区', () => {
  for (let height = 25; height <= 240; height++) {
    for (const place of [0, 16, 32, 128]) {
      const sizes = layout(height, [120, place, 16]);
      const gaps = sizes.filter(Boolean).length - 1;
      assert.ok(sizes.reduce((a, b) => a + b) + 2 * gaps <= height);
      assert.equal(sizes[0] % 20, 0);
      assert.equal(sizes[1] % 16, 0);
      if (height >= (place ? 78 : 60)) assert.ok(sizes[0] >= 60);
      if (place && height >= 38) assert.ok(sizes[0] && sizes[1]);
    }
  }
});

test('系统字体缩放产生小数行高时，刚好容纳三行课名和一行地点', () => {
  for (const scale of [1.03, 1.09, 1.2, 1.3]) {
    const title = 20 * scale;
    const detail = 16 * scale;
    const height = 3 * title + 2 + detail;
    assert.deepEqual(courseTextHeights(height, [200, 200, 0], [title, detail, detail], 2, 7),
      [3 * title, detail, 0]);
  }
});
