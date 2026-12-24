// entry/src/main/ets/pages/Index.ets
import { router, promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Device, DeviceType } from '../model/Device';
import { DeviceViewModel } from '../viewmodel/DeviceViewModel';
import { DeviceSimulator } from '../service/DeviceSimulator';
import { AppDatabase } from '../db/AppDatabase';

@Entry
@Component
struct Index {
  @State devices: Device[] = [];
  @State temp: number = 26.4;
  @State humi: number = 58;
  @State dbInfo: string = '存档：读取中…';
  private vm: DeviceViewModel = new DeviceViewModel();
  private sim: DeviceSimulator = new DeviceSimulator();
  private timer: number = -1;

  aboutToAppear(): void {
    this.devices = this.vm.devices.slice();
    this.temp = this.vm.room.temp;
    this.humi = this.vm.room.humi;

    this.restore().catch((e: BusinessError) => {
      this.dbInfo = '存档读取失败：' + e.message;
      promptAction.showToast({ message: this.dbInfo, duration: 5000 });
    });

    this.timer = setInterval(() => {
      this.vm.room = this.sim.tick(this.vm.devices, this.vm.room);
      this.temp = this.vm.room.temp;
      this.humi = this.vm.room.humi;
      this.devices = this.vm.devices.slice();
    }, 5000);
  }

  aboutToDisappear(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
    }
  }

  private async restore(): Promise<void> {
    const ctx: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
    await AppDatabase.init(ctx);
    const store: relationalStore.RdbStore = AppDatabase.get();

    await store.executeSql(
      'CREATE TABLE IF NOT EXISTS device_state (id TEXT PRIMARY KEY, name TEXT, power INTEGER, value REAL)'
    );

    const rs: relationalStore.ResultSet = await store.querySql('SELECT id, power, value FROM device_state');
    let count: number = 0;
    while (rs.goToNextRow()) {
      count++;
      const id: string = rs.getString(rs.getColumnIndex('id'));
      const power: boolean = rs.getLong(rs.getColumnIndex('power')) === 1;
      const value: number = rs.getDouble(rs.getColumnIndex('value'));
      const d: Device | undefined = this.vm.devices.find((x: Device) => x.id === id);
      if (d) {
        d.power = power;
        d.value = value;
      }
    }
    rs.close();

    if (count === 0) {
      for (const d of this.vm.devices) {
        await this.insertOne(d, store);
      }
    }
    const ac: Device | undefined = this.vm.devices.find((x: Device) => x.id === 'D-02');
    const acOn: boolean = ac !== undefined ? ac.power : false;
    this.dbInfo = `存档 ${count} 条，空调=${acOn ? '开' : '关'}`;
    this.devices = this.vm.devices.slice();
  }

  private async insertOne(d: Device, store: relationalStore.RdbStore): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'id': d.id,
      'name': d.name,
      'power': d.power ? 1 : 0,
      'value': d.value
    };
    await store.insert('device_state', bucket);
  }

  private async persist(d: Device): Promise<void> {
    const store: relationalStore.RdbStore = AppDatabase.get();
    const bucket: relationalStore.ValuesBucket = {
      'power': d.power ? 1 : 0,
      'value': d.value
    };
    const pred: relationalStore.RdbPredicates = new relationalStore.RdbPredicates('device_state');
    pred.equalTo('id', d.id);
    const n: number = await store.update(bucket, pred);
    if (n === 0) {
      await this.insertOne(d, store);
    }

    // 写完立刻回读，验证是否真的落库
    const rs: relationalStore.ResultSet =
      await store.querySql('SELECT power FROM device_state WHERE id = ?', [d.id]);
    let back: number = -1;
    if (rs.goToNextRow()) {
      back = rs.getLong(rs.getColumnIndex('power'));
    }
    rs.close();
    this.dbInfo = `写入 ${d.id}=${d.power ? 1 : 0}，回读=${back}`;
  }

  summary(d: Device): string {
    if (!d.power) {
      return '已关闭';
    }
    if (d.type === DeviceType.LIGHT) {
      return `亮度 ${d.value.toFixed(0)}%`;
    }
    if (d.type === DeviceType.AC) {
      return `设定 ${d.value.toFixed(0)}℃`;
    }
    if (d.type === DeviceType.CURTAIN) {
      return `开合 ${d.value.toFixed(0)}%`;
    }
    return `档位 ${d.value.toFixed(0)}%`;
  }

  build() {
    Column({ space: 8 }) {
      Text('栖舍')
        .fontSize(26)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .margin({ top: 12 })

      Text(`温度 ${this.temp.toFixed(1)}℃  湿度 ${this.humi.toFixed(0)}%`)
        .fontSize(13)
        .fontColor('#5A6976')
        .width('100%')


      List({ space: 12 }) {
        ForEach(this.devices, (d: Device) => {
          ListItem() {
            Row() {
              Column({ space: 4 }) {
                Text(d.name)
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                Text(this.summary(d))
                  .fontSize(12)
                  .fontColor('#5A6976')
              }
              .alignItems(HorizontalAlign.Start)

              Blank()

              Toggle({ type: ToggleType.Switch, isOn: d.power })
                .onChange((isOn: boolean) => {
                  const target: Device | undefined = this.vm.devices.find((x: Device) => x.id === d.id);
                  if (target) {
                    target.power = isOn;
                    this.persist(target).catch((e: BusinessError) => {
                      this.dbInfo = '写入失败：' + e.message;
                    });
                  }
                  this.devices = this.vm.devices.slice();
                })
            }
            .width('100%')
            .padding(14)
            .backgroundColor('#F5F7FA')
            .borderRadius(12)
          }
        }, (d: Device) => `${d.id}-${d.power}-${d.value}`)

      }
      .width('100%')
      .height('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      Button('规则与场景')
        .width('100%')
        .height(44)
        .margin({ top: 8, bottom: 12 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/RuleListPage' });
        })
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16 })
    .backgroundColor('#FFFFFF')
  }
}
