/**
 * 智寓 —— 数据持久化层（RDB / relationalStore）
 * 表：device / scene / rule / log
 * 作者：徐梓旋 20240313145
 */
import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Device, DeviceKind, Scene, SceneAction, Rule, Metric, CompareOp, LogItem, kindName } from '../model/Models';

const DB_NAME = 'smartdorm.db';

const SQL_DEVICE = `CREATE TABLE IF NOT EXISTS device (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  kind TEXT NOT NULL,
  room TEXT NOT NULL,
  on_state INTEGER NOT NULL,
  value INTEGER NOT NULL
)`;

const SQL_SCENE = `CREATE TABLE IF NOT EXISTS scene (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  icon TEXT NOT NULL,
  actions TEXT NOT NULL
)`;

const SQL_RULE = `CREATE TABLE IF NOT EXISTS rule (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  enabled INTEGER NOT NULL,
  metric TEXT NOT NULL,
  op TEXT NOT NULL,
  threshold REAL NOT NULL,
  device_id INTEGER NOT NULL,
  target_on INTEGER NOT NULL,
  target_value INTEGER NOT NULL
)`;

const SQL_LOG = `CREATE TABLE IF NOT EXISTS log (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  time TEXT NOT NULL,
  text TEXT NOT NULL,
  source TEXT NOT NULL
)`;

export class Db {
  private static store: relationalStore.RdbStore | null = null;

  /** 打开数据库并建表；首次调用时播种默认数据 */
  static async init(context: common.UIAbilityContext | common.Context): Promise<void> {
    if (Db.store !== null) {
      return;
    }
    const config: relationalStore.StoreConfig = {
      name: DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S1
    };
    const store: relationalStore.RdbStore = await relationalStore.getRdbStore(context, config);
    await store.executeSql(SQL_DEVICE);
    await store.executeSql(SQL_SCENE);
    await store.executeSql(SQL_RULE);
    await store.executeSql(SQL_LOG);
    Db.store = store;
    await Db.seedIfEmpty();
  }

  private static requireStore(): relationalStore.RdbStore {
    if (Db.store === null) {
      throw new Error('Db 尚未初始化，请先调用 Db.init(context)');
    }
    return Db.store as relationalStore.RdbStore;
  }

  /** 首次运行写入默认设备、场景、规则，保证界面不为空 */
  private static async seedIfEmpty(): Promise<void> {
    const devices: Device[] = await Db.loadDevices();
    if (devices.length > 0) {
      return;
    }
    const seeds: Device[] = [
      new Device(1, '主灯', DeviceKind.LIGHT, '宿舍', true, 60),
      new Device(2, '台灯', DeviceKind.LIGHT, '书桌', false, 40),
      new Device(3, '吊扇', DeviceKind.FAN, '宿舍', false, 2),
      new Device(4, '空调', DeviceKind.AC, '宿舍', false, 26),
      new Device(5, '窗帘', DeviceKind.CURTAIN, '阳台', false, 0),
      new Device(6, '插座', DeviceKind.SOCKET, '书桌', false, 0),
      new Device(7, '门锁', DeviceKind.LOCK, '门厅', true, 0)
    ];
    for (const d of seeds) {
      await Db.saveDevice(d);
    }

    const scenes: Scene[] = [
      new Scene(1, '回寝模式', '🌙', [
        new SceneAction(1, true, 70),
        new SceneAction(5, false, 0),
        new SceneAction(7, false, 0)
      ]),
      new Scene(2, '学习模式', '📚', [
        new SceneAction(1, true, 90),
        new SceneAction(2, true, 50),
        new SceneAction(6, true, 0)
      ]),
      new Scene(3, '睡眠模式', '😴', [
        new SceneAction(1, false, 0),
        new SceneAction(2, false, 0),
        new SceneAction(5, true, 0),
        new SceneAction(4, false, 26)
      ]),
      new Scene(4, '外出模式', '🚪', [
        new SceneAction(1, false, 0),
        new SceneAction(2, false, 0),
        new SceneAction(3, false, 0),
        new SceneAction(6, false, 0),
        new SceneAction(7, true, 0)
      ])
    ];
    for (const s of scenes) {
      await Db.saveScene(s);
    }

    const rules: Rule[] = [
      new Rule(0, '高温自动制冷', true, Metric.TEMP, CompareOp.GT, 28, 4, true, 24),
      new Rule(0, '闷热自动通风', true, Metric.CO2, CompareOp.GT, 1200, 3, true, 2),
      new Rule(0, '潮湿自动除湿', false, Metric.HUMI, CompareOp.GT, 70, 4, true, 24),
      new Rule(0, '入睡自动关灯', true, Metric.TEMP, CompareOp.LT, 18, 1, false, 0)
    ];
    for (const r of rules) {
      await Db.saveRule(r);
    }
    await Db.addLog('system', '首次启动，已生成默认设备与规则');
  }

  // ---------------- device ----------------
  static async loadDevices(): Promise<Device[]> {
    const list: Device[] = [];
    const rs: relationalStore.ResultSet = await Db.requireStore().querySql(
      'SELECT id, name, kind, room, on_state, value FROM device ORDER BY id', []);
    while (rs.goToNextRow()) {
      list.push(new Device(
        rs.getLong(rs.getColumnIndex('id')),
        rs.getString(rs.getColumnIndex('name')),
        rs.getString(rs.getColumnIndex('kind')) as DeviceKind,
        rs.getString(rs.getColumnIndex('room')),
        rs.getLong(rs.getColumnIndex('on_state')) === 1,
        rs.getLong(rs.getColumnIndex('value'))
      ));
    }
    rs.close();
    return list;
  }

