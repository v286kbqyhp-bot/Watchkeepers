# 欧洲龙：抬升咆哮攻击

2026-12-03 作者更正：不用咬，先上升咆哮，然后目标角色受到攻击。

当前工程 `dragon-rising-roar-low-memory-review.blend`，SHA-256 `eaef9b45a4b10711ba50d4f3d65d77e55d95de6c62434a9d3ad8c88600f0092e`。
场景 `02 Dragon - Rising roar attack`，24 FPS，1–80 帧。

- 原地扇翅上升；额外高度最大 0.4（工程米）。没有根对象的前后或左右位移。
- 昂头张口咆哮，保持片刻后收势、回落，返回原飞行循环。
- 第 29 帧标记 `Roar - victim hit`：咆哮释放与目标受击的同步点。本轮为 Blender 动作与事件约定，尚未接入 Godot 的伤害或目标受击播放。
- 取消原咬击冲刺及快速闭嘴咬合。旧 `dragon-flight-attack-low-memory-review.blend` 仅为被替代的历史稿，不再用作攻击交付。

## 检查

`roar-qa/` 保存六角度的起始、上升、咆哮、峰值、回落姿势及连续全身／口部近景。已逐组检查头颈、下颌、翼膜、躯干及四肢，未发现本轮新增明显结构塌陷。`roar-preservation-check.json` 对全部 80 帧回读：5 个原网格的坐标、拓扑、权重不变，骨骼平移与缩放不变，未改动骨骼的局部旋转与原 Fly 一致。

低显存审阅：原骨架、原 Fly 与 1K 打包贴图，保留可编辑 Action。已另开原生 Blender 实例播放新版，原窗口与未保存修改不覆盖。播放证据保存为同名 native-playback.json 和窗口截图。

状态：2026-12-03 作者回复“可以”，本版抬升咆哮攻击视觉审核通过。版本与范围见 roar-approval.json；未做像素导出、游戏接入或提交推送。

来源 European Dragon — Regina Cachoa，CC BY 4.0；原件与署名记录沿用 SOURCE.json。AI 辅助修改：在原 Fly 上增加抬升、头颈和下颌旋转，未制作新模型或纹理。


## 2026-12-03 游戏接入更新

作者要求把已有动作接入游戏，本轮像素图集与运行接入记录见 `docs/art/battle/action-coverage-20261203/README.md`、`source-receipt.json`。使用该记录中的精确源文件与SHA；原工程/Action未覆盖。已否定旧稿仍禁用，不将本轮接入授权倒写为历史视觉批准。Mac本轮验证见记录，未Windows验收、未提交推送。
