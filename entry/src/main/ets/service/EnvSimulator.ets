/**
 * 智寓 —— 环境模拟器（Mock 设备与环境变化）
 * 用简单的物理直觉 + 小幅随机，让温湿度、CO₂ 会随设备动作而变化。
 * 作者：徐梓旋 20240313145
 */
import { Env, Device, DeviceKind } from '../model/Models';

export class EnvSimulator {
  /** 宿舍初始环境 */
  static initial(): Env {
    return new Env(26.0, 52.0, 620, 20);
  }

  /**
   * 推进一步模拟：
   * - 空调开启时向设定温度靠拢
   * - 风扇/开窗（窗帘开启）降低 CO₂，人员活动会让 CO₂ 上升
   * - 时间每 tick 前进 10 分钟，用于夜间判定
   */
  static next(env: Env, devices: Device[]): Env {
    const ac: Device | undefined = devices.find((d: Device) => d.kind === DeviceKind.AC && d.on);
    const fan: Device | undefined = devices.find((d: Device) => d.kind === DeviceKind.FAN && d.on);
    const curtain: Device | undefined = devices.find((d: Device) => d.kind === DeviceKind.CURTAIN);

    const hour: number = (env.hour + 10 / 60) % 24;
    // 夜间自然降温、白天升温；空调把温度拉向设定值
    let target: number = 24 + 4 * Math.sin((hour - 6) / 24 * 2 * Math.PI);
    if (ac !== undefined) {
      target = ac.value;
    }
    let temp: number = env.temperature + (target - env.temperature) * (ac !== undefined ? 0.18 : 0.05);
    temp = temp + (Math.random() - 0.5) * 0.2;

    // 湿度：空调除湿、通风带走水汽
    let humi: number = env.humidity + (Math.random() - 0.5) * 1.2;
    if (ac !== undefined) {
      humi = humi - 0.6;
    }
    if (fan !== undefined) {
      humi = humi - 0.2;
    }

    // CO₂：封闭房间持续上升，通风下降
    let co2: number = env.co2 + 18 + (Math.random() - 0.5) * 10;
    if (fan !== undefined) {
      co2 = co2 - 90;
    }
    if (curtain !== undefined && !curtain.on) {
      // 窗帘打开视为开窗通风
      co2 = co2 - 60;
    }

    return new Env(
      EnvSimulator.clamp(temp, 14, 38),
      EnvSimulator.clamp(humi, 20, 90),
      EnvSimulator.clamp(co2, 380, 3000),
      hour
    );
  }

  static clamp(v: number, lo: number, hi: number): number {
    return v < lo ? lo : (v > hi ? hi : v);
  }

  /** 时间显示 HH:mm */
  static timeText(hour: number): string {
    const h: number = Math.floor(hour) % 24;
    const m: number = Math.floor((hour - Math.floor(hour)) * 60);
    const hh: string = h < 10 ? '0' + h : '' + h;
    const mm: string = m < 10 ? '0' + m : '' + m;
    return hh + ':' + mm;
  }
}
