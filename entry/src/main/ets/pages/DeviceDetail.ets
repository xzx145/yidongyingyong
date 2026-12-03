/**
 * 智寓 —— 设备详情页
 * 支持开关、数值滑杆调节，并把改动写回数据库
 * 作者：徐梓旋 20240313145
 */
import { router, promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { Db } from '../service/Db';
import { Device, DeviceKind, kindIcon, kindName, valueUnit } from '../model/Models';

@Entry
@Component
struct DeviceDetail {
  @StorageLink('deviceId') deviceId: number = 0;
  @State device: Device | null = null;
  @State sliderValue: number = 0;
  @State ready: boolean = false;

  async aboutToAppear(): Promise<void> {
    const ctx: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
    await Db.init(ctx);
    const list: Device[] = await Db.loadDevices();
    const d: Device | undefined = list.find((x: Device) => x.id === this.deviceId);
    if (d !== undefined) {
      this.device = d;
      this.sliderValue = d.value;
      this.ready = true;
    }
  }

  minValue(): number {
    if (this.device === null) {
      return 0;
    }
    return this.device.kind === DeviceKind.AC ? 16 : (this.device.kind === DeviceKind.FAN ? 1 : 0);
  }

  maxValue(): number {
    if (this.device === null) {
      return 100;
    }
    return this.device.kind === DeviceKind.AC ? 30 : (this.device.kind === DeviceKind.FAN ? 3 : 100);
  }

  async persist(): Promise<void> {
    if (this.device === null) {
      return;
    }
    this.device.value = this.sliderValue;
    if (this.sliderValue > 0) {
      this.device.on = true;
    }
    await Db.saveDevice(this.device);
    await Db.addLog('manual', '设置 ' + this.device.name + ' 为 ' + this.sliderValue +
      valueUnit(this.device.kind));
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Button('‹ 返回').fontSize(14).height(34).backgroundColor(Color.Transparent)
          .fontColor('#1F2937')
          .onClick(() => { router.back(); })
        Blank()
        Text('设备详情').fontSize(17).fontWeight(FontWeight.Bold).fontColor('#1F2937')
        Blank()
        Text('    ').fontSize(14)
      }
      .padding({ left: 10, right: 14, top: 12, bottom: 12 })
      .width('100%')

      if (this.device === null) {
        Column() {
          Text('未找到该设备').fontSize(14).fontColor('#6B7280')
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Column({ space: 16 }) {
          Column({ space: 8 }) {
            Text(kindIcon(this.device.kind)).fontSize(44)
            Text(this.device.name).fontSize(21).fontWeight(FontWeight.Bold).fontColor('#1F2937')
            Text(kindName(this.device.kind) + ' · ' + this.device.room).fontSize(12).fontColor('#6B7280')
          }
          .width('100%')
          .padding({ top: 20, bottom: 20 })
          .borderRadius(16)
          .backgroundColor('#FFFFFF')

          Column({ space: 10 }) {
            Row() {
              Text('开关').fontSize(14).fontColor('#374151')
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.device.on })
                .selectedColor('#3B82F6')
                .onChange(async (isOn: boolean) => {
                  if (this.device !== null) {
                    this.device.on = isOn;
                    await Db.saveDevice(this.device);
                    await Db.addLog('manual', (isOn ? '手动开启 ' : '手动关闭 ') + this.device.name);
                  }
                })
            }
            .width('100%')

            Row() {
              Text('数值（' + valueUnit(this.device.kind) + '）').fontSize(14).fontColor('#374151')
              Blank()
              Text('' + this.sliderValue).fontSize(16).fontWeight(FontWeight.Bold).fontColor('#3B82F6')
            }
            .width('100%')

            Slider({
              value: this.sliderValue,
              min: this.minValue(),
              max: this.maxValue(),
              step: 1,
              style: SliderStyle.OutSet
            })
              .selectedColor('#3B82F6')
              .blockColor('#FFFFFF')
              .onChange((value: number) => { this.sliderValue = value; })

            Button('保存设置')
              .width('100%').height(42).margin({ top: 6 })
              .backgroundColor('#3B82F6')
              .onClick(async () => {
                await this.persist();
                promptAction.showToast({ message: '已保存', duration: 1200 });
              })
          }
          .padding(16)
          .width('100%')
          .borderRadius(16)
          .backgroundColor('#FFFFFF')
        }
        .layoutWeight(1)
        .padding(14)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F2F4F7')
  }
}
