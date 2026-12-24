/**
 * 规则引擎单元测试（可脱离设备运行）
 *
 * 做法：用 DevEco 自带的 typescript 把服务层的 .ets 当场转成 CommonJS 再 require，
 * 因此测的是仓库里真实的 RuleEngine 源码，不是复制一份逻辑。
 * DeviceContext 用 MockContext 代替，页面换成一堆可控数值。
 *
 * 运行（Windows，PowerShell 里）：
 *   & "D:\zyx20240313215\DevEco Studio\tools\node\node.exe" test\rule-engine.test.mjs
 * 若 DevEco 不在默认位置，先设 TS_PATH 环境变量指向 typescript.js。
 */
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';

const requireFromHere = createRequire(import.meta.url);
const TS_PATH = process.env.TS_PATH ||
  'D:\\zyx20240313215\\DevEco Studio\\tools\\hvigor\\hvigor\\node_modules\\typescript\\lib\\typescript.js';
const ts = requireFromHere(TS_PATH);

const ROOT = path.resolve(process.cwd(), 'entry/src/main/ets');
const cache = new Map();

function loadModule(rel) {
  const file = path.join(ROOT, rel);
  if (cache.has(file)) {
    return cache.get(file).exports;
  }
  const src = fs.readFileSync(file, 'utf8');
  const out = ts.transpileModule(src, {
    compilerOptions: {
      module: ts.ModuleKind.CommonJS,
      target: ts.ScriptTarget.ES2020
    }
  }).outputText;
  const mod = { exports: {} };
  cache.set(file, mod);
  const localRequire = (p) => {
    const abs = path.resolve(path.dirname(file), p);
    const withExt = abs.endsWith('.ets') ? abs : abs + '.ets';
    return loadModule(path.relative(ROOT, withExt).split(path.sep).join('/'));
  };
  const fn = new Function('exports', 'require', 'module', out);
  fn(mod.exports, localRequire, mod);
  return mod.exports;
}

const { RuleEngine } = loadModule('service/RuleEngine.ets');
const { CondField, CondOp, RuleLogic, ActionOp } = loadModule('model/Rule.ets');

/** 页面里的 DeviceViewModel 换成一堆可写的数字 */
class MockContext {
  constructor(opt = {}) {
    this.temp = opt.temp ?? 26.4;
    this.humi = opt.humi ?? 58;
    this.lux = opt.lux ?? 620;
    this.presence = opt.presence ?? true;
    this.hourNow = opt.hour ?? 12;
    this.values = Object.assign({ 'D-01': 60, 'D-02': 26, 'D-03': 30, 'D-04': 60 }, opt.values ?? {});
    this.offline = opt.offline ?? [];
    this.calls = [];
  }

  read(deviceId, field) {
    if (this.offline.indexOf(deviceId) >= 0) return undefined; // 取不到值的设备
    if (field === CondField.TEMP) return this.temp;
    if (field === CondField.HUMI) return this.humi;
    if (field === CondField.LUX) return this.lux;
    if (field === CondField.PRESENCE) return this.presence ? 1 : 0;
    return this.values[deviceId];
  }

  setValue(deviceId, value) {
    this.values[deviceId] = value;
    this.calls.push(`set ${deviceId}=${value}`);
  }

  toggle(deviceId) {
    this.calls.push(`toggle ${deviceId}`);
  }

  notify(title, content) {
    this.calls.push(`notify ${title}`);
  }

  hour() {
    return this.hourNow;
  }
}

function rule(opt) {
  return {
    id: opt.id,
    name: opt.name,
    enabled: opt.enabled ?? true,
    priority: opt.priority ?? 1,
    logic: opt.logic ?? RuleLogic.AND,
    conditions: opt.conditions,
    actions: opt.actions
  };
}

const setAc = { deviceId: 'D-02', op: ActionOp.SET, value: 24, delaySec: 0 };

