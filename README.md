# 智寓 SmartDorm · 智能宿舍

> 《移动应用开发基础》期末大作业 —— 主题三：智能场景规则编排与交互仿真系统
>
> 作者：徐梓旋 20240313145（独立完成）　GitHub：[@xzx145](https://github.com/xzx145)

把宿舍里的灯、风扇、空调、窗帘、插座、门锁抽象成「设备 + 环境 + 规则」：设备可手动控制、可被场景批量驱动，环境随时间和设备状态演推，规则在条件满足时自动执行动作——所有状态与日志都落库，重启不丢。

## ✨ 功能一览

| 模块 | 说明 |
|---|---|
| 设备总览 | 7 台设备（主灯/台灯/吊扇/空调/窗帘/插座/门锁），两列卡片，开关即时生效 |
| 设备详情 | 单台设备的开关 + 数值滑杆（亮度%、风速档、空调温度℃、窗帘开合%），保存即落库 |
| 一键场景 | 回寝 / 学习 / 睡眠 / 外出，一键批量执行多个设备动作 |
| 规则引擎 | 条件（温度/湿度/CO₂ 高于或低于阈值）→ 动作（开/关某设备并设定数值），支持启停、去重、编辑、删除 |
| 环境仿真 | 每 6 秒推进 10 分钟模拟时间；空调拉低温度、风扇与开窗降低 CO₂，温湿度带随机扰动 |
| 操作日志 | 手动操作、场景执行、规则触发全部记录，最多保留 300 条，可清空 |
| 数据持久化 | RDB（SQLite）存储 4 张表，杀进程重启后设备状态、规则、日志全部恢复 |

## 🖼 运行截图

| 总览 | 场景 | 规则 | 日志 |
|---|---|---|---|
| ![总览](docs/screenshots/01-home.jpg) | ![场景](docs/screenshots/02-scene.jpg) | ![规则](docs/screenshots/03-rule.jpg) | ![日志](docs/screenshots/04-log.jpg) |

| 设备详情 | 规则编辑 | 规则触发 | 数据恢复 |
|---|---|---|---|
| ![设备详情](docs/screenshots/05-device.jpg) | ![规则编辑](docs/screenshots/06-rule-edit.jpg) | ![规则触发](docs/screenshots/07-rule-fired.jpg) | ![数据恢复](docs/screenshots/08-restore.jpg) |

**运行录屏**：见 `docs/demo.mp4`（录制方式：模拟器启动应用 → 依次点击四个页签、进入设备详情、执行场景、新建规则、推进时间触发规则；约 60 秒）

## 🛠 开发环境

| 项目 | 版本 |
|---|---|
| IDE | DevEco Studio 5.0.13.240 |
| SDK | HarmonyOS 5.0.5(17)，API 12 |
| 语言 | ArkTS（Stage 模型） |
| 持久化 | @kit.ArkData `relationalStore` |
| 运行设备 | Phone 模拟器 1280×2340（API 12） |

## 🚀 运行方式

1. 用 DevEco Studio 打开本仓库根目录（`File → Open`），等待 Sync 完成；
2. 首次打开若提示缺少依赖，执行 `ohpm install`；
3. 选择 `entry` 模块，设备选 **Phone 模拟器**（或真机）；
4. 点击 Run ▶，首次启动会自动建库并写入默认设备/场景/规则；
5. 想在模拟器里看到规则触发，可在「总览」点 **推进 10 分钟** 几次，或等自动模拟。

命令行构建（可选）：

```bash
hvigorw --mode module -p product=default -p buildMode=debug assembleHap
```

## 📁 目录结构

```
SmartDorm/
├── AppScope/                     # 应用级配置与图标
├── entry/src/main/
│   ├── ets/
│   │   ├── entryability/         # 应用入口 Ability
│   │   ├── model/Models.ets      # 领域模型（Device/Scene/Rule/Log/Env）
│   │   ├── service/
│   │   │   ├── Db.ets            # RDB 封装（4 张表 + 播种 + 日志裁剪）
│   │   │   ├── Store.ets         # 用例编排（开关/场景/规则/日志）
│   │   │   ├── RuleEngine.ets    # 规则判定（纯函数）
│   │   │   └── EnvSimulator.ets  # 环境推演（Mock）
│   │   └── pages/
│   │       ├── Index.ets         # 总览/场景/规则/日志 四个页签
│   │       ├── DeviceDetail.ets  # 设备详情
│   │       └── RuleEdit.ets      # 规则新建/编辑
│   └── resources/                # 字符串、颜色、页面清单
└── docs/
    ├── 需求说明书.md
    ├── screenshots/              # 运行截图
    └── demo.mp4                  # 运行录屏
```

## 🧩 关键实现

- **规则评估为纯函数**：`RuleEngine.evaluate(env, rules, devices)` 只读不写，方便 Mock 与单元测试；去重逻辑「设备已处于目标状态就跳过」避免每个 tick 重复触发。
- **状态与持久化解耦**：页面只持有 `@State` 副本，`Store.reload()` 后重新同步，保证 UI 与数据库一致。
- **日志自裁剪**：写入后执行一条 `DELETE ... NOT IN (SELECT ... LIMIT 300)`，防止长期运行撑大数据库。
- **环境仿真有反馈闭环**：空调开启后温度向设定值收敛，风扇/开窗降低 CO₂，因此规则触发后能观察到环境变化，而不是死数据。

## 📄 文档

- [软件需求说明书](docs/需求说明书.md)

## 📝 许可

课程作业，仅供学习交流。
