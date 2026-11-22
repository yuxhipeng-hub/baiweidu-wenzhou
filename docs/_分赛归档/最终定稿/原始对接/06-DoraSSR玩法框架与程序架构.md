# 06 Dora SSR 玩法框架与程序架构（《白苇渡》）

## 一、 推荐工程目录结构（兼容现有 `game/` 骨架）

```text
game/
├── init.lua                -- 入口：场景调度、主循环、全局事件总线
├── state.lua               -- 全局状态管理（当前夜晚、背包、真结局计数、存档/读档）
├── map.lua                 -- 地图加载、四层渲染、Y轴排序、水位/浓雾/狂风环境系统
├── frontier.lua            -- 区域切换、门禁解锁（断桥、裂纹石、浓雾栈桥、长石桥）
├── player.lua              -- 玩家控制、移动/涉水、闪避、工具使用、摇铃交互
├── combat.lua              -- 伤害判定、双碰撞盒（护甲/弱点）、受击反馈与击退
├── enemies/
│   ├── fsm.lua             -- 通用有限状态机基类
│   ├── mobs.lua            -- 石甲虫 / 泥潜鳗 / 礁甲螺 AI
│   ├── boss_crab.lua       -- 第一夜：背闸蟹（撞石敢当破防）
│   ├── boss_angler.lua     -- 第二夜：衔灯巨鮟鱇（潜雾假灯 + 猎弓/火盆破招）
│   └── boss_turtle.lua     -- 第三夜：负钟老鳌（声波遮挡 + 撞石柱共鸣）
├── interact.lua            -- 机关状态机（望归灯、床、石敢当、闸轮、火盆、神龛、灯楼）
├── cutscene.lua            -- 非侵入式演出（摇铃双闪、桥上提灯重逢、塔顶回灯、片尾巡游）
├── ui.lua                  -- 极简 HUD、头顶飘字（FloatingText）、主菜单/暂停
├── audio.lua               -- BGM、环境雨风声、铜铃/钟鸣/水花音效管理
└── config/
    ├── story.lua           -- 文案、头顶飘字、四夜环境参数
    └── entities.lua        -- 角色、怪物、道具数值与资产路径映射
```

---

## 二、 核心系统实现规范

### 1. 全局状态与四夜流程 (`state.lua`)
- **全局状态字段**：
  - `night`: `1 | 2 | 3 | 4`
  - `waterLevel`: `"high_tide" | "mudflat" | "storm_surge" | "low_tide"`
  - `inventory`: `{ bell = true, lantern = false, hammer = false, bow = false, torch = false, stones = 0, herbs = 0, salt = 0 }`
  - `worldFlags`: `{ gateOpened = false, crackStoneBroken = false, bridgeShortcutDown = false, lighthouseLit = false }`
  - `trueEndingFlags`: `{ compassReturned = false, shrineQuarryFixed = false, shrineCliffFixed = false, towerWindowFixed = false }`
- **重生与存档**：在安全屋木床交互时写入本地存档（JSON 或 Lua 序列化）；玩家血量归零时播放倒地淡出，在安全屋床边满血醒来并保留已解锁捷径与关键道具，不设惩罚性丢装备。

### 2. 玩家控制与环境交互 (`player.lua` & `map.lua`)
- **移速修正公式**：
  `finalSpeed = baseSpeed * terrainFactor * windFactor`
  - `terrainFactor`：陆地/木栈道 `1.0`；浅水区 `0.65`；淤泥区 `0.50`。
  - `windFactor`（第三夜狂风期）：若玩家未处于带 `wind_shelter` Tag 的掩体后方，施加沿风向的持续推力，同时缩小防风提灯照明半径。
- **核心动作按键建议**：
  - 移动：`WASD` / 方向键
  - 翻滚闪避：`Space`（含 `0.3s` 无敌帧与 `0.6s` 冷却）
  - 攻击 / 使用当前工具：`J` / 鼠标左键
  - 切换工具（旧工具 / 重锤 / 猎弓 / 火把）：`Q` / 数字键 `1-4`
  - 场景交互（采集 / 开闸 / 扶神龛 / 休整）：`E`
  - 摇响平安铜铃：`R`（第一、二夜可用；第三夜交由阿澜后禁用，按下触发轻声飘字「平安铃留在阿澜那儿了」）