const cases = [
  {
    name: '正常-01 温度>28 且有人 → 空调开到 24℃',
    rule: rule({
      id: 'R1', name: '太热开空调',
      conditions: [
        { deviceId: 'D-02', field: CondField.TEMP, op: CondOp.GT, threshold: 28 },
        { deviceId: 'D-02', field: CondField.PRESENCE, op: CondOp.EQ, threshold: 1 }
      ],
      actions: [setAc]
    }),
    ctx: new MockContext({ temp: 29.2, presence: true }),
    expectFire: true
  },
  {
    name: '正常-02 AND 条件一真一假 → 不执行',
    rule: rule({
      id: 'R2', name: '又热又干才开',
      conditions: [
        { deviceId: 'D-02', field: CondField.TEMP, op: CondOp.GT, threshold: 28 },
        { deviceId: 'D-04', field: CondField.HUMI, op: CondOp.LT, threshold: 40 }
      ],
      actions: [setAc]
    }),
    ctx: new MockContext({ temp: 29.2, humi: 58 }),
    expectFire: false
  },
  {
    name: '正常-03 OR 逻辑下任一成立 → 执行',
    rule: rule({
      id: 'R3', name: '干或暗就补光',
      logic: RuleLogic.OR,
      conditions: [
        { deviceId: 'D-04', field: CondField.HUMI, op: CondOp.LT, threshold: 40 },
        { deviceId: 'D-03', field: CondField.LUX, op: CondOp.LT, threshold: 120 }
      ],
      actions: [{ deviceId: 'D-01', op: ActionOp.SET, value: 80, delaySec: 0 }]
    }),
    ctx: new MockContext({ humi: 58, lux: 96 }),
    expectFire: true
  },
  {
    name: '正常-04 两条都命中时按优先级降序执行',
    rule: null,
    rules: [
      rule({
        id: 'P1', name: '低优先级', priority: 1,
        conditions: [{ deviceId: 'D-02', field: CondField.TEMP, op: CondOp.GT, threshold: 20 }],
        actions: [{ deviceId: 'D-01', op: ActionOp.SET, value: 10, delaySec: 0 }]
      }),
      rule({
        id: 'P9', name: '高优先级', priority: 9,
        conditions: [{ deviceId: 'D-02', field: CondField.TEMP, op: CondOp.GT, threshold: 20 }],
        actions: [{ deviceId: 'D-01', op: ActionOp.SET, value: 90, delaySec: 0 }]
      })
    ],
    ctx: new MockContext({ temp: 25 }),
    expectOrder: ['P9', 'P1']
  },
  {
    name: '边界-01 温度正好 28，op 为 > → 不命中',
    rule: rule({
      id: 'B1', name: '阈值边界 GT',
      conditions: [{ deviceId: 'D-02', field: CondField.TEMP, op: CondOp.GT, threshold: 28 }],
      actions: [setAc]
    }),
    ctx: new MockContext({ temp: 28 }),
    expectFire: false
  },
  {
    name: '边界-02 温度正好 28，op 为 >= → 命中',
    rule: rule({
      id: 'B2', name: '阈值边界 GE',
      conditions: [{ deviceId: 'D-02', field: CondField.TEMP, op: CondOp.GE, threshold: 28 }],
      actions: [setAc]
    }),
    ctx: new MockContext({ temp: 28 }),
    expectFire: true
  },
  {
    name: '边界-03 浮点等值 26.4000001 = 26.4 → 命中（容差 0.01）',
    rule: rule({
      id: 'B3', name: '浮点等值',
      conditions: [{ deviceId: 'D-02', field: CondField.TEMP, op: CondOp.EQ, threshold: 26.4 }],
      actions: [setAc]
    }),
    ctx: new MockContext({ temp: 26.4000001 }),
    expectFire: true
  },
  {
    name: '边界-04 时间窗 23→1 跨天，当前 0 点 → 命中',
    rule: rule({
      id: 'B4', name: '夜间湿度',
      conditions: [{ deviceId: 'D-04', field: CondField.TIME, op: CondOp.GE, threshold: 23, threshold2: 1 }],
      actions: [{ deviceId: 'D-04', op: ActionOp.SET, value: 45, delaySec: 0 }]
    }),
    ctx: new MockContext({ hour: 0 }),
    expectFire: true
  },
  {
    name: '边界-05 时间窗 23→1 跨天，当前 12 点 → 不命中',
    rule: rule({
      id: 'B5', name: '夜间湿度反面',
      conditions: [{ deviceId: 'D-04', field: CondField.TIME, op: CondOp.GE, threshold: 23, threshold2: 1 }],
      actions: [{ deviceId: 'D-04', op: ActionOp.SET, value: 45, delaySec: 0 }]
    }),
    ctx: new MockContext({ hour: 12 }),
    expectFire: false
  },
  {
    name: '异常-01 空条件 → 一律不命中',
    rule: rule({ id: 'E1', name: '空条件', conditions: [], actions: [setAc] }),
    ctx: new MockContext({}),
    expectFire: false
  },
  {
    name: '异常-02 设备离线（read 返回 undefined）→ 不命中',
    rule: rule({
      id: 'E2', name: '离线设备',
      conditions: [{ deviceId: 'D-99', field: CondField.TEMP, op: CondOp.GT, threshold: 10 }],
      actions: [setAc]
    }),
    ctx: new MockContext({ offline: ['D-99'] }),
    expectFire: false
  },
  {
    name: '异常-03 规则被禁用 → runCycle 直接跳过',
    rule: rule({
      id: 'E3', name: '禁用规则', enabled: false,
      conditions: [{ deviceId: 'D-02', field: CondField.TEMP, op: CondOp.GT, threshold: 20 }],
      actions: [setAc]
    }),
    ctx: new MockContext({ temp: 30 }),
    expectFire: false
  },
  {
    name: '异常-04 同一 TICK 内重复调用 → 防抖，只执行一次',
    rule: rule({
      id: 'E4', name: '防抖',
      conditions: [{ deviceId: 'D-02', field: CondField.TEMP, op: CondOp.GT, threshold: 20 }],
      actions: [setAc]
    }),
    ctx: new MockContext({ temp: 30 }),
    expectFire: true,
    twice: true
  }
];