  static async saveDevice(d: Device): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'id': d.id,
      'name': d.name,
      'kind': d.kind,
      'room': d.room,
      'on_state': d.on ? 1 : 0,
      'value': d.value
    };
    await Db.requireStore().insert('device', bucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  // ---------------- scene ----------------
  static async loadScenes(): Promise<Scene[]> {
    const list: Scene[] = [];
    const rs: relationalStore.ResultSet = await Db.requireStore().querySql(
      'SELECT id, name, icon, actions FROM scene ORDER BY id', []);
    while (rs.goToNextRow()) {
      const raw: string = rs.getString(rs.getColumnIndex('actions'));
      const actions: SceneAction[] = JSON.parse(raw) as SceneAction[];
      list.push(new Scene(
        rs.getLong(rs.getColumnIndex('id')),
        rs.getString(rs.getColumnIndex('name')),
        rs.getString(rs.getColumnIndex('icon')),
        actions
      ));
    }
    rs.close();
    return list;
  }

  static async saveScene(s: Scene): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'id': s.id,
      'name': s.name,
      'icon': s.icon,
      'actions': JSON.stringify(s.actions)
    };
    await Db.requireStore().insert('scene', bucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  // ---------------- rule ----------------
  static async loadRules(): Promise<Rule[]> {
    const list: Rule[] = [];
    const rs: relationalStore.ResultSet = await Db.requireStore().querySql(
      'SELECT id, name, enabled, metric, op, threshold, device_id, target_on, target_value FROM rule ORDER BY id', []);
    while (rs.goToNextRow()) {
      list.push(new Rule(
        rs.getLong(rs.getColumnIndex('id')),
        rs.getString(rs.getColumnIndex('name')),
        rs.getLong(rs.getColumnIndex('enabled')) === 1,
        rs.getString(rs.getColumnIndex('metric')) as Metric,
        rs.getString(rs.getColumnIndex('op')) as CompareOp,
        rs.getDouble(rs.getColumnIndex('threshold')),
        rs.getLong(rs.getColumnIndex('device_id')),
        rs.getLong(rs.getColumnIndex('target_on')) === 1,
        rs.getLong(rs.getColumnIndex('target_value'))
      ));
    }
    rs.close();
    return list;
  }

  /** id=0 表示新增，返回新记录的 id */
  static async saveRule(r: Rule): Promise<number> {
    const bucket: relationalStore.ValuesBucket = {
      'name': r.name,
      'enabled': r.enabled ? 1 : 0,
      'metric': r.metric,
      'op': r.op,
      'threshold': r.threshold,
      'device_id': r.deviceId,
      'target_on': r.targetOn ? 1 : 0,
      'target_value': r.targetValue
    };
    if (r.id === 0) {
      return await Db.requireStore().insert('rule', bucket);
    }
    bucket['id'] = r.id;
    await Db.requireStore().insert('rule', bucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
    return r.id;
  }

  static async deleteRule(id: number): Promise<void> {
    const predicates = new relationalStore.RdbPredicates('rule');
    predicates.equalTo('id', id);
    await Db.requireStore().delete(predicates);
  }

  // ---------------- log ----------------
  static async loadLogs(limit: number): Promise<LogItem[]> {
    const list: LogItem[] = [];
    const rs: relationalStore.ResultSet = await Db.requireStore().querySql(
      'SELECT id, time, text, source FROM log ORDER BY id DESC LIMIT ?', [limit]);
    while (rs.goToNextRow()) {
      list.push(new LogItem(
        rs.getLong(rs.getColumnIndex('id')),
        rs.getString(rs.getColumnIndex('time')),
        rs.getString(rs.getColumnIndex('text')),
        rs.getString(rs.getColumnIndex('source'))
      ));
    }
    rs.close();
    return list;
  }

  /** 写一条日志；超过 300 条时裁剪最旧的，避免无限增长 */
  static async addLog(source: string, text: string): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'time': Db.nowText(),
      'text': text,
      'source': source
    };
    await Db.requireStore().insert('log', bucket);
    await Db.requireStore().executeSql(
      'DELETE FROM log WHERE id NOT IN (SELECT id FROM log ORDER BY id DESC LIMIT 300)');
  }

  static async clearLogs(): Promise<void> {
    await Db.requireStore().executeSql('DELETE FROM log');
  }

  static nowText(): string {
    const d = new Date();
    const hh: string = d.getHours() < 10 ? '0' + d.getHours() : '' + d.getHours();
    const mm: string = d.getMinutes() < 10 ? '0' + d.getMinutes() : '' + d.getMinutes();
    const ss: string = d.getSeconds() < 10 ? '0' + d.getSeconds() : '' + d.getSeconds();
    return hh + ':' + mm + ':' + ss;
  }

  /** 便于测试：清空全部表后重新播种 */
  static async resetAll(): Promise<void> {
    await Db.requireStore().executeSql('DELETE FROM device');
    await Db.requireStore().executeSql('DELETE FROM scene');
    await Db.requireStore().executeSql('DELETE FROM rule');
    await Db.requireStore().executeSql('DELETE FROM log');
    await Db.seedIfEmpty();
  }
}
