// entry/src/main/ets/pages/RuleListPage.ets
import { router } from '@kit.ArkUI';
import { Condition, Rule, RuleLogic } from '../model/Rule';
import { RuleViewModel } from '../viewmodel/RuleViewModel';

@Entry
@Component
struct RuleListPage {
  @State rules: Rule[] = [];
  private vm: RuleViewModel = new RuleViewModel();

  onPageShow(): void {
    this.reload();
  }

  reload(): void {
    this.vm.load().then(() => {
      this.rules = this.vm.rules.slice();
    }).catch(() => {
      this.rules = [];
    });
  }

  build() {
    Column() {
      Row() {
        Text('规则').fontSize(24).fontWeight(FontWeight.Bold)
        Blank()
        Button('+')
          .fontSize(20)
          .width(40)
          .height(40)
          .onClick(() => {
            router.pushUrl({ url: 'pages/RuleEditorPage' });
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 10, bottom: 10 })

      List({ space: 10 }) {
        ForEach(this.rules, (item: Rule) => {
          ListItem() {
            Row() {
              Column() {
                Text(item.name).fontSize(16).fontWeight(FontWeight.Medium)
                Text(this.condText(item)).fontSize(12).fontColor('#5A6976').margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Toggle({ type: ToggleType.Switch, isOn: item.enabled })
                .onChange((on: boolean) => {
                  this.vm.setEnabled(item.id, on).then(() => {
                    item.enabled = on;
                    this.rules = this.vm.rules.slice();
                  });
                })
            }
            .padding(14)
            .backgroundColor('#F7FAFF')
            .borderRadius(10)
            .width('100%')
          }
        }, (item: Rule) => item.id)
      }
      .layoutWeight(1)
      .padding({ left: 16, right: 16 })
    }
    .width('100%')
    .height('100%')
  }

  condText(r: Rule): string {
    if (r.conditions.length === 0) {
      return '未设置条件';
    }
    const parts: string[] = r.conditions.map((c: Condition) =>
    `${c.field} ${c.op} ${c.threshold}`);
    return parts.join(r.logic === RuleLogic.AND ? ' 且 ' : ' 或 ');
  }
}
