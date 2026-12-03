/**
 * 智寓 —— 规则引擎（纯逻辑，便于单元测试与 Mock）
 * 作者：徐梓旋 20240313145
 */
import { Env, Rule, RuleHit, Device, Metric, CompareOp } from '../model/Models';

export class RuleEngine {
  /** 取环境快照中对应指标的当前值 */
  static metricValue(env: Env, metric: Metric): number {
    switch (metric) {
      case Metric.TEMP: return env.temperature;
      case Metric.HUMI: return env.humidity;
      case Metric.CO2: return env.co2;
      default: return 0;
    }
  }

  /** 判断单条规则是否命中（只判断条件，不看启用状态） */
  static test(rule: Rule, env: Env): boolean {
    const v: number = RuleEngine.metricValue(env, rule.metric);
    if (rule.op === CompareOp.GT) {
      return v > rule.threshold;
    }
    return v < rule.threshold;
  }

  /**
   * 评估全部规则，返回需要执行的命中列表。
   * - 未启用、目标设备不存在的规则直接跳过
   * - 设备已处于目标状态的规则也跳过，避免重复触发
   */
  static evaluate(env: Env, rules: Rule[], devices: Device[]): RuleHit[] {
    const hits: RuleHit[] = [];
    for (const r of rules) {
      if (!r.enabled) {
        continue;
      }
      const dev: Device | undefined = devices.find((d: Device) => d.id === r.deviceId);
      if (dev === undefined) {
        continue;
      }
      if (!RuleEngine.test(r, env)) {
        continue;
      }
      const already: boolean = dev.on === r.targetOn &&
        (!r.targetOn || r.targetValue === dev.value || r.targetValue === 0);
      if (already) {
        continue;
      }
      const action: string = r.targetOn ? ('开启' + dev.name) : ('关闭' + dev.name);
      const text: string = '规则「' + r.name + '」触发：' + r.describe() + ' → ' + action;
      hits.push(new RuleHit(r, dev.name, text));
    }
    return hits;
  }
}
