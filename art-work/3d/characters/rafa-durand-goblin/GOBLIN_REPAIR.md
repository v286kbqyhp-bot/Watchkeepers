# 地精战败动作修复 · 2026-11-30

当前交接文件：`goblin-defeat-review.blend`。本轮只处理地精，德鲁伊及金发白袍未继续修改。六方向逐帧结构检查完成，未见此前的严重人体结构变形；作者已于 2026-11-30 回复“通过了”，当前地精绑定与战败动作验收通过。Blender 实机交接记录见 `goblin-blender-handoff.json`。

## 修复内容

- 身体连通片独立计算 Blender bone heat 权重；护甲和腰布不参与身体骨热。头部保持原有形状，颈部作平滑过渡。
- 对齐地精拟合骨架与 Quaternius Death01 第一帧的骨骼方向，再传递后续旋转。肩带沿胸腔保留拟合骨架的轴向，避免照搬源锁骨轴向导致肩部翻折。
- 依身体实际表面校正接地；用保持骨长的两段关节求解调整手臂、脚踝，并在撞地后放松手臂和头颈。未用缩放肢体或削弱整段动作掩盖变形。
- 原有 3 个腰布连通片（34058、34362、35174）分出为 2,027 顶点衣料，使用腰部固定、身体与地面碰撞计算下落。身体余下 61,819 顶点，合计仍为原来的 63,846 顶点；剑保持原件。不是新建衣服或替换模型。
- 布料求解残留的最多约 2.1 cm 穿地作最终接触投影修正。97 帧衣料结果保存为 shape keys，播放不依赖本机外部布料缓存；模拟设置另存 `goblin-cloth-simulation.blend`。

## 动作与使用

- 动作来源：Quaternius UAL1 Standard 的 `Death01`，CC0；模型来源：rafa durand 的 GOBLIN，CC BY 4.0。原始来源与署名见素材库既有记录。
- Blender 5.3.0；场景 `Goblin - Defeat review`；Action `Goblin Defeat - calibrated and grounded`。
- 30 fps；0–72 帧为原动作适配，73–96 帧为倒地保持及衣料停稳。96 帧后继续保持最终姿势。预览循环回到起点仅为重复展示，不是游戏复活动作。
- 地面 `QA Ground - contact reference only` 仅用于接地检查，不是游戏美术资产，导出角色时排除。
- 制作脚本位于 `../rigging-20261130/`：`repair_goblin_defeat.py` → `goblin_ground_cleanup.py` → `goblin_cloth_cleanup.py`。

## 检查证据

- 最终文件 SHA-256：`36530e4e23a9e1878041af64806cb04b4a8c1b961845284698d1d3436e48c55f`。
- `delivery-validation.json`：身体和衣料 Basis 与拆分前原网格坐标最大差异均为 0；骨骼最大长度误差约 0.00000126 m、缩放误差为 0；96–120 帧全部可见角色网格保持一致。
- 正、背、左、右、前斜、后斜六个方向，0–96 每帧渲染；图像及每方向版本回执位于 `art-work/2d/characters/rafa-durand-goblin/delivery-audit/`。
- Cycles Persistent Data 在跨角度批量渲染时曾出现异常黑块；已通过同文件新进程渲染确认，受影响角度改为每个方向启动独立 Blender 进程、重新载入同一文件渲染，避免跨相机复用陈旧数据。黑块图不能作为结构检查依据。
- 保留用户允许的细小穿插限度：全部附件与身体合计最低点仍有约 1.1 cm 局部穿地，身体皮肤最大约 3.5 mm；不是零穿模模型。重点排除人体塌陷、异常拉长、关节反折及整片衣料穿地。布料自身复杂褶皱未宣称自碰撞完全无交叠。
- 作者已确认当前展示稿；正式游戏接入另行处理，本轮未替换游戏运行资源。

## AI 辅助范围

Codex 编写绑定、骨骼动画适配、接触修正、原衣料模拟与烘焙及验收脚本；未生成新角色、贴图或动作素材。原始下载文件未覆盖。

## Blender 实机交接

已打开核对过的 `goblin-defeat-review.blend`，材质预览下播放 0–96 帧。原生窗口截图为 `goblin-blender-window-3.png`、`goblin-blender-window-6.png`、`goblin-blender-window-9.png`；回执记录文件哈希、Action、30 fps、播放状态和多个不同帧。前台文件哈希与六方向检查一致，保持窗口打开供作者检查。MCP 插件未连接，本次以 Blender 自身定时器和原生窗口截图核实播放。

## 作者验收

2026-11-30，作者在 Blender 实机播放交接后回复“通过了”。当前地精绑定与战败动作获准，工程及 SHA-256 与上方检查记录一致；不扩展为其他角色、其他动作或发布授权。后续地精工作以 `goblin-defeat-review.blend` 为基准，避免回到旧失败试稿。
