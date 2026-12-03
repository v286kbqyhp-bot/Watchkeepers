# 白袍女接入与人工黑边移除（2026-12-02）

作者要求把新加入的白袍女接入游戏，并随后指出人物反复带黑边。本轮复用现成EIRVANNA工程与既有图标放置流程，不修改原模型、绑定、衣料或原始动作，不新增技能。

## 角色与来源

- 模板ID `eirvanna`，名称“白袍女”；玩家默认3生命、3格移动、每次重置1次移动，陆地，默认法杖/1攻击力。可在右侧实例属性更换武器与单位类型，保存、重载和同窗口试玩使用同一模板。
- 地面：呼吸待机、步行、法杖/剑/弓、受击、倒地。空中：悬浮待机/移动、三武器、受击、失去悬浮倒地。空中移动复用悬浮循环，路径平移交给原控制器，不导出原审阅场景的往返演示位移。默认不是空中，不新增天空纹章装备规则。
- 攻击沿用现有武器轨迹，第95源帧附近释放命中，规则共用BattleCombat；没有已确认的战锤动作，沿用已有规则即时结算限制，不冒充新动作。
- 来源为 `eirvanna-actions-volume-fixed-review.blend`，SHA256 `3bd1cc51f54b225379562cb223f7f272fc098e4c39cd8619eccd3d3ba3a3a09a`；受击来源 `eirvanna-hit-review.blend`，SHA256 `9edf778f2fdc84ddd18aa49c11c259d1e2249af5c20704a9d71b08d0a15bac91`。不采用已否定的塌瘪裙摆版本。`source-receipt.json` 记录源文件，`clips.json` 记录逐动作场景、帧号、时点与哈希。
- 正式图集沿用2:1相机、80×80原生像素、双视角加水平镜像，保留源灯光、材质、色彩管理；落点虚影使用静止帧。源模型缺少可单独使用的裙下腿脚，本轮未制作或补造腿脚。
- 原模型作者6 (@Atahan3D)，CC BY4.0，来源Generated with AI标记保留；既有Quaternius/武器/弓箭分别沿用原许可。详见 `game/battle/art/units/combat/SOURCE_LICENSE.md` 和 `docs/art/library/CREDITS.md`。

## 黑边原因与处理范围

旧 `bake_battle_sprite.py` 会在主体外侧扩一圈专用RGB(26,20,36)像素。战场Shader虽默认隐藏该颜色，图集本身及不经该Shader的UI图标仍带黑边，新角色复用导出器也会再次生成。此前只改Shader没有消除来源。

现在两条导出函数停止补黑边，战斗导出器仅保存原body_mask覆盖范围；现有combat角色图集和elf_staff的albedo图集仅移除专用描边色。保留模型本身的暗部、阴影、法线、数据贴图和3D源工程。主体颜色按1/14量化，专用描边三通道不属于该调色板，处理不按亮度泛化删除黑色。

`remove_baked_outlines.py` 是本轮单次清理脚本，`outline-removal.json` 记录删除数；`verify_outline_pixels.py` 只读检查所有当前角色图集，拒绝残余描边与空白图集。去掉人工描边不意味着模型所有暗色边缘都会消失，正常材质暗部保留。

## 验证入口与边界

Mac / Godot4.7.2 Compatibility / Blender5.3.0，基于1c822b9f未提交工作区。无Windows验收、无提交推送。

- `godot --path game --script ../tests/battle/eirvanna_integration_test.gd`：真实GUI图标放置，四向地面/悬浮显示、各武器释放时点、受击/倒地、静止虚影、入水、真实弓箭伤害推动、存档/重载/试玩。本轮 `Eirvanna integration failures=0`，逐状态截图在本目录。
- `unit_palette_editor_test.gd`、`gm_editor_test.gd`、`static_move_ghost_test.gd`、`combat_resolution_test.gd`：本轮均0失败。
- `art-work/3d/combat-export/verify_outline_pixels.py`：专用描边色检查；本轮全量60张图集，`Character outline failures=0`；逐文件结果见 `outline-verification.json`。

本次是已有资产的接入审阅，不把历史数值检查或脚本通过当作作者对最终像素外观的确认。已目视核对本轮Godot四向地面/悬浮待机与移动、三武器释放、受击和倒地截图；主体与头顶锚点可见，人工轮廓移除，保留衣料原阴影。未修改源绑定和动作，因此不把本轮接入检查称为重新完成角色形变制作验收。

## 原生 Blender 交接

已另开原生Blender实例，打开本轮实际volume-fixed工程与hit-review工程，材质视图连续播放12个主场景和2个受击场景；`native-playback.json` 记录98个播放采样、场景、帧号、范围、帧率和源文件哈希，`native-*.png` 为原生窗口截图。为显示材质，当前未保存会话切到Cycles材质预览，未改写源文件；播放后再次验证两个文件SHA256不变。

最终停留 `art-work/3d/characters/eirvanna/eirvanna-actions-volume-fixed-review.blend` 的 `01 White robe - Ground breathing` 场景并保持播放，30fps、0～89帧，既有Action `EIRVANNA - 3 second breathing`（来源 `build_static_actions.py`）。`native-handoff.png` 是当前交接画面。可在场景列表切换其余动作；受击在独立hit-review工程。本轮为游戏接入审阅，尚待作者对最终像素外观确认；不把原生播放成功等同于所有动作获得人工认可。

