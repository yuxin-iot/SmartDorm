// entry/src/main/ets/service/RuleEngine.ets
import { Action, ActionOp, CondField, CondOp, Condition, Rule, RuleLogic, RuleLog } from '../model/Rule';
import { TICK_MS } from '../common/Constants';

/** 引擎读设备、写设备、取时间都走这个接口，页面实现它，测试用桩实现它 */
export interface DeviceContext {
  read(deviceId: string, field: CondField): number | undefined;
  setValue(deviceId: string, value: number): void;
  toggle(deviceId: string): void;
  notify(title: string, content: string): void;
  hour(): number;
}

export class RuleEngine {
  private lastFire: Map<string, number> = new Map();
  private ticking: boolean = false;

  /** 条件求值：AND 全成立，OR 任一成立；空条件视为无效 */
  evaluate(rule: Rule, ctx: DeviceContext): boolean {
    if (rule.conditions.length === 0) {
      return false;                       // 坑一：空条件不判 false 会每轮都命中
    }
    const hit: boolean[] = rule.conditions.map((c: Condition) => this.test(c, ctx));
    return rule.logic === RuleLogic.AND
      ? hit.every((v: boolean) => v)
      : hit.some((v: boolean) => v);
  }

  private test(c: Condition, ctx: DeviceContext): boolean {
    if (c.field === CondField.TIME) {
      const h: number = ctx.hour();
      const end: number = c.threshold2 ?? c.threshold;
      return c.threshold <= end
        ? (h >= c.threshold && h <= end)
        : (h >= c.threshold || h <= end);   // 坑二：跨天窗口，23:00 → 次日 1:00
    }
    const v: number | undefined = ctx.read(c.deviceId, c.field);
    if (v === undefined) {
      return false;                       // 设备离线，条件一律不成立
    }
    switch (c.op) {
      case CondOp.GT: return v > c.threshold;
      case CondOp.GE: return v >= c.threshold;
      case CondOp.LT: return v < c.threshold;
      case CondOp.LE: return v <= c.threshold;
      case CondOp.EQ: return Math.abs(v - c.threshold) < 0.01;   // 坑三：浮点等值要容差
      default: return false;
    }
  }

  /** 一轮扫描：按优先级从高到低，命中的执行动作并产出日志 */
  async runCycle(rules: Rule[], ctx: DeviceContext): Promise<RuleLog[]> {
    const logs: RuleLog[] = [];
    if (this.ticking) {
      return logs;                        // 上一轮没跑完，放弃本轮
    }
    this.ticking = true;
    const sorted: Rule[] = rules
      .filter((r: Rule) => r.enabled)
      .sort((a: Rule, b: Rule) => b.priority - a.priority);
    for (const rule of sorted) {
      const now: number = Date.now();
      const last: number = this.lastFire.get(rule.id) ?? 0;
      if (now - last < TICK_MS) {
        continue;                       // 同一规则最短间隔，防抖
      }
      if (!this.evaluate(rule, ctx)) {
        continue;
      }
      this.lastFire.set(rule.id, now);
      await this.applyActions(rule, ctx);
      logs.push(this.buildLog(rule, now));
    }
    this.ticking = false;
    return logs;
  }

  private async applyActions(rule: Rule, ctx: DeviceContext): Promise<void> {
    for (const a of rule.actions) {
      if (a.op === ActionOp.SET) {
        ctx.setValue(a.deviceId, a.value);
      } else if (a.op === ActionOp.TOGGLE) {
        ctx.toggle(a.deviceId);
      } else if (a.op === ActionOp.DELAY) {
        await this.sleep(a.delaySec * 1000);
        ctx.setValue(a.deviceId, a.value);
      } else if (a.op === ActionOp.NOTIFY) {
        ctx.notify(rule.name, '规则已执行');
      }
    }
  }

  private sleep(ms: number): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      setTimeout(() => resolve(), ms);
    });
  }

  private buildLog(rule: Rule, t: number): RuleLog {
    return {
      id: `${rule.id}-${t}`,
      ruleId: rule.id,
      ruleName: rule.name,
      triggeredAt: t,
      detail: rule.actions.map((a: Action) => a.op).join(' / '),
      costMs: Date.now() - t
    };
  }
}
