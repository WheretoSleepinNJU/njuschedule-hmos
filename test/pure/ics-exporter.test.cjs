const { test } = require('node:test');
const assert = require('node:assert/strict');
const { encodeIcs, icsFileName } = require('../.build/data/IcsExporter.cjs');

// 与上游 test/Utils/ics_exporter_test.dart 使用相同的周日与非连续周次样例。
const now = new Date(2026, 9, 25);
const periods = [{ start: '08:00', end: '08:50' }, { start: '09:00', end: '09:50' }];
const course = { name: '算法,进阶;\\专题\n中文😀', weeks: [1, 3, 3], weekTime: 7, startTime: 1,
  timeCount: 1, classroom: '仙林101', info: '备注\r\n第二行' };
const other = { ...course, weeks: [2], weekTime: 2, startTime: 2, timeCount: 0, classroom: '鼓楼202' };
const free = { ...course, name: '时间待定', weekTime: 0, startTime: 0 };
const encode = (courses, week = 1, date = now) => encodeIcs('课表;甲', courses, periods, week, date);
const unfold = text => text.replaceAll('\r\n ', '');

test('ICS 按当前周、星期和作息生成 UTC 日程，去重周次、保留同名课程', () => {
  const text = unfold(encode([course, other, free]));
  assert.equal(text.match(/BEGIN:VEVENT/g).length, 3);
  assert.ok(text.includes('DTSTART:20261025T000000Z\r\nDTEND:20261025T015000Z'));
  assert.ok(text.includes('DTSTART:20261108T000000Z'));
  assert.ok(text.includes('DTSTART:20261027T010000Z'));
  assert.ok(text.includes('LOCATION:仙林101'));
  assert.ok(!text.includes('时间待定'));
  assert.ok(encode([course], 2).includes('DTSTART:20261018T000000Z'));
});

test('ICS 逐行按 UTF-8 字节折行，转义文本并阻止换行注入', () => {
  const text = encode([{ ...course, info: '备注\r\n第二行\nBEGIN:VEVENT' + '中文😀'.repeat(50) }]);
  for (const line of text.split('\r\n')) {
    assert.ok(Buffer.byteLength(line) <= 75);
    assert.equal(Buffer.from(line).toString(), line);
  }
  assert.ok(text.endsWith('END:VCALENDAR\r\n'));
  assert.ok(unfold(text).includes('SUMMARY:算法\\,进阶\\;\\\\专题\\n中文😀'));
  assert.ok(unfold(text).includes('DESCRIPTION:备注\\n第二行\\nBEGIN:VEVENT' + '中文😀'.repeat(50)));
  assert.ok(unfold(text).includes('X-WR-CALNAME:课表\\;甲'));
});

test('ICS 每次上课的 UID 与上游一致，重复导出稳定', () => {
  const ids = date => unfold(encode([course, other], 1, date)).match(/^UID:.+$/gm);
  const uids = ids(now);
  assert.equal(new Set(uids).size, 3);
  assert.deepEqual(uids, ids(new Date(2026, 9, 25, 12)));
  const key = ['课表;甲', course.name, '2026-10-25T00:00:00.000Z', '2026-10-25T01:50:00.000Z', '仙林101', 0];
  assert.equal(uids[0], 'UID:' + Buffer.from(JSON.stringify(key)).toString('base64url') + '@nju-schedule.idealclover');
});

test('ICS 空课表不生成文件，节次和时间错误时整表失败', () => {
  assert.equal(encode([free, { ...course, weeks: [] }]), '');
  for (const invalid of [{ startTime: 0 }, { weeks: [0] }, { weekTime: 8 }, { timeCount: 2 }, { timeCount: -1 }]) {
    assert.throws(() => encode([course, { ...course, ...invalid }]));
  }
  for (const end of ['24:00', '09:60', '08:00', '07:00', 'abc']) {
    assert.throws(() => encodeIcs('甲', [course], [periods[0], { end }], 1, now));
  }
});

test('ICS 文件名清理路径字符，最多 60 个 Unicode 字符', () => {
  assert.equal(icsFileName('  秋/冬:课表  '), '秋_冬_课表.ics');
  assert.equal(icsFileName(' '), '南哪课表.ics');
  assert.equal(icsFileName('😀'.repeat(61)), '😀'.repeat(60) + '.ics');
});
