// entry/src/main/ets/db/AppDatabase.ets
import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const CONFIG: relationalStore.StoreConfig = {
  name: 'smartdorm.db',
  securityLevel: relationalStore.SecurityLevel.S1
};

const SQL_DEVICE: string = 'CREATE TABLE IF NOT EXISTS device (' +
  'id TEXT PRIMARY KEY, roomId TEXT NOT NULL, name TEXT NOT NULL, type TEXT NOT NULL, ' +
  'power INTEGER NOT NULL DEFAULT 0, value REAL NOT NULL DEFAULT 0, powerW REAL NOT NULL DEFAULT 0)';

const SQL_RULE: string = 'CREATE TABLE IF NOT EXISTS rule (' +
  'id TEXT PRIMARY KEY, name TEXT NOT NULL, enabled INTEGER NOT NULL DEFAULT 1, ' +
  'priority INTEGER NOT NULL DEFAULT 0, logic TEXT NOT NULL, ' +
  'conditions TEXT NOT NULL, actions TEXT NOT NULL)';

const SQL_LOG: string = 'CREATE TABLE IF NOT EXISTS rule_log (' +
  'id TEXT PRIMARY KEY, ruleId TEXT NOT NULL, ruleName TEXT NOT NULL, ' +
  'triggeredAt INTEGER NOT NULL, detail TEXT NOT NULL, costMs INTEGER NOT NULL DEFAULT 0)';

export class AppDatabase {
  private static store: relationalStore.RdbStore | null = null;

  static async init(ctx: common.UIAbilityContext): Promise<void> {
    if (AppDatabase.store !== null) {
      return;
    }
    const s: relationalStore.RdbStore = await relationalStore.getRdbStore(ctx, CONFIG);
    await s.executeSql(SQL_DEVICE);
    await s.executeSql(SQL_RULE);
    await s.executeSql(SQL_LOG);
    AppDatabase.store = s;
  }

  static isReady(): boolean {
    return AppDatabase.store !== null;
  }

  static get(): relationalStore.RdbStore {
    if (AppDatabase.store === null) {
      throw new Error('DB_NOT_READY');
    }
    return AppDatabase.store;
  }

  static async insert(table: string, bucket: relationalStore.ValuesBucket): Promise<number> {
    return await AppDatabase.get().insert(table, bucket);
  }

  static async updateRow(table: string, bucket: relationalStore.ValuesBucket,
    key: string, val: string): Promise<number> {
    const p: relationalStore.RdbPredicates = new relationalStore.RdbPredicates(table);
    p.equalTo(key, val);
    return await AppDatabase.get().update(bucket, p);
  }

  static async deleteRow(table: string, key: string, val: string): Promise<number> {
    const p: relationalStore.RdbPredicates = new relationalStore.RdbPredicates(table);
    p.equalTo(key, val);
    return await AppDatabase.get().delete(p);
  }

  static async query(sql: string): Promise<relationalStore.ResultSet> {
    return await AppDatabase.get().querySql(sql);
  }
}
