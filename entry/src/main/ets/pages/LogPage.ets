// entry/src/main/ets/pages/LogPage.ets
import { router } from '@kit.ArkUI';
import { RuleLog } from '../model/Rule';
import { LogViewModel } from '../viewmodel/LogViewModel';
import { RuleStore } from '../db/RuleStore';

/**
 * 触发日志页：只读展示最近 20 条规则触发记录，支持刷新与清空。
 * 数据来自 rule_log 表（RuleStore.queryLogs），不在这里做业务判断。
 */
@Entry
@Component
struct LogPage {
  @State logs: RuleLog[] = [];
  @State loading: boolean = true;
  @State errMsg: string = '';
  private vm: LogViewModel = new LogViewModel();

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    this.loading = true;
    this.errMsg = '';
    this.vm.load().then(() => {
      this.logs = this.vm.logs.slice();
      this.loading = false;
    }).catch((e: Error) => {
      this.loading = false;
      this.errMsg = '日志读取失败：' + e.message;
    });
  }

  clearAll(): void {
    RuleStore.clearLogs().then(() => {
      this.logs = [];
      this.vm.logs = [];
      this.errMsg = '';
    }).catch((e: Error) => {
      this.errMsg = '清空失败：' + e.message;
    });
  }

  /** 时间戳 → "12-24 16:22:05" */
  fmtTime(t: number): string {
    const d: Date = new Date(t);
    const p2 = (n: number): string => n < 10 ? '0' + n : '' + n;
    return `${p2(d.getMonth() + 1)}-${p2(d.getDate())} ` +
      `${p2(d.getHours())}:${p2(d.getMinutes())}:${p2(d.getSeconds())}`;
  }

  @Builder
  emptyView() {
    Column({ space: 8 }) {
      Text('暂无触发记录')
        .fontSize(15)
        .fontColor('#8A97A6')
      Text('规则命中后会自动写入这里')
        .fontSize(12)
        .fontColor('#A9B4C0')
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Button('返回')
          .fontSize(13)
          .height(34)
          .backgroundColor('#EDF2F8')
          .fontColor('#2B3A4A')
          .onClick(() => {
            router.back();
          })
        Text('触发日志')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
        Button('刷新')
          .fontSize(13)
          .height(34)
          .backgroundColor('#EDF2F8')
          .fontColor('#2B3A4A')
          .onClick(() => {
            this.reload();
          })
        Button('清空')
          .fontSize(13)
          .height(34)
          .backgroundColor('#FDECEA')
          .fontColor('#C0392B')
          .onClick(() => {
            this.clearAll();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      Text(this.logs.length === 0 ? '共 0 条' : `最近 ${this.logs.length} 条（最多保留 20 条）`)
        .fontSize(12)
        .fontColor('#8A97A6')
        .width('100%')
        .padding({ left: 16, bottom: 6 })

      if (this.errMsg !== '') {
        Text(this.errMsg)
          .fontSize(12)
          .fontColor('#C0392B')
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 6 })
      }

      if (this.loading) {
        Column() {
          LoadingProgress().width(40).height(40)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.logs.length === 0) {
        this.emptyView()
      } else {
        List({ space: 10 }) {
          ForEach(this.logs, (item: RuleLog) => {
            ListItem() {
              Column({ space: 6 }) {
                Row() {
                  Text(item.ruleName)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .layoutWeight(1)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(`${item.costMs} ms`)
                    .fontSize(11)
                    .fontColor('#3F7D58')
                }
                .width('100%')

                Text(this.fmtTime(item.triggeredAt))
                  .fontSize(12)
                  .fontColor('#5A6976')

                Text(item.detail)
                  .fontSize(12)
                  .fontColor('#8A97A6')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
              .padding(12)
              .backgroundColor('#F7FAFF')
              .borderRadius(10)
            }
          }, (item: RuleLog) => item.id)
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 12 })
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }
}