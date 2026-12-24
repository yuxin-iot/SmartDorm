// entry/src/main/ets/viewmodel/LogViewModel.ets
import { RuleLog } from '../model/Rule';
import { RuleStore } from '../db/RuleStore';

@Observed
export class LogViewModel {
  logs: RuleLog[] = [];

  async load(): Promise<void> {
    this.logs = await RuleStore.queryLogs(20);
  }

  push(items: RuleLog[]): void {
    if (items.length === 0) {
      return;
    }
    this.logs = items.slice().reverse().concat(this.logs).slice(0, 20);
  }
}
