# 2026-12-03 角色动作补齐检查稿

地精射箭已在 Blender 实际打开并播放核对，交接时重新打开后窗口再次正常退出；不反复重新启动，不把关闭窗口视为通过。其他工程按作者要求逐个打开审核。下表均未获得本轮作者验收；工程检查不等于正式接入。

| 动作 | 工程 | 播放范围 | 状态 |
|---|---|---|---|
| 地精射箭 | `art-work/3d/characters/rafa-durand-goblin/archery/goblin-archery-low-memory-review.blend` | 30 FPS，0–144 | 已原生播放，待作者审核 |
| 地精荆棘施法动作 | `art-work/3d/characters/rafa-durand-goblin/goblin-thorns-cast-low-memory-review.blend` | 30 FPS，0–89 | 检查稿，待逐项原生交接 |
| 精灵地面战锤 | `art-work/3d/weapons/hammer_02/elf-ground-hammer-low-memory-review.blend` | 30 FPS，0–99 | 检查稿，待逐项原生交接 |
| 精灵空中战锤 | `art-work/3d/weapons/hammer_02/elf-air-hammer-low-memory-review.blend` | 30 FPS，0–99 | 检查稿，待逐项原生交接 |
| 德鲁伊地面战锤 | `art-work/3d/weapons/hammer_02/druid-ground-hammer-low-memory-review.blend` | 30 FPS，0–179 | 检查稿，待逐项原生交接 |
| 德鲁伊空中战锤 | `art-work/3d/weapons/hammer_02/druid-air-hammer-low-memory-review.blend` | 30 FPS，0–179 | 检查稿，待逐项原生交接 |
| 白袍女地面战锤 | `art-work/3d/weapons/hammer_02/eirvanna-ground-hammer-low-memory-review.blend` | 30 FPS，0–179 | 检查稿，待逐项原生交接 |
| 白袍女空中战锤 | `art-work/3d/weapons/hammer_02/eirvanna-air-hammer-low-memory-review.blend` | 30 FPS，0–179 | 检查稿，待逐项原生交接 |
| 白袍女地面新版剑下劈 | `art-work/3d/characters/eirvanna/eirvanna-ground-sword-fast-downslash-review.blend` | 30 FPS，0–179 | 检查稿，待逐项原生交接 |
| 白袍女空中新版剑下劈 | `art-work/3d/characters/eirvanna/eirvanna-air-sword-fast-downslash-review.blend` | 30 FPS，0–179 | 检查稿，待逐项原生交接 |
| 龙受击 | `art-work/3d/characters/regina-european-dragon/dragon-hit-low-memory-review.blend` | 24 FPS，1–80 | 检查稿，待逐项原生交接 |
| 龙死亡 | `art-work/3d/characters/regina-european-dragon/dragon-death-low-memory-review.blend` | 24 FPS，1–100 | 检查稿，待逐项原生交接 |

## 来源和修改

- 地精射箭复用 Kevin Iglesias Human Archer FREE 男版 Load/Hold/Release 及原包弓箭；弓弦沿用作者已授权曲线。对齐侧身骨盆站位，使用原网格清理副本求解上身权重后转回原网格，不覆盖已通过行走/挥剑。骨长误差见 archery-complete-motion.json。
- 地精荆棘施法复用 Quaternius UAL1 Spell_Simple 系列手臂动作。第41帧为束缚释放标记：怪物移动完成 → 施放并立即束缚 → 展示预告 → 玩家应对 → 后续近战伤害。此工程没有荆棘几何/特效，也没有修改运行规则。
- 战锤为仓库 Fab hammer_02 原模型；精灵保持握持式原剑动作，德鲁伊/白袍女保持悬浮武器动作。对齐原剑握持轨迹及武器轴，身体动作不改；六份 build.json 保存来源 SHA、握持误差及身体采样帧核对。精灵用实际材质渲染核对红发，避免 Workbench 把程序材质显示成白色。
- 白袍女保留身体、呼吸、悬浮及衣裙原状态；地面/空中均改为90°剑尖向上，前伸75°停顿，第82–87帧快劈到-45°，第93–145帧慢收回。181帧身体求值几何逐帧一致。
- 龙复用 Regina Cachoa European Dragon 原骨架、Fly、Idle Sit。受击为后仰/轻退并恢复飞行；死亡为失去飞行、收拢、侧倒、尾巴落下和尸体保持。五个原网格的几何、拓扑和命名权重与原导入一致；死亡60–100帧保持误差小于0.00001，贴地最低点误差小于0.000001米。

