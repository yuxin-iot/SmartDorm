# 栖舍 SmartDorm · 鸿蒙智能宿舍控制 App

> 《移动应用开发基础》期末大作业　|　物联网工程　24 物联 2　|　周雨欣 20240313215

一个跑在 HarmonyOS 上的宿舍设备控制与自动化应用：首页能实时看到房间温湿度、手动开关四类设备；打开「规则与场景」可以用模板或自己拼条件，写一条“温度高于 28℃ 就开空调”这样的自动化规则；后台每 5 秒推进一次环境模拟并自动执行命中的规则，命中的每一条都会写进「触发日志」。

## 一、功能说明

| 模块 | 功能 | 说明 |
| --- | --- | --- |
| 设备总览 | 4 台设备卡片、开关控制、状态摘要 | 吸顶灯、空调、窗帘、加湿器；摘要随类型变化（亮度 / 设定温度 / 开合度 / 档位） |
| 环境模拟 | 温度、湿度、光照、有人无人 | 空调开机时温度拉向设定值，关机时向室外温度漂移；窗帘开合度映射成光照；每 5 秒推进一次 |
| 规则管理 | 列表、启停开关 | 按优先级降序展示，条件自动翻译成中文句子 |
| 规则编辑 | 模板、条件、动作、表单校验 | 4 个模板一键套用；条件 1～4 个、动作 1～3 个；名称、数值范围都有校验与中文提示 |
| 规则引擎 | 条件求值 + 优先级调度 + 动作执行 | 支持 AND / OR、GT/GE/LT/LE/EQ、跨天时间窗、浮点容差、防抖、重入保护 |
| 触发日志 | 最近 20 条命中记录 | 规则名、触发时间、动作摘要、耗时；支持刷新与清空 |
| 数据持久化 | 应用重启后状态不丢 | 关系型数据库 `smartdorm.db`，4 张表 |

## 二、运行截图

> 截图放在 `docs/screenshots/` 下，按下面的文件名保存即可在 README 中正常显示。

| 首页 | 规则列表 |
| --- | --- |
| ![首页](docs/screenshots/01-首页.png) | ![规则列表](docs/screenshots/02-规则列表.png) |

| 规则编辑 | 触发日志 |
| --- | --- |
| ![规则编辑](docs/screenshots/03-规则编辑.png) | ![触发日志](docs/screenshots/04-触发日志.png) |

| 规则自动执行（温度过阈值 → 空调开启 → 日志新增） |
| --- |
| ![自动执行](docs/screenshots/05-自动执行.png) |

## 二之一、演示录屏（50 秒，与当前代码一致）

录屏托管在本仓库的 Release 附件里，点下面的链接即可下载观看：

- 下载观看：<https://github.com/yuxin-iot/SmartDorm/releases/download/v1.0-demo/SmartDorm-demo.mp4>
- Release 页面：<https://github.com/yuxin-iot/SmartDorm/releases/tag/v1.0-demo>

> 录制于 2026-12-24，全长 50 秒，直接用模拟器里的运行画面演示这个软件是怎么跑起来的：
> **① 首页（0–6 秒）**：吸顶灯 / 空调 / 窗帘 / 加湿器四台设备的开关与档位可以随手切换，顶部温湿度每 5 秒刷新一次。
> **② 规则编辑（6–22 秒）**：点「规则与场景」→「新建规则」，依次填名字（也可点「太热开空调」等模板一键套用）、触发条件（温度 高于 28℃）、触发动作（空调 设为 26℃）、优先级，页面底部实时给出「这条规则会做什么：当温度高于 28℃ 时，空调设定温度调到 26℃」的预览，最后点「保存规则」。
> **③ 规则自动执行（23–50 秒）**：回到首页，后台规则引擎每 5 秒检查一次已启用规则；条件命中后自动把空调打开并弹出「规则已执行：太热自动开空调」，底部同步计数「已触发 1 条」，温湿度数字也在持续变化。为演示触发效果，录制时把该规则的阈值临时调成了 25.5℃，所以温度 26℃ 时即命中；代码里的默认阈值仍是 28℃，可在规则编辑页随时改。

## 三、开发环境

| 项目 | 版本 |
| --- | --- |
| 操作系统 | Windows 11 |
| 开发工具 | DevEco Studio 5.0.5 Release |
| SDK | HarmonyOS SDK 5.0.5(17)，`compatibleSdkVersion` / `targetSdkVersion` 均为 5.0.5(17) |
| 语言与框架 | ArkTS + ArkUI 声明式开发，Stage 模型 |
| 数据库 | `@kit.ArkData` 的 `relationalStore` |
| 运行设备 | HarmonyOS 模拟器（Phone）或 HarmonyOS 5 真机 |
| 包名 | `com.zyx.myapplication` |

