// 贴进上面搜到的那个文件的完整内容（文件名保持你项目里的原名）
import { router, promptAction } from '@kit.ArkUI';
import { CondField, CondOp, RuleLogic, ActionOp, Condition, Action, Rule } from '../model/Rule';
import { RuleViewModel } from '../viewmodel/RuleViewModel';

const FIELD_VALUES: CondField[] = [CondField.TEMP, CondField.HUMI, CondField.LUX, CondField.PRESENCE];
const FIELD_NAMES: string[] = ['温度', '湿度', '光照', '有没有人'];
const FIELD_UNITS: string[] = ['℃', '%', 'lux', ''];
const OP_VALUES: CondOp[] = [CondOp.GT, CondOp.GE, CondOp.LT, CondOp.LE, CondOp.EQ];
const OP_NAMES: string[] = ['高于', '不低于', '低于', '不高于', '等于'];
const OP_MARKS: string[] = ['>', '≥', '<', '≤', '='];
const DEV_IDS: string[] = ['D-01', 'D-02', 'D-03', 'D-04'];
const DEV_NAMES: string[] = ['吸顶灯', '空调', '窗帘', '加湿器'];
const DEV_TIPS: string[] = ['亮度', '设定温度', '开合度', '档位'];
const DEV_UNITS: string[] = ['%', '℃', '%', '%'];
const DEV_MIN: number[] = [0, 16, 0, 0];
const DEV_MAX: number[] = [100, 30, 100, 100];
const PRI_NAMES: string[] = ['低', '普通', '高'];

class TplItem {
  label: string = '';
  name: string = '';
  field: CondField = CondField.TEMP;
  op: CondOp = CondOp.GT;
  th: number = 28;
  dev: string = 'D-02';
  val: number = 26;

  constructor(label: string, name: string, field: CondField, op: CondOp, th: number, dev: string, val: number) {
    this.label = label;
    this.name = name;
    this.field = field;
    this.op = op;
    this.th = th;
    this.dev = dev;
    this.val = val;
  }
}

@Entry
@Component
struct RuleEditorPage {
  @State ruleName: string = '';
  @State logic: number = 0;
  @State priority: number = 2;
  @State conds: Condition[] = [];
  @State condText: string[] = [];
  @State acts: Action[] = [];
  @State actValue: string[] = [];
  @State error: string = '';

  private fieldOptions: SelectOption[] = [
    { value: '温度' }, { value: '湿度' }, { value: '光照' }, { value: '有没有人' }
  ];
  private opOptions: SelectOption[] = [
    { value: '高于' }, { value: '不低于' }, { value: '低于' }, { value: '不高于' }, { value: '等于' }
  ];
  private presenceOptions: SelectOption[] = [{ value: '有人' }, { value: '无人' }];
  private devOptions: SelectOption[] = [
    { value: '吸顶灯' }, { value: '空调' }, { value: '窗帘' }, { value: '加湿器' }
  ];
  private actOptions: SelectOption[] = [{ value: '设为' }, { value: '开关反转' }];
  private tpls: TplItem[] = [
    new TplItem('太热开空调', '太热自动开空调', CondField.TEMP, CondOp.GT, 28, 'D-02', 26),
    new TplItem('太干开加湿', '空气太干开加湿器', CondField.HUMI, CondOp.LT, 40, 'D-04', 70),
    new TplItem('天黑开灯', '光线太暗自动开灯', CondField.LUX, CondOp.LT, 100, 'D-01', 80),
    new TplItem('有人开灯', '有人进门自动开灯', CondField.PRESENCE, CondOp.EQ, 1, 'D-01', 60)
  ];
  private vm: RuleViewModel = new RuleViewModel();

  aboutToAppear(): void {
    this.addCond();
    this.addAct();
  }

  private fIdx(f: CondField): number {
    if (f === CondField.HUMI) { return 1; }
    if (f === CondField.LUX) { return 2; }
    if (f === CondField.PRESENCE) { return 3; }
    return 0;
  }

  private oIdx(o: CondOp): number {
    if (o === CondOp.GE) { return 1; }
    if (o === CondOp.LT) { return 2; }
    if (o === CondOp.LE) { return 3; }
    if (o === CondOp.EQ) { return 4; }
    return 0;
  }

  private dIdx(id: string): number {
    for (let i = 0; i < DEV_IDS.length; i++) {
      if (DEV_IDS[i] === id) { return i; }
    }
    return 0;
  }