## 核对与交接

- 各 qa 文件夹保存本轮工程 SHA、正背左右及前后斜角关键帧；contact/continuous 文件为拉弓、释放、快劈、受击或坠落过程的连续采样。不是每帧人工验收，也不能代替作者在 Blender 观看。
- 地精射箭实际 native 文件 SHA 为 `41845cd477935a24d242b65a831bba194718e24a9af00a8e8140b5c292fed6bd`；Blender 5.3.0，0–144帧，30 FPS，记录实测约28–30 FPS。scene `Goblin - Complete archery`；原生截图及播放记录在 archery/。
- 其他文件已准备，仍需逐个原生打开、实播并由作者确认；不自动轮播切项。
- 本轮未导出游戏图集，未接入 Godot，未提交/推送。保留原工程，不覆盖已验收资产。
- AI 辅助工作为脚本、绑定修复、重定向、动作衔接与武器轨迹适配；没有新增 AI 模型或替代素材。第三方素材继续保留既有许可与署名记录。

工程完整哈希与场景选择词：`art-work/3d/characters/review-tools/action-batch-20261203.json`。


## 地精射箭返修：作者否决后的复审稿

原 `goblin-archery-low-memory-review.blend` 被作者明确否决；此前目视检查遗漏肩背鼓起和上臂折叠，不再记作可用版本。

本次修订工程：`art-work/3d/characters/rafa-durand-goblin/archery/goblin-archery-shoulder-refit-review.blend`，SHA-256 `09feb8057bce37d846a43fc3472b936991aae02015efa53e0286a342d45b3c6e`。Action `Goblin archery - fitted shoulder pivots`，Scene `Goblin - Archery shoulder revision`，30fps，0–144循环，106放箭。重新定位肩关节、隔离肩背与头颈权重、按肘关节弯曲平面对齐臂骨，肩部局部线性蒙皮及 Corrective Smooth；弓、箭和已授权弓弦重新对齐手部。原始网格坐标不变，下半身采样差异小于0.000001米；握弓误差0，拉弦接触误差约0.000000124米。

检查证据 `art-work/3d/characters/rafa-durand-goblin/archery/shoulder-refit-qa/`：六角度×六关键帧，背侧近景每3帧检查连续过程，另有肩部放大检查。新工程已独立打开原生 Blender，播放观察约29–30fps，JSON和两张实际窗口截图与工程同目录。原窗口及未保存内容未关闭。项链与颈部近景仍有少量交叠，保留记录。

**当前仍待作者复审，不代表通过；未切换下一动作，未导出游戏图集、未提交推送。** `shoulder-fixed` 初步诊断稿未解决问题，不是交付入口；本节 refit 工程是当前审阅版本。


2026-12-03 作者明确“过了，下一个看地精荆棘施法”：地精射箭 shoulder-refit 版本视觉通过。随后独立打开 `goblin-thorns-cast-low-memory-review.blend`，Scene `Goblin - Thorns binding cast`，30fps、0–89帧循环；实机观察约29–30fps。对应 native-playback.json 和 window-1-3 / window-1-6 截图位于工程同目录。此次仅展示施法动作，未制作荆棘特效，待作者逐项审核；未切换其他动作，未提交推送。


2026-12-03 后续调整：作者要求地精荆棘改在游戏内表现，停止该角色动作制作与审核，工程保留，不算视觉通过。作者允许检查完成后删除临时截图以节省存储，保留工程、素材及可追溯文字记录。本轮清理前盘点 art-work/3d/characters 和 art-work/3d/weapons，PNG/JPG/JPEG 已为0，未重复删除。历史记录中的截图路径可能已按此要求清理，不能当作仍可访问的文件。当前继续精灵地面战锤。

