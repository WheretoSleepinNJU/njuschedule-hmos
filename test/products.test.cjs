'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const ROOT = path.resolve(__dirname, '..');

/**
 * 读取 JSON5 子集（本项目配置只用到对象/数组/字符串/数字/布尔与注释、尾逗号）。
 * 避免为测试额外引入依赖。
 */
function parseJson5(source) {
  let out = '';
  let inString = false;
  let quote = '';
  for (let i = 0; i < source.length; i++) {
    const ch = source[i];
    if (inString) {
      out += ch;
      if (ch === '\\') {
        out += source[++i] ?? '';
      } else if (ch === quote) {
        inString = false;
      }
      continue;
    }
    if (ch === '"' || ch === "'") {
      inString = true;
      quote = ch;
      out += ch === '"' ? '"' : '"';
      continue;
    }
    if (ch === '/' && source[i + 1] === '/') {
      while (i < source.length && source[i] !== '\n') {
        i++;
      }
      out += '\n';
      continue;
    }
    if (ch === '/' && source[i + 1] === '*') {
      i += 2;
      while (i < source.length && !(source[i] === '*' && source[i + 1] === '/')) {
        i++;
      }
      i++;
      continue;
    }
    out += ch;
  }
  // 去掉尾逗号
  out = out.replace(/,\s*([}\]])/g, '$1');
  return JSON.parse(out);
}

const appProfile = parseJson5(fs.readFileSync(path.join(ROOT, 'build-profile.json5'), 'utf8'));
const moduleProfile = parseJson5(fs.readFileSync(path.join(ROOT, 'entry', 'build-profile.json5'), 'utf8'));
const appJson = parseJson5(fs.readFileSync(path.join(ROOT, 'AppScope', 'app.json5'), 'utf8')).app;

const products = appProfile.app.products ?? [];
const byName = new Map(products.map((product) => [product.name, product]));

test('build-profile defines default and dev products', () => {
  assert.ok(byName.has('default'), 'missing default product');
  assert.ok(byName.has('dev'), 'missing dev product');
});

test('default product keeps the official identity', () => {
  const product = byName.get('default');
  assert.equal(product.bundleName, undefined, 'default must inherit AppScope bundleName');
  assert.equal(product.label, undefined, 'default must inherit AppScope label');
  assert.equal(appJson.bundleName, 'com.njuschedulenext.jesse');
});

test('dev product uses an isolated bundle name and label', () => {
  const product = byName.get('dev');
  assert.equal(product.bundleName, 'com.njuschedulenext.jesse.dev');
  assert.equal(product.label, '$string:app_name_dev');
  assert.notEqual(product.bundleName, appJson.bundleName, 'dev bundleName must differ from default');
});

test('dev product declares its resource directories', () => {
  const product = byName.get('dev');
  const directories = product.resource?.directories ?? [];
  assert.ok(directories.includes('./AppScope/dev/resources'), 'missing AppScope dev resource directory');
});

test('dev resources define the required strings', () => {
  const appStrings = parseJson5(
    fs.readFileSync(path.join(ROOT, 'AppScope', 'dev', 'resources', 'base', 'element', 'string.json'), 'utf8'));
  const moduleStrings = parseJson5(
    fs.readFileSync(path.join(ROOT, 'entry', 'src', 'dev', 'resources', 'base', 'element', 'string.json'), 'utf8'));
  const appStringNames = new Set(appStrings.string.map((entry) => entry.name));
  const moduleStringNames = new Set(moduleStrings.string.map((entry) => entry.name));
  assert.ok(appStringNames.has('app_name_dev'), 'AppScope dev strings missing app_name_dev');
  assert.ok(moduleStringNames.has('EntryAbility_label_dev'), 'module dev strings missing EntryAbility_label_dev');
  assert.ok(moduleStringNames.has('widget_label_dev'), 'module dev strings missing widget_label_dev');
});

test('entry module declares the dev target', () => {
  const targets = moduleProfile.targets ?? [];
  const dev = targets.find((target) => target.name === 'dev');
  assert.ok(dev, 'entry build-profile missing dev target');
  const directories = dev.resource?.directories ?? [];
  assert.ok(directories.includes('./src/dev/resources'), 'dev target missing module dev resources');
  const labels = new Map((dev.source?.abilities ?? []).map((ability) => [ability.name, ability.label]));
  assert.equal(labels.get('EntryAbility'), '$string:EntryAbility_label_dev');
});

test('dev target is bound to the dev product', () => {
  const entry = (appProfile.modules ?? []).find((module) => module.name === 'entry');
  assert.ok(entry, 'missing entry module');
  const devTarget = (entry.targets ?? []).find((target) => target.name === 'dev');
  assert.ok(devTarget, 'entry module missing dev target binding');
  assert.deepEqual(devTarget.applyToProducts, ['dev']);
  const defaultTarget = (entry.targets ?? []).find((target) => target.name === 'default');
  assert.deepEqual(defaultTarget.applyToProducts, ['default']);
});
