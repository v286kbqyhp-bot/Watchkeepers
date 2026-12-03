> 2026-12-03：本咬击稿已被作者更正为抬升咆哮，不再作为当前攻击版本。见 ROAR_REVIEW.md。

# 欧洲龙飞行与近战咬击审阅稿

2026-12-03，作者选定 European Dragon，并要求只用飞行、补上攻击。

- 工程：`dragon-flight-attack-low-memory-review.blend`，Blender 5.3.0。
- SHA-256：`d521836f267ef0264f387d1988ff7b43e2a412d92f6b9f129c2c97980b2de975`。
- `01 Dragon - Fly`：复用原作者 Fly。
- `02 Dragon - Flying bite attack`：飞行基础上蓄势、探身咬击、收回。1–80 帧，24 FPS；第 31 帧为咬合接触标记，未接入游戏伤害逻辑。
- 当前原生 Blender 打开第二场景并循环播放。采样实际显示 23.58–24.00 FPS。窗口截图与播放记录在同目录。

## 修改与来源

European Dragon — Regina Cachoa，[原页](https://sketchfab.com/3d-models/european-dragon-82f393a2e6c048ad80c171ce3b3a7b87)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。必须保留署名、来源、许可链接和修改说明。
原包位于 `art-library/sources/3d/characters/regina-european-dragon/`，保留完整 FBX 与原纹理，未删原包其他动作。工作文件只展示飞行及本次攻击。

Codex 辅助：在原骨架 Fly 上增加根对象前移，以及 Spine、四节 neck、下颌的旋转，保留翅膀、尾巴、四肢的原动画；没有改网格、原权重、骨骼长度或外观。模型用父级统一缩放 0.1；审阅贴图统一缩为 1K 并打包，不替换原贴图。

## 检查结果

- `preservation-check.json`：5 个网格坐标、拓扑和命名权重均与原导入一致。80 帧骨骼位置、缩放及未调整骨骼局部旋转与原 Fly 差值均为 0。
- `qa/`：正、背、左、右、前斜、后斜六角度，1/21/28/31/45/79 帧；另有 19–41 帧每两帧全身和口部近景。检查颈部连接、下颌、四肢、翼膜与尾部，未见本轮新增的明显塌陷或异常拉长。
- 保留原 Fly 的循环范围；第 80 帧至第 1 帧网格最大位移 0.1720，这是循环相邻帧而非要求相同的重复端点。连续帧仍以实际播放验收。
- 原生播放日志包含文件 SHA、当前场景、播放状态与采样 FPS。

状态：**已制作并在 Blender 展示，待作者视觉审核**。未导出像素图集、未接入游戏、未提交推送。近战咬击属于本轮审阅方案，不视为作者已认可攻击节奏。