精灵地面战锤已独立打开原生 Blender，Scene `Elf-ground - Hammer attack`，时间轴30fps、0–99循环，材质视图实际约14–20fps并开启FRAME_DROP，未宣称实时30fps。工程SHA与已有六角度QA记录一致。两张本轮窗口截图目视检查后按作者要求删除，清理清单见 hammer_02/elf-ground-screenshot-cleanup.json；播放JSON与工程保留，等待作者审阅。

2026-12-03 作者回复“可以”，精灵地面战锤记为通过。随后打开精灵空中战锤，工程SHA匹配既有QA，Scene `Elf-air - Hammer attack`，0–99循环；原生记录观察到60、90帧正在播放，约24–26fps。窗口随后正常退出，未捕获新截图、未自动重开。空中战锤仍待作者确认，不把退出当成通过。

2026-12-03 作者要求下一项，打开德鲁伊地面战锤 `druid-ground-hammer-low-memory-review.blend`，Scene `druid-ground - Hammer attack`，30fps、0–179循环。SHA与既有QA一致，原生播放约29–30fps；两张窗口截图检查后按要求删除，播放JSON和清理记录保留。当前待作者审核。精灵空中仅记录作者要求进入下一项，不额外推断明确视觉通过。

2026-12-03 作者“ok下一个”确认德鲁伊地面战锤通过。随后独立打开 `druid-air-hammer-low-memory-review.blend`，Scene `druid-air - Hammer attack`，30fps、0–179循环。SHA与既有QA一致，原生观察约29–30fps；两张窗口截图检查后按要求删除，播放JSON和清理记录保留。德鲁伊空中战锤待作者审核。


2026-12-03 作者确认德鲁伊空中战锤通过。白袍女地面原工程原生播放仅约6–8fps，检查发现其模型1,056,865顶点、1,949,470面，每帧呼吸形态键导致预览卡顿。另存 `art-work/3d/weapons/hammer_02/eirvanna-ground-hammer-fast-review.blend`，SHA `814db5f7d626b4c29c8bdc4ba6a043e7037e686aacb9e602ac2fc1bfc15c7eee`，原工程SHA复核不变。审阅网格减至182,140顶点、233,936面，保留UV/材质；从原网格最近顶点转移呼吸形变量，复用同一呼吸Action与时序，武器轨迹未改。属于近似轻量审阅网格，不声明逐顶点等同原雕刻；高精度模型保留隐藏，原文件未覆盖。

六角度检查0/87/115帧，近景检查原生窗口脸部与裙摆。原生 Scene `eirvanna-ground - Hammer attack`，时间轴30fps，0–179循环，观察实际24–30fps，当前待作者审核。临时渲染/窗口截图检查后删除，清单见 `eirvanna-ground-screenshot-cleanup.json`；保留工程与JSON检查记录，未导出游戏资源或提交推送。


2026-12-03 作者确认白袍女地面战锤通过。下一项白袍女空中战锤沿用已检查的轻量预览方法，另存 `art-work/3d/weapons/hammer_02/eirvanna-air-hammer-fast-review.blend`，SHA `5ce5c6ebe7c2c7b485e43417421dbbc60aa7f16e6cb6f93c640824afe82822d4`。原工程SHA复核未变。预览网格182,140顶点、233,936面，复用原呼吸Action、悬浮父级及武器轨迹；保留原高精度模型隐藏，不宣称与原雕刻逐顶点一致。六角度×0/87/115关键帧及原生近景已检查；Scene `eirvanna-air - Hammer attack`、30fps、0–179循环，实测约28–30fps。临时检查图已删除，保留版本与播放JSON。当前待作者审核，未导出游戏图集、未提交推送。


### 白袍女地面新版剑下劈轻量交接（2026-12-03）

