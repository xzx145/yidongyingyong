/**
 * 智寓 —— 规则编辑页
 * 新建 / 编辑 / 删除一条自动化规则
 * 作者：徐梓旋 20240313145
 */
import { router, promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { Db } from '../service/Db';
import {
  Device, Rule, Metric, CompareOp, metricName, metricUnit, opName
} from '../model/Models';

@Entry
@Component
struct RuleEdit {
  @StorageLink('ruleId') ruleId: number = 0;

  @State name: string = '';
  @State metricIndex: number = 0;
  @State opIndex: number = 0;
  @State threshold: number = 28;
  @State deviceIndex: number = 0;
  @State targetOn: boolean = true;
  @State targetValue: number = 24;
  @State ruleEnabled: boolean = true;

  @State devices: Device[] = [];
  @State ready: boolean = false;

  private metrics: Metric[] = [Metric.TEMP, Metric.HUMI, Metric.CO2];
  private metricLabels: string[] = ['温度', '湿度', 'CO₂'];
  private opLabels: string[] = ['高于', '低于'];

  async aboutToAppear(): Promise<void> {
    const ctx: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
    await Db.init(ctx);
    this.devices = await Db.loadDevices();
    if (this.ruleId > 0) {
      const rules: Rule[] = await Db.loadRules();
      const r: Rule | undefined = rules.find((x: Rule) => x.id === this.ruleId);
      if (r !== undefined) {
        this.name = r.name;
        this.metricIndex = this.metrics.indexOf(r.metric);
        this.metricIndex = this.metricIndex < 0 ? 0 : this.metricIndex;
        this.opIndex = r.op === CompareOp.GT ? 0 : 1;
        this.threshold = r.threshold;
        this.deviceIndex = Math.max(0, this.devices.findIndex((d: Device) => d.id === r.deviceId));
        this.targetOn = r.targetOn;
        this.targetValue = r.targetValue === 0 ? 24 : r.targetValue;
        this.ruleEnabled = r.enabled;
      }
    }
    if (this.name === '') {
      this.name = '新规则';
    }
    this.ready = true;
  }

  buildCurrent(): Rule {
    const metric: Metric = this.metrics[this.metricIndex];
    const op: CompareOp = this.opIndex === 0 ? CompareOp.GT : CompareOp.LT;
    const dev: Device | undefined = this.devices.length > 0 ? this.devices[this.deviceIndex] : undefined;
    const deviceId: number = dev === undefined ? 1 : dev.id;
    return new Rule(this.ruleId, this.name, this.ruleEnabled, metric, op,
      this.threshold, deviceId, this.targetOn, this.targetValue);
  }

  async save(): Promise<void> {
    const r: Rule = this.buildCurrent();
    const id: number = await Db.saveRule(r);
    r.id = id;
    await Db.addLog('rule', '保存规则「' + r.name + '」：' + r.describe() +
      (r.enabled ? '（已启用）' : '（已停用）'));
    promptAction.showToast({ message: '规则已保存', duration: 1200 });
    router.back();
  }

  async remove(): Promise<void> {
    if (this.ruleId > 0) {
      await Db.deleteRule(this.ruleId);
      await Db.addLog('rule', '删除规则「' + this.name + '」');
    }
    router.back();
  }

  @Builder
  fieldRow(label: string, value: string) {
    Row() {
      Text(label).fontSize(13.5).fontColor('#374151').width(88)
      Text(value).fontSize(13.5).fontColor('#1F2937')
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Button('‹ 返回').fontSize(14).height(34).backgroundColor(Color.Transparent)
          .fontColor('#1F2937')
          .onClick(() => { router.back(); })
        Blank()
        Text(this.ruleId > 0 ? '编辑规则' : '新建规则')
          .fontSize(17).fontWeight(FontWeight.Bold).fontColor('#1F2937')
        Blank()
        Text('    ').fontSize(14)
      }
      .padding({ left: 10, right: 14, top: 12, bottom: 12 })
      .width('100%')

      Scroll() {
        Column({ space: 14 }) {
          // 名称
          Column({ space: 6 }) {
            Text('规则名称').fontSize(12).fontColor('#6B7280').width('100%')
            TextInput({ text: this.name, placeholder: '例如：高温自动制冷' })
              .height(40)
              .onChange((v: string) => { this.name = v; })
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          // 条件
          Column({ space: 10 }) {
            Text('触发条件').fontSize(12).fontColor('#6B7280').width('100%')
            Row({ space: 10 }) {
              Select(this.metricLabels.map((s: string) => {
                const opt: SelectOption = { value: s };
                return opt;
              }))
                .selected(this.metricIndex)
                .value(this.metricLabels[this.metricIndex])
                .layoutWeight(1)
                .onSelect((index: number) => { this.metricIndex = index; })

              Select(this.opLabels.map((s: string) => {
                const opt: SelectOption = { value: s };
                return opt;
              }))
                .selected(this.opIndex)
                .value(this.opLabels[this.opIndex])
                .layoutWeight(1)
                .onSelect((index: number) => { this.opIndex = index; })
            }
            .width('100%')

            Row() {
              Text('阈值').fontSize(13).fontColor('#374151')
              Blank()
              Text(this.threshold.toFixed(0) + metricUnit(this.metrics[this.metricIndex]))
                .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#3B82F6')
            }
            .width('100%')

            Slider({
              value: this.threshold,
              min: this.metrics[this.metricIndex] === Metric.TEMP ? 10 : 0,
              max: this.metrics[this.metricIndex] === Metric.TEMP ? 40
                : (this.metrics[this.metricIndex] === Metric.HUMI ? 100 : 3000),
              step: 1,
              style: SliderStyle.OutSet
            })
              .selectedColor('#3B82F6')
              .onChange((v: number) => { this.threshold = v; })
          }
          .alignItems(HorizontalAlign.Start)
          .padding(14)
          .width('100%')
          .borderRadius(14)
          .backgroundColor('#FFFFFF')

          // 动作
          Column({ space: 10 }) {
            Text('执行动作').fontSize(12).fontColor('#6B7280').width('100%')
            Row() {
              Text('目标设备').fontSize(13).fontColor('#374151').width(88)
              Select(this.devices.map((d: Device) => {
                const opt: SelectOption = { value: d.name };
                return opt;
              }))
                .selected(this.deviceIndex)
                .value(this.devices.length > 0 ? this.devices[this.deviceIndex].name : '无')
                .layoutWeight(1)
                .onSelect((index: number) => { this.deviceIndex = index; })
            }
            .width('100%')

            Row() {
              Text('执行').fontSize(13).fontColor('#374151').width(88)
              Text(this.targetOn ? '开启设备' : '关闭设备').fontSize(13).fontColor('#1F2937')
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.targetOn })
                .selectedColor('#10B981')
                .onChange((isOn: boolean) => { this.targetOn = isOn; })
            }
            .width('100%')

            if (this.targetOn) {
              Row() {
                Text('设定值').fontSize(13).fontColor('#374151').width(88)
                Text('' + this.targetValue).fontSize(14).fontColor('#3B82F6')
              }
              .width('100%')
              Slider({ value: this.targetValue, min: 16, max: 30, step: 1, style: SliderStyle.OutSet })
                .selectedColor('#10B981')
                .onChange((v: number) => { this.targetValue = v; })
            }

            Row() {
              Text('启用规则').fontSize(13).fontColor('#374151').width(88)
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.ruleEnabled })
                .selectedColor('#3B82F6')
                .onChange((isOn: boolean) => { this.ruleEnabled = isOn; })
            }
            .width('100%')
          }
          .alignItems(HorizontalAlign.Start)
          .padding(14)
          .width('100%')
          .borderRadius(14)
          .backgroundColor('#FFFFFF')

          // 预览
          Column({ space: 4 }) {
            Text('规则预览').fontSize(12).fontColor('#6B7280').width('100%')
            Text(this.name + '：当' + metricName(this.metrics[this.metricIndex]) +
              opName(this.opIndex === 0 ? CompareOp.GT : CompareOp.LT) + ' ' +
              this.threshold.toFixed(0) + metricUnit(this.metrics[this.metricIndex]) + ' 时，' +
              (this.targetOn ? '开启' : '关闭') + '「' +
              (this.devices.length > 0 ? this.devices[this.deviceIndex].name : '无') + '」')
              .fontSize(12.5).fontColor('#374151')
              .width('100%')
          }
          .padding(14)
          .width('100%')
          .borderRadius(14)
          .backgroundColor('#EFF6FF')

          Row({ space: 10 }) {
            Button('保存')
              .layoutWeight(1).height(44)
              .backgroundColor('#3B82F6')
              .onClick(async () => { await this.save(); })
            if (this.ruleId > 0) {
              Button('删除')
                .layoutWeight(1).height(44)
                .backgroundColor('#EF4444')
                .onClick(async () => { await this.remove(); })
            }
          }
          .width('100%')
          .margin({ bottom: 20 })
        }
        .padding(14)
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F2F4F7')
  }
}
