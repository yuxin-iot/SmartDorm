// entry/src/main/ets/viewmodel/RuleViewModel.ets
import { Rule } from '../model/Rule';
import { RuleStore } from '../db/RuleStore';

@Observed
export class RuleViewModel {
  rules: Rule[] = [];

  async load(): Promise<void> {
    this.rules = await RuleStore.queryRules();
  }

  async add(rule: Rule): Promise<boolean> {
    const id: string = await RuleStore.insertRule(rule);
    if (id === '') {
      return false;
    }
    this.rules = this.rules.concat([rule]);
    return true;
  }

  async setEnabled(id: string, enabled: boolean): Promise<void> {
    await RuleStore.setEnabled(id, enabled);
    this.rules = this.rules.map((r: Rule) => {
      if (r.id === id) {
        r.enabled = enabled;
      }
      return r;
    });
  }

  async remove(id: string): Promise<void> {
    await RuleStore.deleteRule(id);
    this.rules = this.rules.filter((r: Rule) => r.id !== id);
  }
}