  private addCond(): void {
    if (this.conds.length >= 4) {
      promptAction.showToast({ message: '条件最多 4 个，够用了' });
      return;
    }
    this.conds.push({ deviceId: 'R1', field: CondField.TEMP, op: CondOp.GT, threshold: 28 });
    this.condText.push('28');
    this.conds = this.conds.slice();
    this.condText = this.condText.slice();
  }

  private addAct(): void {
    if (this.acts.length >= 3) {
      promptAction.showToast({ message: '动作最多 3 个' });
      return;
    }
    this.acts.push({ deviceId: 'D-02', op: ActionOp.SET, value: 26, delaySec: 0 });
    this.actValue.push('26');
    this.acts = this.acts.slice();
    this.actValue = this.actValue.slice();
  }

  private useTpl(t: TplItem): void {
    this.ruleName = t.name;
    this.logic = 0;
    this.conds = [{ deviceId: 'R1', field: t.field, op: t.op, threshold: t.th }];
    this.condText = [String(t.th)];
    this.acts = [{ deviceId: t.dev, op: ActionOp.SET, value: t.val, delaySec: 0 }];
    this.actValue = [String(t.val)];
    this.error = '';
    promptAction.showToast({ message: `已套用模板「${t.label}」` });
  }

  private condLine(c: Condition, i: number): string {
    const fi: number = this.fIdx(c.field);
    if (c.field === CondField.PRESENCE) {
      return `房间${Number(this.condText[i]) === 1 ? '有人' : '无人'}`;
    }
    return `${FIELD_NAMES[fi]} ${OP_NAMES[this.oIdx(c.op)]} ${this.condText[i]}${FIELD_UNITS[fi]}`;
  }

  private actLine(a: Action, i: number): string {
    const di: number = this.dIdx(a.deviceId);
    if (a.op === ActionOp.TOGGLE) {
      return `${DEV_NAMES[di]} 开关反转`;
    }
    return `${DEV_NAMES[di]}${DEV_TIPS[di]}调到 ${this.actValue[i]}${DEV_UNITS[di]}`;
  }

  private preview(): string {
    if (this.conds.length === 0 || this.acts.length === 0) {
      return '填好上面三块，这里会自动写出这条规则在干什么';
    }
    const cs: string[] = [];
    for (let i = 0; i < this.conds.length; i++) {
      cs.push(this.condLine(this.conds[i], i));
    }
    const as: string[] = [];
    for (let i = 0; i < this.acts.length; i++) {
      as.push(this.actLine(this.acts[i], i));
    }
    const join: string = this.logic === 0 ? ' 且 ' : ' 或 ';
    return `当 ${cs.join(join)} 时，${as.join('，')}`;
  }

  private async save(): Promise<void> {
    if (this.ruleName.trim() === '') {
      this.error = '先给规则起个名字吧，比如「太热自动开空调」';
      return;
    }
    if (this.ruleName.trim().length > 20) {
      this.error = '名字太长啦，20 个字以内';
      return;
    }
    if (this.conds.length === 0) {
      this.error = '至少要有 1 个触发条件';
      return;
    }
    if (this.acts.length === 0) {
      this.error = '至少要有 1 个要执行的动作';
      return;
    }
    const cs: Condition[] = [];
    for (let i = 0; i < this.conds.length; i++) {
      const t: number = Number(this.condText[i]);
      if (isNaN(t) || t < 0 || t > 100) {
        this.error = `第 ${i + 1} 个条件的数值要在 0～100 之间`;
        return;
      }
      cs.push({ deviceId: 'R1', field: this.conds[i].field, op: this.conds[i].op, threshold: t });
    }
    const actsNew: Action[] = [];
    for (let i = 0; i < this.acts.length; i++) {
      const a0: Action = this.acts[i];
      const d: number = this.dIdx(a0.deviceId);
      const v: number = Number(this.actValue[i]);
      if (a0.op === ActionOp.SET && (isNaN(v) || v < DEV_MIN[d] || v > DEV_MAX[d])) {
        this.error = `${DEV_NAMES[d]}的取值只能在 ${DEV_MIN[d]}～${DEV_MAX[d]}${DEV_UNITS[d]}`;
        return;
      }
      actsNew.push({ deviceId: a0.deviceId, op: a0.op, value: isNaN(v) ? 0 : v, delaySec: 0 });
    }
    this.error = '';
    const rule: Rule = {
      id: 'R-' + Date.now(),
      name: this.ruleName.trim(),
      enabled: true,
      priority: this.priority,
      logic: this.logic === 0 ? RuleLogic.AND : RuleLogic.OR,
      conditions: cs,
      actions: actsNew
    };
    try {
      await this.vm.add(rule);
      promptAction.showToast({ message: '规则已保存' });
      router.back();
    } catch (e) {
      this.error = '保存失败：' + (e as Error).message;
    }
  }

