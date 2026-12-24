// entry/src/main/ets/db/RuleStore.ets
import { relationalStore } from '@kit.ArkData';
import { AppDatabase } from './AppDatabase';
import { Action, Condition, Rule, RuleLogic, RuleLog } from '../model/Rule';

export class RuleStore {

  static async insertRule(rule: Rule): Promise<string> {
    const bucket: relationalStore.ValuesBucket = {
      'id': rule.id,
      'name': rule.name,
      'enabled': rule.enabled ? 1 : 0,
      'priority': rule.priority,
      'logic': rule.logic,
      'conditions': JSON.stringify(rule.conditions),
      'actions': JSON.stringify(rule.actions)
    };
    const rowId: number = await AppDatabase.insert('rule', bucket);
    return rowId > 0 ? rule.id : '';
  }

  static async queryRules(): Promise<Rule[]> {
    const rs: relationalStore.ResultSet =
      await AppDatabase.query('SELECT * FROM rule ORDER BY priority DESC');
    const list: Rule[] = [];
    while (rs.goToNextRow()) {
      list.push({
        id: rs.getString(rs.getColumnIndex('id')),
        name: rs.getString(rs.getColumnIndex('name')),
        enabled: rs.getLong(rs.getColumnIndex('enabled')) === 1,
        priority: rs.getLong(rs.getColumnIndex('priority')),
        logic: rs.getString(rs.getColumnIndex('logic')) === 'OR' ? RuleLogic.OR : RuleLogic.AND,
        conditions: JSON.parse(rs.getString(rs.getColumnIndex('conditions'))) as Condition[],
        actions: JSON.parse(rs.getString(rs.getColumnIndex('actions'))) as Action[]
      });
    }
    rs.close();
    return list;
  }

  static async setEnabled(id: string, enabled: boolean): Promise<void> {
    const bucket: relationalStore.ValuesBucket = { 'enabled': enabled ? 1 : 0 };
    await AppDatabase.updateRow('rule', bucket, 'id', id);
  }

  static async deleteRule(id: string): Promise<void> {
    await AppDatabase.deleteRow('rule', 'id', id);
  }


  static async insertLog(log: RuleLog): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'id': log.id,
      'ruleId': log.ruleId,
      'ruleName': log.ruleName,
      'triggeredAt': log.triggeredAt,
      'detail': log.detail,
      'costMs': log.costMs
    };
    await AppDatabase.insert('rule_log', bucket);
  }

  static async clearLogs(): Promise<void> {
    await AppDatabase.get().executeSql('DELETE FROM rule_log');
  }

  static async queryLogs(limit: number): Promise<RuleLog[]> {
    const rs: relationalStore.ResultSet =
      await AppDatabase.query(`SELECT * FROM rule_log ORDER BY triggeredAt DESC LIMIT ${limit}`);
    const list: RuleLog[] = [];
    while (rs.goToNextRow()) {
      list.push({
        id: rs.getString(rs.getColumnIndex('id')),
        ruleId: rs.getString(rs.getColumnIndex('ruleId')),
        ruleName: rs.getString(rs.getColumnIndex('ruleName')),
        triggeredAt: rs.getLong(rs.getColumnIndex('triggeredAt')),
        detail: rs.getString(rs.getColumnIndex('detail')),
        costMs: rs.getLong(rs.getColumnIndex('costMs'))
      });
    }
    rs.close();
    return list;
  }
}
