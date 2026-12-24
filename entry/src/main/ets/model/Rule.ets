// entry/src/main/ets/model/Rule.ets

/** 条件里比较的字段，跟 Device 的数值一一对应 */
export enum CondField {
  TEMP = 'temp',
  HUMI = 'humi',
  LUX = 'lux',
  PRESENCE = 'presence',
  TIME = 'time'
}

export enum CondOp {
  GT = '>',
  GE = '>=',
  LT = '<',
  LE = '<=',
  EQ = '='
}

export enum RuleLogic {
  AND = 'AND',
  OR = 'OR'
}

export enum ActionOp {
  SET = 'set',
  TOGGLE = 'toggle',
  DELAY = 'delay',
  NOTIFY = 'notify'
}

export interface Condition {
  deviceId: string;
  field: CondField;
  op: CondOp;
  threshold: number;
  threshold2?: number;
}

export interface Action {
  deviceId: string;
  op: ActionOp;
  value: number;
  delaySec: number;
}

export interface Rule {
  id: string;
  name: string;
  enabled: boolean;
  priority: number;
  logic: RuleLogic;
  conditions: Condition[];
  actions: Action[];
  lastFiredAt?: number;
}

export interface RuleLog {
  id: string;
  ruleId: string;
  ruleName: string;
  triggeredAt: number;
  detail: string;
  costMs: number;
}