### 3. 三大环境机制实现建议
1. **第一夜・水位切换**：开启北侧旧闸轮后，触发 `waterLevel = "low_tide"`，淡出石桥上的水体贴图并移除断桥阻挡碰撞体，允许玩家走上石桥中段。
2. **第二夜・白毛雾视野遮罩**：在光照层叠加全屏暗雾遮罩，挖空玩家周身圆形视野（手持驱雾火把半径扩大 1.8 倍）及所有已点燃的 `驱雾火盆` 区域。摇响铜铃时，在正确通路方向生成半透明音波涟漪提示。
3. **第三夜・周期性狂风**：计时器循环（平缓期 `6s` -> 预警风声与飞叶粒子 `1.5s` -> 强风推力期 `3.5s`）。强风期检测玩家是否位于 `wind_shelter` 碰撞盒的背风侧。

### 4. 战斗与 Boss 通用架构 (`combat.lua` & `enemies/fsm.lua`)
- **双状态伤害倍率**：Boss 处于常态（护甲状态）时承受 `0.35x` 伤害（猎弓远程磨血或试探）；触发特定机制进入 `Exposed`（破防窗口）后承受 `2.0x` 伤害并附带受击顿帧与闪白反馈。
- **三大 Boss 破防触发契约**：
  - **背闸蟹**：`Charge` 状态碰撞到 Tag 为 `shigandang` 的刚体 -> 立即切入 `Exposed`（持续 `4.0s`）。
  - **衔灯巨鮟鱇**：`Submerge` 潜雾状态时，其假红灯子碰撞体被玩家箭矢命中，或游入已点燃 `驱雾火盆` 半径内 -> 立即切入 `Exposed`（持续 `4.0s`）。玩家摇铃时短暂显示其水花轮廓 `1.5s`。
  - **负钟老鳌**：`Charge` 状态碰撞到 Tag 为 `temple_pillar` 的完整石柱 -> 石柱耐久 `-1`（归零变矮石墩），老鳌切入 `Exposed`（持续 `4.5s`）；兜底机制：`Stomp` 后摇期间被重锤蓄力命中背部 -> 同样切入 `Exposed`。

### 5. 非侵入式演出与头顶飘字 (`cutscene.lua` & `ui.lua`)
- **头顶飘字组件（FloatingText）**：挂载在说话角色/主角头顶上方 `+1.2U` 处，淡入 `0.2s` -> 停留 `2.2s` -> 上浮淡出 `0.4s`。同角色连续触发时平滑顶替旧文本，不打断玩家移动。
- **四场核心轻演出（锁定或半锁定镜头，无需过场视频）**：
  1. **第一夜首次摇铃**：玩家在断桥观望点按 `R` -> 镜头缓移向对岸灯楼 -> 停顿 `0.8s` -> 灯楼暖红光源闪烁两次 -> 镜头回移，飘字确认平安。
  2. **第一夜桥上重逢**：石桥中段按 `R` -> 灯楼不闪 -> 对岸生成持灯阿澜 NPC 沿直线 `walk_lantern` 走向玩家 -> 会合触发台词 -> 镜头巡游回安全屋。
  3. **第三夜塔顶回灯**：修罩点灯后 -> 播放远方清亮双铃声 -> 屏幕提示按交互键 -> 玩家亲手让灯楼红灯闪两下。
  4. **第四夜千灯归渡**：外海堤修补完成后，沿途所有渔屋门前望归灯依次点亮，晨光渐亮，玩家保有操作权步行回家挂回铜铃。

---

## 三、 与建模/地图队友的硬性接口契约（联调清单）

| 对接项 | 统一约定值 | 校验方 |
| --- | --- | --- |
| 体量基准 | 玩家身高 = `1.0U`；地图 1 格 ≈ `0.8U ~ 1.0U` | 地图 + 建模 + 程序 |
| 角色/物件锚点 | 统一在脚底中心 `(0.5, 0.0)`，程序按 `-posY` 自动设置 Z-order | 建模 + 程序 |
| 地图四层命名 | `layer_ground`、`layer_water`、`layer_collision`、`layer_lighting` | 地图 + 程序 |
| 关键机关 Tag | `shigandang`、`shipwreck_cover`、`temple_pillar`、`wind_shelter`、`brazier`、`shrine` | 地图 + 程序 |
| 角色/Boss 动画 Key | 严格沿用 `04` 与 `05` 文档英文 Key（如 `idle`、`ring_bell`、`stun_exposed`） | 建模 + 程序 |