## 四、运行方式

1. 用 DevEco Studio 打开本工程根目录（含 `build-profile.json5` 的那一层）。
2. 首次打开点右上角 **Sync Now**，等待依赖同步完成（`oh_modules` 会自动生成，不要手动提交）。
3. 在 **File > Project Structure > Signing Configs** 勾选自动签名（需登录华为账号）。
4. 选择模拟器或真机，点 **Run 'entry'**。
5. 进入首页后：点「规则与场景」→ 右下角 `+` → 选模板「太热开空调」→ 保存；返回首页等几秒，能看到空调自动打开，再进「触发日志」就能看到刚才那条记录。

命令行构建（可选，用于验证代码能编译通过）：

```powershell
# 在工程根目录执行，hvigorw 用 DevEco 自带的
$env:DEVECO_SDK_HOME = "D:\DevEco Studio\sdk"
& "D:\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap --mode module -p product=default -p buildMode=debug --no-daemon
```

## 五、目录结构

```
SmartDorm/
├── AppScope/                     # 应用级配置（包名、图标、版本）
├── entry/src/main/
│   ├── ets/
│   │   ├── common/Constants.ets      # TICK_MS、室外温度等常量
│   │   ├── model/                    # Device、Rule（含 Condition/Action/RuleLog）
│   │   ├── db/                       # AppDatabase（RDB 单例）、RuleStore（DAO）
│   │   ├── service/                  # RuleEngine（规则引擎）、DeviceSimulator（环境模拟）
│   │   ├── viewmodel/                # DeviceViewModel / RuleViewModel / LogViewModel
│   │   └── pages/                    # Index / RuleListPage / RuleEditorPage / LogPage
│   └── resources/base/profile/main_pages.json   # 页面路由
├── test/rule-engine.test.mjs     # 规则引擎单元测试（13 条用例）
└── docs/                         # 软件需求说明书、系统架构图、运行截图
```

## 六、数据结构与存储

数据库 `smartdorm.db`（`SecurityLevel.S1`），4 张表：

| 表 | 主键 | 主要字段 | 用途 |
| --- | --- | --- | --- |
| `device` | `id` | roomId、name、type、power、value、powerW | 设备定义 |
| `rule` | `id` | name、enabled、priority、logic、conditions、actions | 规则；`conditions` / `actions` 以 JSON 字符串存 TEXT |
| `rule_log` | `id` | ruleId、ruleName、triggeredAt、detail、costMs | 触发日志，按 `triggeredAt` 倒序取 20 条 |
| `device_state` | `id` | name、power、value | 首页设备状态，切换开关立即写入并回读校验 |

`RuleEngine` 只依赖 `DeviceContext` 接口（`read / setValue / toggle / notify / hour`），页面用 `DeviceViewModel` 实现它，测试用 Mock 实现它，因此引擎可以脱离设备单独测试。

## 七、单元测试

`test/rule-engine.test.mjs` 用 DevEco 自带的 typescript 把 `service/RuleEngine.ets` 当场转成 CommonJS 后运行，测的是真实源码：

```powershell
$node = "D:\DevEco Studio\tools\node\node.exe"
& $node test\rule-engine.test.mjs
```

13 条用例覆盖正常（4）、边界（5）、异常（4），当前结果：**13 / 13 通过**。

## 八、完成情况

本作业由本人（周雨欣，学号 20240313215，24 物联网工程 2 班，GitHub 账号 `yuxin-iot`）独立完成，仓库内全部代码、文档与截图均由本人编写并提交。

| 模块 | 承担内容 |
| --- | --- |
| 周雨欣（本人） | 首页设备卡片与开关、环境模拟器、规则引擎 `RuleEngine`、规则编辑页 `RuleEditorPage`、规则列表页 `RuleListPage`、触发日志页 `LogPage`、`RuleStore` 与规则/日志持久化、单元测试、工程脚手架与打包、README 与需求说明书 |

## 九、提交规范

提交信息统一使用 `type(scope): 摘要` 的形式，正文用 `-` 列出具体改动，例如：

- `feat(engine): 首页接入规则引擎，模拟周期内自动执行规则`
- `feat(log): 新增规则触发日志页，补充日志清空与数据库就绪判断`
- `test: 增加规则引擎单元测试脚本，13 条用例覆盖正常/边界/异常`
- `docs: 补充软件需求说明书、README 与系统架构图`

`type` 取值：`feat`（新功能）、`fix`（修缺陷）、`refactor`（重构）、`docs`（文档）、`test`（测试）。

## 十、说明

应用内的温湿度、光照、有人无人由 `DeviceSimulator` 模拟产生，没有接真实传感器；规则引擎、页面交互、数据库读写都是真实实现的，关闭应用再打开，规则、日志和设备状态都会恢复。