  @Builder
  sectionTitle(no: string, title: string, tip: string) {
    Row({ space: 6 }) {
      Text(no)
        .fontSize(12)
        .fontColor(Color.White)
        .width(18)
        .height(18)
        .textAlign(TextAlign.Center)
        .borderRadius(9)
        .backgroundColor('#1A73E8')
      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#1F2A37')
      Text(tip)
        .fontSize(12)
        .fontColor('#9AA6B2')
        .layoutWeight(1)
    }
    .width('100%')
    .margin({ top: 8 })
  }

  @Builder
  condCard(c: Condition, i: number) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Select(this.fieldOptions)
          .selected(this.fIdx(c.field))
          .value(this.fieldOptions[this.fIdx(c.field)].value)
          .layoutWeight(5)
          .onSelect((idx: number) => {
            this.conds[i].field = FIELD_VALUES[idx];
            if (FIELD_VALUES[idx] === CondField.PRESENCE && this.condText[i] !== '1') {
              this.condText[i] = '1';
              this.condText = this.condText.slice();
            }
            this.conds = this.conds.slice();
          })
        Select(this.opOptions)
          .selected(this.oIdx(c.op))
          .value(this.opOptions[this.oIdx(c.op)].value)
          .layoutWeight(4)
          .onSelect((idx: number) => {
            this.conds[i].op = OP_VALUES[idx];
            this.conds = this.conds.slice();
          })
        Text('✕')
          .fontSize(15)
          .fontColor('#B0BAC5')
          .width(24)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.conds.splice(i, 1);
            this.condText.splice(i, 1);
            this.conds = this.conds.slice();
            this.condText = this.condText.slice();
          })
      }
      .width('100%')

      if (c.field === CondField.PRESENCE) {
        Row({ space: 8 }) {
          Select(this.presenceOptions)
            .selected(Number(this.condText[i]) === 1 ? 0 : 1)
            .value(Number(this.condText[i]) === 1 ? '有人' : '无人')
            .layoutWeight(1)
            .onSelect((idx: number) => {
              this.condText[i] = idx === 0 ? '1' : '0';
              this.condText = this.condText.slice();
            })
        }
        .width('100%')
      } else {
        Row({ space: 8 }) {
          Text('达到')
            .fontSize(13)
            .fontColor('#8A97A5')
          TextInput({ text: this.condText[i] })
            .type(InputType.Number)
            .height(38)
            .layoutWeight(1)
            .onChange((v: string) => { this.condText[i] = v; })
          Text(FIELD_UNITS[this.fIdx(c.field)])
            .fontSize(13)
            .fontColor('#5A6976')
            .width(32)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(10)
    .backgroundColor('#F7F9FC')
    .borderRadius(10)
  }

  @Builder
  actCard(a: Action, i: number) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Select(this.devOptions)
          .selected(this.dIdx(a.deviceId))
          .value(this.devOptions[this.dIdx(a.deviceId)].value)
          .layoutWeight(5)
          .onSelect((idx: number) => {
            this.acts[i].deviceId = DEV_IDS[idx];
            const v: number = Number(this.actValue[i]);
            if (v < DEV_MIN[idx] || v > DEV_MAX[idx]) {
              this.actValue[i] = String(Math.round((DEV_MIN[idx] + DEV_MAX[idx]) / 2));
              this.actValue = this.actValue.slice();
            }
            this.acts = this.acts.slice();
          })
        Select(this.actOptions)
          .selected(a.op === ActionOp.SET ? 0 : 1)
          .value(a.op === ActionOp.SET ? '设为' : '开关反转')
          .layoutWeight(4)
          .onSelect((idx: number) => {
            this.acts[i].op = idx === 0 ? ActionOp.SET : ActionOp.TOGGLE;
            this.acts = this.acts.slice();
          })
        Text('✕')
          .fontSize(15)
          .fontColor('#B0BAC5')
          .width(24)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.acts.splice(i, 1);
            this.actValue.splice(i, 1);
            this.acts = this.acts.slice();
            this.actValue = this.actValue.slice();
          })
      }
      .width('100%')

      if (a.op === ActionOp.SET) {
        Row({ space: 8 }) {
          Slider({
            value: Number(this.actValue[i]),
            min: DEV_MIN[this.dIdx(a.deviceId)],
            max: DEV_MAX[this.dIdx(a.deviceId)],
            step: 1
          })
            .layoutWeight(1)
            .onChange((v: number) => { this.actValue[i] = v.toFixed(0); })
          Text(`${DEV_TIPS[this.dIdx(a.deviceId)]} ${this.actValue[i]}${DEV_UNITS[this.dIdx(a.deviceId)]}`)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor('#1A73E8')
            .width(90)
            .textAlign(TextAlign.End)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(10)
    .backgroundColor('#F7F9FC')
    .borderRadius(10)
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 10 }) {
          Text('新建规则')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .width('100%')
            .margin({ top: 12 })

          this.sectionTitle('1', '起个名字', '自己看得懂就行')
          TextInput({ text: this.ruleName, placeholder: '例如：太热自动开空调' })
            .height(44)
            .onChange((v: string) => { this.ruleName = v; })

          Text('不会写？点一个模板直接套用')
            .fontSize(12)
            .fontColor('#9AA6B2')
            .width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.tpls, (t: TplItem) => {
              Text(t.label)
                .fontSize(13)
                .fontColor('#1A73E8')
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .backgroundColor('#EEF4FF')
                .borderRadius(14)
                .margin({ right: 8, bottom: 8 })
                .onClick(() => { this.useTpl(t); })
            }, (t: TplItem) => t.label)
          }
          .width('100%')

          this.sectionTitle('2', '什么时候触发', '满足条件才动手')
          Row({ space: 8 }) {
            Button('全部满足')
              .layoutWeight(1)
              .height(34)
              .fontSize(13)
              .backgroundColor(this.logic === 0 ? '#1A73E8' : '#EEF2F7')
              .fontColor(this.logic === 0 ? Color.White : '#5A6976')
              .onClick(() => { this.logic = 0; })
            Button('任意满足')
              .layoutWeight(1)
              .height(34)
              .fontSize(13)
              .backgroundColor(this.logic === 1 ? '#1A73E8' : '#EEF2F7')
              .fontColor(this.logic === 1 ? Color.White : '#5A6976')
              .onClick(() => { this.logic = 1; })
          }
          .width('100%')

          ForEach(this.conds, (c: Condition, i: number) => {
            this.condCard(c, i)
          }, (c: Condition, i: number) => `c-${i}-${c.field}-${c.op}-${this.condText[i]}`)

          Text(`＋ 再加一个条件（${this.conds.length}/4）`)
            .fontSize(13)
            .fontColor('#1A73E8')
            .width('100%')
            .padding({ top: 2, bottom: 2 })
            .onClick(() => { this.addCond(); })

          this.sectionTitle('3', '触发后做什么', '可以同时控制多台设备')
          ForEach(this.acts, (a: Action, i: number) => {
            this.actCard(a, i)
          }, (a: Action, i: number) => `a-${i}-${a.deviceId}-${a.op}`)

          Text(`＋ 再加一个动作（${this.acts.length}/3）`)
            .fontSize(13)
            .fontColor('#1A73E8')
            .width('100%')
            .padding({ top: 2, bottom: 2 })
            .onClick(() => { this.addAct(); })

          this.sectionTitle('4', '优先级', '几条规则同时命中时，高的先执行')
          Row({ space: 8 }) {
            ForEach(PRI_NAMES, (p: string, i: number) => {
              Button(p)
                .layoutWeight(1)
                .height(34)
                .fontSize(13)
                .backgroundColor(this.priority === i + 1 ? '#1A73E8' : '#EEF2F7')
                .fontColor(this.priority === i + 1 ? Color.White : '#5A6976')
                .onClick(() => { this.priority = i + 1; })
            }, (p: string, i: number) => `p-${i}`)
          }
          .width('100%')

          Column({ space: 6 }) {
            Text('这条规则会做什么')
              .fontSize(12)
              .fontColor('#8A97A5')
              .width('100%')
            Text(this.preview())
              .fontSize(13)
              .lineHeight(20)
              .fontColor('#1F2A37')
              .width('100%')
          }
          .width('100%')
          .padding(12)
          .backgroundColor('#EEF4FF')
          .borderRadius(10)
          .margin({ top: 6 })

          if (this.error !== '') {
            Text(this.error)
              .fontSize(12)
              .fontColor('#C0392B')
              .width('100%')
          }

          Blank().height(10)
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 16 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      Button('保存规则')
        .width('100%')
        .height(46)
        .margin({ bottom: 12 })
        .onClick(() => { this.save(); })
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16 })
    .backgroundColor('#FFFFFF')
  }
}
