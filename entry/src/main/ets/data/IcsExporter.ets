/** 对齐南哪课表 CalendarExporter / IcsExporter（03ae14e），每次上课独立生成一个 VEVENT。 */
import { util } from '@kit.ArkTS';
import { ClassPeriod } from '../common/Constants';
import { DateUtils } from '../common/DateUtils';
import { Course } from './models/Models';

function escapeText(value: string): string {
  return value.replace(/\\/g, '\\\\').replace(/\r\n?|\n/g, '\\n')
    .replace(/;/g, '\\;').replace(/,/g, '\\,').replace(/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/g, '');
}

// RFC 5545 §3.1：续行空格也占一个字节，不能截断多字节字符。
function fold(line: string): string {
  let result: string = '';
  let bytes: number = 0;
  let start: number = 0;
  for (let i: number = 0; i < line.length; i++) {
    const code: number = line.codePointAt(i)!;
    const size: number = code < 128 ? 1 : code < 2048 ? 2 : code < 65536 ? 3 : 4;
    if (bytes + size > 75) {
      result += line.slice(start, i) + '\r\n ';
      start = i;
      bytes = 1;
    }
    bytes += size;
    if (size === 4) {
      i++;
    }
  }
  return result + line.slice(start);
}

function minutes(value: string): number {
  if (!/^([01]?\d|2[0-3]):[0-5]?\d$/.test(value)) {
    throw new Error('无效的作息时间');
  }
  const parts: string[] = value.split(':');
  return Number(parts[0]) * 60 + Number(parts[1]);
}

function utc(date: Date): string {
  return date.toISOString().replace(/[-:]/g, '').replace(/\.\d{3}/, '');
}

export function icsFileName(name: string): string {
  const safe: string = name.replace(/[\\/:*?"<>|\x00-\x1F]/g, '_').trim();
  return Array.from(safe || '南哪课表').slice(0, 60).join('') + '.ics';
}

export function encodeIcs(name: string, courses: Course[], periods: ClassPeriod[], currentWeek: number,
  now: Date = new Date()): string {
  const monday: Date = DateUtils.mondayOf(now);
  // 课表按上海时间排课，设备切换时区也不改变作息对应的 UTC 时刻。
  const base: number = Date.UTC(monday.getFullYear(), monday.getMonth(), monday.getDate(), -8);
  const stamp: string = utc(now);
  const lines: string[] = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//idealclover//NJU Schedule//ZH-CN',
    'CALSCALE:GREGORIAN', 'X-WR-CALNAME:' + escapeText(name)];
  const encoder: util.TextEncoder = new util.TextEncoder();
  const base64: util.Base64Helper = new util.Base64Helper();
  let index: number = 0;
  for (const course of courses) {
    if (course.weekTime === 0) {
      continue;
    }
    const first: number = course.startTime - 1;
    const last: number = first + course.timeCount;
    if (course.weekTime < 1 || course.weekTime > 7 || first < 0 || last < first || last >= periods.length) {
      throw new Error('无效的课程节次');
    }
    if (course.weeks.length === 0) {
      continue;
    }
    const from: number = minutes(periods[first].start);
    const to: number = minutes(periods[last].end);
    if (to <= from) {
      throw new Error('无效的课程时长');
    }
    for (const week of new Set<number>(course.weeks)) {
      if (!Number.isInteger(week) || week < 1) {
        throw new Error('无效的课程周次');
      }
      const days: number = (week - currentWeek) * 7 + course.weekTime - 1;
      const day: number = base + days * 86400000;
      const start: Date = new Date(day + from * 60000);
      const end: Date = new Date(day + to * 60000);
      // UID 与上游使用相同的 JSON 字段顺序及无填充 Base64URL，重复导出保持稳定。
      const key: string = JSON.stringify([name, course.name, start.toISOString(), end.toISOString(),
        course.classroom, index++]);
      const uid: string = base64.encodeToStringSync(encoder.encodeInto(key))
        .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
      lines.push('BEGIN:VEVENT', 'UID:' + uid + '@nju-schedule.idealclover', 'DTSTAMP:' + stamp,
        'DTSTART:' + utc(start), 'DTEND:' + utc(end), 'SUMMARY:' + escapeText(course.name));
      if (course.classroom) {
        lines.push('LOCATION:' + escapeText(course.classroom));
      }
      if (course.info) {
        lines.push('DESCRIPTION:' + escapeText(course.info));
      }
      lines.push('END:VEVENT');
    }
  }
  if (index === 0) {
    return '';
  }
  lines.push('END:VCALENDAR');
  return lines.map(fold).join('\r\n') + '\r\n';
}
