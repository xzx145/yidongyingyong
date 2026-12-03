/**
 * 智寓 SmartDorm —— 首页
 * 四个页签：总览 / 场景 / 规则 / 日志
 * 作者：徐梓旋 20240313145
 */
import { router, promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { Store } from '../service/Store';
import { EnvSimulator } from '../service/EnvSimulator';
import { Device, Scene, Rule, LogItem, Env, kindIcon } from '../model/Models';

@Entry
@Component
struct Index {
  private store: Store = new Store();
  private timerId: number = -1;

  @State devices: Device[] = [];
  @State scenes: Scene[] = [];
  @State rules: Rule[] = [];
  @State logs: LogItem[] = [];
  @State env: Env = EnvSimulator.initial();
  @State autoRun: boolean = true;
  @State curTab: number = 0;

  async aboutToAppear(): Promise<void> {
    const ctx: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
    await this.store.load(ctx);
    this.sync();
    this.startTimer();
  }

  aboutToDisappear(): void {
    this.stopTimer();
  }

  /** 把 service 层数据同步到 @State，触发界面刷新 */
  sync(): void {
    this.devices = this.store.devices.slice();
    this.scenes = this.store.scenes.slice();
    this.rules = this.store.rules.slice();
    this.logs = this.store.logs.slice();
    this.env = new Env(this.store.env.temperature, this.store.env.humidity,
      this.store.env.co2, this.store.env.hour);
  }

  startTimer(): void {
    if (this.timerId !== -1) {
      return;
    }
    this.timerId = setInterval(() => {
      if (this.autoRun) {
        this.doTick();
      }
    }, 6000);
  }

  stopTimer(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  async doTick(): Promise<void> {
    const hitCount: number = await this.store.tick();
    await this.store.reload();
    this.sync();
    if (hitCount > 0) {
      promptAction.showToast({ message: '触发 ' + hitCount + ' 条规则', duration: 1500 });
    }
  }

  deviceName(id: number): string {
    const d: Device | undefined = this.devices.find((x: Device) => x.id === id);
    return d === undefined ? '未知设备' : d.name;
  }

  @Builder
  deviceCard(d: Device) {
    Column({ space: 6 }) {
      Row() {
        Text(kindIcon(d.kind)).fontSize(22)
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: d.on })
          .selectedColor('#3B82F6')
          .onChange(async (isOn: boolean) => {
            await this.store.toggleDevice(d.id);
            await this.store.reload();
            this.sync();
          })
      }
      .width('100%')

      Text(d.name).fontSize(15).fontWeight(FontWeight.Medium).fontColor('#1F2937')
        .width('100%').textAlign(TextAlign.Start)
      Text(d.summary()).fontSize(11).fontColor('#6B7280')
        .width('100%').textAlign(TextAlign.Start)
    }
    .padding(12)
    .width('100%')
    .borderRadius(14)
    .backgroundColor(d.on ? '#EFF6FF' : '#F7F8FA')
    .border({ width: 1, color: d.on ? '#BFDBFE' : '#E5E7EB' })
    .onClick(() => {
      AppStorage.setOrCreate<number>('deviceId', d.id);
      router.pushUrl({ url: 'pages/DeviceDetail' });
    })
  }

  @Builder
  sceneCard(s: Scene) {
    Row({ space: 12 }) {
      Text(s.icon).fontSize(26)
      Column({ space: 3 }) {
        Text(s.name).fontSize(15).fontWeight(FontWeight.Medium).fontColor('#1F2937')
        Text(s.actions.length + ' 个设备动作').fontSize(11).fontColor('#6B7280')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Button('执行')
        .fontSize(13).height(32).padding({ left: 16, right: 16 })
        .backgroundColor('#3B82F6')
        .onClick(async () => {
          await this.store.applyScene(s.id);
          await this.store.reload();
          this.sync();
          promptAction.showToast({ message: '已执行：' + s.name, duration: 1500 });
        })
    }
    .padding(14)
    .margin({ bottom: 10 })
    .width('100%')
    .borderRadius(14)
    .backgroundColor('#FFFFFF')
  }

  @Builder
  ruleCard(r: Rule) {
    Column({ space: 6 }) {
      Row() {
        Column({ space: 3 }) {
          Text(r.name).fontSize(14.5).fontWeight(FontWeight.Medium).fontColor('#1F2937')
          Text(r.describe() + ' → ' + (r.targetOn ? '开启 ' : '关闭 ') + this.deviceName(r.deviceId))
            .fontSize(11).fontColor('#6B7280')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: r.enabled })
          .selectedColor('#10B981')
          .onChange(async (isOn: boolean) => {
            r.enabled = isOn;
            await this.store.saveRule(r);
            await this.store.reload();
            this.sync();
          })
      }
      .width('100%')
    }
    .padding(12)
    .margin({ bottom: 10 })
    .width('100%')
    .borderRadius(14)
    .backgroundColor('#FFFFFF')
    .onClick(() => {
      AppStorage.setOrCreate<number>('ruleId', r.id);
      router.pushUrl({ url: 'pages/RuleEdit' });
    })
  }

  build() {
    Column() {
      Column({ space: 12 }) {
        Row() {
          Column({ space: 2 }) {
            Text('智寓 · 智能宿舍').fontSize(19).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
            Text('规则编排 · 场景联动 · 数据持久化').fontSize(11).fontColor('#DBEAFE')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          Text(EnvSimulator.timeText(this.env.hour)).fontSize(15).fontColor('#FFFFFF')
        }
        .width('100%')

        Row({ space: 8 }) {
          Column({ space: 2 }) {
            Text(this.env.temperature.toFixed(1) + '℃').fontSize(20).fontWeight(FontWeight.Bold)
              .fontColor(this.env.temperature > 28 ? '#EF4444' : '#2563EB')
            Text('温度').fontSize(11).fontColor('#8A94A6')
          }.layoutWeight(1).padding({ top: 10, bottom: 10 }).borderRadius(12)
          .backgroundColor('#FFFFFF').alignItems(HorizontalAlign.Center)

          Column({ space: 2 }) {
            Text(this.env.humidity.toFixed(0) + '%').fontSize(20).fontWeight(FontWeight.Bold).fontColor('#0EA5E9')
            Text('湿度').fontSize(11).fontColor('#8A94A6')
          }.layoutWeight(1).padding({ top: 10, bottom: 10 }).borderRadius(12)
          .backgroundColor('#FFFFFF').alignItems(HorizontalAlign.Center)

          Column({ space: 2 }) {
            Text(this.env.co2.toFixed(0)).fontSize(20).fontWeight(FontWeight.Bold)
              .fontColor(this.env.co2 > 1200 ? '#F59E0B' : '#10B981')
            Text('CO₂').fontSize(11).fontColor('#8A94A6')
          }.layoutWeight(1).padding({ top: 10, bottom: 10 }).borderRadius(12)
          .backgroundColor('#FFFFFF').alignItems(HorizontalAlign.Center)
        }
        .width('100%')
      }
      .padding(16)
      .width('100%')
      .linearGradient({ angle: 135, colors: [['#1D4ED8', 0], ['#3B82F6', 1]] })

      Tabs({ barPosition: BarPosition.Start, index: this.curTab }) {
        TabContent() { this.overviewTab() }.tabBar('总览')
        TabContent() { this.sceneTab() }.tabBar('场景')
        TabContent() { this.ruleTab() }.tabBar('规则')
        TabContent() { this.logTab() }.tabBar('日志')
      }
      .barMode(BarMode.Fixed)
      .barHeight(46)
      .layoutWeight(1)
      .onChange((index: number) => { this.curTab = index; })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F2F4F7')
  }

  @Builder
  overviewTab() {
    Scroll() {
      Column({ space: 12 }) {
        Row({ space: 10 }) {
          Button('推进 10 分钟')
            .layoutWeight(1).height(40).fontSize(13)
            .backgroundColor('#3B82F6')
            .onClick(async () => { await this.doTick(); })
          Row({ space: 6 }) {
            Text('自动').fontSize(12).fontColor('#374151')
            Toggle({ type: ToggleType.Switch, isOn: this.autoRun })
              .selectedColor('#3B82F6')
              .onChange((isOn: boolean) => { this.autoRun = isOn; })
          }
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(10)
          .backgroundColor('#FFFFFF')
        }
        .width('100%')

        Grid() {
          ForEach(this.devices, (d: Device) => {
            GridItem() { this.deviceCard(d) }
          }, (d: Device) => d.id + '_' + d.on + '_' + d.value)
        }
        .columnsTemplate('1fr 1fr')
        .columnsGap(10)
        .rowsGap(10)
        .width('100%')
      }
      .padding(14)
      .width('100%')
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }

  @Builder
  sceneTab() {
    Scroll() {
      Column({ space: 4 }) {
        Text('一键切换宿舍状态').fontSize(12).fontColor('#6B7280').margin({ bottom: 8 })
        ForEach(this.scenes, (s: Scene) => {
          this.sceneCard(s)
        }, (s: Scene) => s.id + '_' + s.name)
      }
      .padding(14)
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  ruleTab() {
    Column() {
      Scroll() {
        Column({ space: 4 }) {
          Text('条件满足时自动执行设备动作').fontSize(12).fontColor('#6B7280').margin({ bottom: 8 })
          ForEach(this.rules, (r: Rule) => {
            this.ruleCard(r)
          }, (r: Rule) => r.id + '_' + r.enabled)
        }
        .padding(14)
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .width('100%')

      Button('+ 新建规则')
        .width('90%').height(42).margin({ top: 6, bottom: 14 })
        .backgroundColor('#10B981')
        .onClick(() => {
          AppStorage.setOrCreate<number>('ruleId', 0);
          router.pushUrl({ url: 'pages/RuleEdit' });
        })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  logTab() {
    Column() {
      Row() {
        Text('最近 ' + this.logs.length + ' 条操作记录').fontSize(12).fontColor('#6B7280')
        Blank()
        Button('清空')
          .fontSize(12).height(30).backgroundColor('#EF4444')
          .onClick(async () => {
            await this.store.clearLogs();
            this.sync();
          })
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 10, bottom: 6 })

      List({ space: 8 }) {
        ForEach(this.logs, (l: LogItem) => {
          ListItem() {
            Row({ space: 10 }) {
              Text(l.time).fontSize(11).fontColor('#9CA3AF').width(58)
              Text(l.text).fontSize(12.5).fontColor('#1F2937').layoutWeight(1)
            }
            .padding(10)
            .width('100%')
            .borderRadius(10)
            .backgroundColor('#FFFFFF')
          }
        }, (l: LogItem) => l.id + '')
      }
      .padding({ left: 14, right: 14 })
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }
}