作者“过”确认上一项白袍女空中战锤。当前仅交接地面新版剑下劈，尚待作者确认。工程：`art-work/3d/characters/eirvanna/eirvanna-ground-sword-downslash-lightweight-review.blend`；SHA-256：`5b52707971d5aca003128743a136e987f026a436fcaf5fd74884c3ed34852f34`。Scene：`White robe - Ground sword downslash`，30fps、0–179帧，保留原剑轨迹及 `EIRVANNA - 3 second breathing`。预览网格降为182140顶点，呼吸位移由原网格最近顶点转移，属于轻量近似，不代表原几何完全相同；高精源文件哈希保持不变。检查六角度0/87/115帧及原生播放截图，原生采样约29–30fps并循环。临时检查图已按作者要求删除，版本、播放、清理JSON及工程保留。未导出游戏图集、未接入Godot、未提交推送。


### 白袍女空中新版剑下劈轻量交接（2026-12-03）

作者“可以”确认地面剑下劈。当前交接空中版，待作者审核。工程：`art-work/3d/characters/eirvanna/eirvanna-air-sword-downslash-lightweight-review.blend`；SHA-256：`8e6f5c9100202ca9213f67fddb3a139823c18f3d6d4e9f551ac1a285089b50dc`。Scene `White robe - Flying sword downslash`，30fps、0–179帧；保留悬浮及呼吸Action `EIRVANNA - 3 second breathing`，原剑轨迹不变。预览网格为182140顶点，最近原顶点传递呼吸位移，属于轻量近似；高精原件保留且哈希未变。检查正背、左右、前后斜角0/87/115帧及实际窗口播放，采样约29–30fps、跨循环正常。临时检查图片已清理，工程与JSON保留。本轮未导出游戏图集、未接Godot、未提交推送。


### 龙受击原生交接（2026-12-03）

作者“OK了”确认白袍女空中新版剑下劈。当前仅交接龙受击，待作者审核。工程 `art-work/3d/characters/regina-european-dragon/dragon-hit-low-memory-review.blend`，SHA-256 `b747aa9d79d593a7df65a0517b348d274663948c8bd352be97b9165f35bcfc90`。Scene `Dragon - Hit recoil`；Action `Dragon hit - original skeleton adaptation`；24fps、1–80帧循环。核对匹配哈希的原网格/权重保留检查；重新查看六角度1/5/9/15/34/80帧及1–40帧连续采样，原生播放约23.6–24fps。检查图按要求清除，工程、版本和播放JSON保留。龙死亡尚待单独交接。本轮无Godot资源修改、无提交推送。


### 龙死亡原生交接（2026-12-03）

作者在龙受击播放后要求“继续”，本项交接龙死亡，待作者审核。工程 `art-work/3d/characters/regina-european-dragon/dragon-death-low-memory-review.blend`，SHA-256 `fa97ad922ebeb6f2144d96c58303fdd793091cf4011a5e2cbce1803ee2cfae80`。Scene `Dragon - Lose flight and death`；Action `Dragon death - original skeleton adaptation`；24fps、1–100帧循环审阅。失去飞行后折翼侧倒，38帧接地、60帧后保持倒地。核对相同哈希的原网格/权重保留及贴地检查；重新查看六角度1/15/25/38/60/100帧和1–61连续采样，原生播放约23.6–24fps。检查图已清理，工程、版本及播放JSON保留。未提交推送，本轮无Godot资源修改。


### 本批逐项展示结束（2026-12-03）

作者在龙死亡原生播放后回复“继续”。核对清单：除已明确暂留的地精荆棘施法动作外，其余条目均已逐项打开 Blender 展示，本批无尚未展示的下一项。精灵空中战锤、龙受击与龙死亡的原话为“下一个”或“继续”，保留其准确反馈，不改写成明确“通过”。其余明确通过项见清单。本轮仅更新审阅记录，不自动导出、接入游戏或提交推送。

### 2026-12-04 飞龙动作选定

作者确认“用这套后仰和倒地”。以上两份飞龙工程用于正式战场的非致死与致死受击。24 FPS 源动作每 2 帧采样，原工程保留。四朝向、命中时机与实机录像见本次验收。[飞龙实机记录](../../battle/hit-feedback-20261204/README.md)
