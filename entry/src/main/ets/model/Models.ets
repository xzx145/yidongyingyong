/**
 * 智寓 SmartDorm —— 数据模型定义
 * 说明：所有业务对象集中在本文件，供 service 层持久化、UI 层渲染使用。
 * 作者：徐梓旋 20240313145
 */

/** 设备类型 */
export enum DeviceKind {
  LIGHT = 'light',
  FAN = 'fan',
  AC = 'ac',
  CURTAIN = 'curtain',
  SOCKET = 'socket',
  LOCK = 'lock'
}

/** 设备类型的中文名 */
export function kindName(kind: DeviceKind): string {
  switch (kind) {
    case DeviceKind.LIGHT: return '灯光';
    case DeviceKind.FAN: return '风扇';
    case DeviceKind.AC: return '空调';
    case DeviceKind.CURTAIN: return '窗帘';
    case DeviceKind.SOCKET: return '插座';
    case DeviceKind.LOCK: return '门锁';
    default: return '设备';
  }
}

/** 设备类型对应的表情图标（不依赖图片资源，方便演示） */
export function kindIcon(kind: DeviceKind): string {
  switch (kind) {
    case DeviceKind.LIGHT: return '💡';
    case DeviceKind.FAN: return '🌀';
    case DeviceKind.AC: return '❄️';
    case DeviceKind.CURTAIN: return '🪟';
    case DeviceKind.SOCKET: return '🔌';
    case DeviceKind.LOCK: return '🔐';
    default: return '📦';
  }
}

/** 设备量纲：value 的含义随类型变化 */
export function valueUnit(kind: DeviceKind): string {
  switch (kind) {
    case DeviceKind.LIGHT: return '%';
    case DeviceKind.FAN: return '档';
    case DeviceKind.AC: return '℃';
    case DeviceKind.CURTAIN: return '%';
    default: return '';
  }
}

/** 设备 */
export class Device {
  id: number;
  name: string;
  kind: DeviceKind;
  room: string;
  on: boolean;
  value: number;

  constructor(id: number, name: string, kind: DeviceKind, room: string, on: boolean, value: number) {
    this.id = id;
    this.name = name;
    this.kind = kind;
    this.room = room;
    this.on = on;
    this.value = value;
  }

  /** 状态摘要，例如 "已开启 · 亮度 60%" */
  summary(): string {
    if (!this.on) {
      return '已关闭';
    }
    const unit: string = valueUnit(this.kind);
    if (unit === '') {
      return '已开启';
    }
    return '已开启 · ' + this.value + unit;
  }
}

/** 场景里的单个设备动作 */
export class SceneAction {
  deviceId: number;
  on: boolean;
  value: number;

  constructor(deviceId: number, on: boolean, value: number) {
    this.deviceId = deviceId;
    this.on = on;
    this.value = value;
  }
}

/** 一键场景 */
export class Scene {
  id: number;
  name: string;
  icon: string;
  actions: SceneAction[];

  constructor(id: number, name: string, icon: string, actions: SceneAction[]) {
    this.id = id;
    this.name = name;
    this.icon = icon;
    this.actions = actions;
  }
}

/** 规则监控的指标 */
export enum Metric {
  TEMP = 'temperature',
  HUMI = 'humidity',
  CO2 = 'co2'
}

export function metricName(m: Metric): string {
  switch (m) {
    case Metric.TEMP: return '温度';
    case Metric.HUMI: return '湿度';
    case Metric.CO2: return 'CO₂';
    default: return m;
  }
}

export function metricUnit(m: Metric): string {
  switch (m) {
    case Metric.TEMP: return '℃';
    case Metric.HUMI: return '%';
    case Metric.CO2: return 'ppm';
    default: return '';
  }
}

/** 比较方式 */
export enum CompareOp {
  GT = 'gt',
  LT = 'lt'
}

export function opName(op: CompareOp): string {
  return op === CompareOp.GT ? '高于' : '低于';
}

/** 自动化规则：条件满足 → 执行设备动作 */
export class Rule {
  id: number;
  name: string;
  enabled: boolean;
  metric: Metric;
  op: CompareOp;
  threshold: number;
  deviceId: number;
  targetOn: boolean;
  targetValue: number;

  constructor(id: number, name: string, enabled: boolean, metric: Metric, op: CompareOp,
              threshold: number, deviceId: number, targetOn: boolean, targetValue: number) {
    this.id = id;
    this.name = name;
    this.enabled = enabled;
    this.metric = metric;
    this.op = op;
    this.threshold = threshold;
    this.deviceId = deviceId;
    this.targetOn = targetOn;
    this.targetValue = targetValue;
  }

  /** 人类可读的条件描述 */
  describe(): string {
    return metricName(this.metric) + opName(this.op) + ' ' + this.threshold + metricUnit(this.metric);
  }
}

/** 操作日志 */
export class LogItem {
  id: number;
  time: string;
  text: string;
  source: string;

  constructor(id: number, time: string, text: string, source: string) {
    this.id = id;
    this.time = time;
    this.text = text;
    this.source = source;
  }
}

/** 环境快照 */
export class Env {
  temperature: number;
  humidity: number;
  co2: number;
  hour: number;

  constructor(temperature: number, humidity: number, co2: number, hour: number) {
    this.temperature = temperature;
    this.humidity = humidity;
    this.co2 = co2;
    this.hour = hour;
  }
}

/** 规则命中结果，交由调用方写库 + 记日志 */
export class RuleHit {
  rule: Rule;
  deviceName: string;
  text: string;

  constructor(rule: Rule, deviceName: string, text: string) {
    this.rule = rule;
    this.deviceName = deviceName;
    this.text = text;
  }
}