async function runOne(c) {
  const engine = new RuleEngine();
  const ctx = c.ctx;
  const rules = c.rules ?? [c.rule];

  if (c.expectOrder) {
    const logs = await engine.runCycle(rules, ctx);
    const order = logs.map((l) => l.ruleId);
    return {
      pass: order.join(',') === c.expectOrder.join(','),
      actual: `执行顺序 ${order.join(' → ') || '无'}，动作 ${ctx.calls.join('; ') || '无'}`
    };
  }

  const first = await engine.runCycle(rules, ctx);
  const fired = first.length > 0;
  if (c.twice) {
    const second = await engine.runCycle(rules, ctx);
    return {
      pass: fired && second.length === 0 && ctx.calls.length === 1,
      actual: `首轮 ${first.length} 条、次轮 ${second.length} 条，动作次数 ${ctx.calls.length}`
    };
  }
  return {
    pass: fired === c.expectFire,
    actual: `命中 ${fired ? '是' : '否'}，日志 ${first.length} 条，动作 ${ctx.calls.join('; ') || '无'}`
  };
}

let ok = 0;
for (const c of cases) {
  const r = await runOne(c);
  if (r.pass) {
    ok++;
  }
  console.log(`${r.pass ? 'PASS' : 'FAIL'} | ${c.name}\n       实际：${r.actual}`);
}
console.log(`\n合计 ${cases.length} 条，通过 ${ok} 条，失败 ${cases.length - ok} 条`);
process.exit(ok === cases.length ? 0 : 1);