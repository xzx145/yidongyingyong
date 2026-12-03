/**
 * 智寓 —— 业务状态与用例层
 * 页面只关心展示，所有读写、规则执行、环境推进都收敛到这里。
 * 作者：徐梓旋 20240313145
 */
import { Db } from './Db';
import { common } from '@kit.AbilityKit';
import { EnvSimulator } from './EnvSimulator';
import { RuleEngine } from './RuleEngine';
import { Device, Scene, Rule, LogItem, Env, RuleHit, SceneAction } from '../model/Models';

export class Store {
  devices: Device[] = [];
  scenes: Scene[] = [];
  rules: Rule[] = [];
  logs: LogItem[] = [];
  env: Env = EnvSimulator.initial();
  autoRun: boolean = true;

  /** 初始化：打开数据库并载入全部数据（应用重启后走同一路径即可恢复） */
  async load(ctx: common.Context): Promise<void> {
    await Db.init(ctx);
    await this.reload();
  }

  async reload(): Promise<void> {
    this.devices = await Db.loadDevices();
    this.scenes = await Db.loadScenes();
    this.rules = await Db.loadRules();
    this.logs = await Db.loadLogs(60);
  }

  findDevice(id: number): Device | undefined {
    return this.devices.find((d: Device) => d.id === id);
  }

  /** 切换设备开关，成功返回新的日志条目 */
  async toggleDevice(id: number): Promise<void> {
    const d: Device | undefined = this.findDevice(id);
    if (d === undefined) {
      return;
    }
    d.on = !d.on;
    await Db.saveDevice(d);
    await Db.addLog('manual', (d.on ? '手动开启 ' : '手动关闭 ') + d.name);
  }

  /** 调整设备数值（亮度/风速/温度/开合度） */
  async setDeviceValue(id: number, value: number): Promise<void> {
    const d: Device | undefined = this.findDevice(id);
    if (d === undefined) {
      return;
    }
    d.value = value;
    if (!d.on && value > 0) {
      d.on = true;
    }
    await Db.saveDevice(d);
  }

  /** 执行一键场景：批量改设备状态并记一条日志 */
  async applyScene(id: number): Promise<void> {
    const s: Scene | undefined = this.scenes.find((x: Scene) => x.id === id);
    if (s === undefined) {
      return;
    }
    for (const a of s.actions) {
      const d: Device | undefined = this.findDevice(a.deviceId);
      if (d === undefined) {
        continue;
      }
      d.on = a.on;
      if (a.value > 0 || a.on) {
        d.value = a.value;
      }
      await Db.saveDevice(d);
    }
    await Db.addLog('scene', '执行场景「' + s.name + '」，共 ' + s.actions.length + ' 个设备动作');
  }

  /** 推进一次环境模拟，并执行规则；返回本次触发的规则数 */
  async tick(): Promise<number> {
    this.env = EnvSimulator.next(this.env, this.devices);
    const hits: RuleHit[] = RuleEngine.evaluate(this.env, this.rules, this.devices);
    for (const h of hits) {
      const d: Device | undefined = this.findDevice(h.rule.deviceId);
      if (d === undefined) {
        continue;
      }
      d.on = h.rule.targetOn;
      if (h.rule.targetOn && h.rule.targetValue > 0) {
        d.value = h.rule.targetValue;
      }
      await Db.saveDevice(d);
      await Db.addLog('rule', h.text);
    }
    return hits.length;
  }

  async saveRule(r: Rule): Promise<void> {
    const id: number = await Db.saveRule(r);
    r.id = id;
    await Db.addLog('rule', '保存规则「' + r.name + '」：' + r.describe() + (r.enabled ? '（已启用）' : '（已停用）'));
  }

  async removeRule(id: number): Promise<void> {
    await Db.deleteRule(id);
    await Db.addLog('rule', '删除了一条规则');
  }

  async clearLogs(): Promise<void> {
    await Db.clearLogs();
    this.logs = [];
  }

  /** 重置演示数据（测试用） */
  async reset(): Promise<void> {
    await Db.resetAll();
    await this.reload();
  }
}
