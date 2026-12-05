# 关卡编辑器与战场俯角

Mac，Godot 4.7.2 Compatibility，Blender 5.3.0，基于 `1b861de4` 的工作区。上一轮 48×36 对照图只验证了单帧。现在编辑器 F6、从编辑器打开的试玩、营地出征后的正式战斗 都从同一 BattleWorld 创建棋盘。

## 地面与点选

单格的两个轴向步长为 (24, 18) 和 (−24, 18) 原生像素。棋盘 8×8，投影外接矩形 384×288。编辑笔刷、单位脚点和深度排序、移动范围、部署、预告、增援裂缝、地表材质和涉水遮罩共用这个约定。视口按地图外沿、光幕和外围花的位置取景。

`grid_highlight` 默认 0.15，只增加底色自身的亮度。普通模式下，112 条内部共边里测得 43 条有短痕。0.5、0.9、1.0 倍视野中，最长可见痕迹分别占单边的 24%、29%、28%。三次都没有标到棋盘外或伸进格心的像素。部署、瞄准和笔刷的提示独立显示。

## 采集器与石头

采集器三态复用已有 Blender 工程、光照、材质和帧序。在 45° 水平朝向上，48×36 的菱形对应约 48.59° 俯角。重新投影模型脚点得到 (39, 67)。受损状态的管道、玻璃出气点在 80×96 图块内分别为 (47.65, 31.73) 和 (32.57, 63.82)。工作与受损各 24 帧，损毁 1 帧，每帧各配一张从同一镜头渲出的晶体遮罩。

四个石头朝向由原 Stylized Station GLB 重渲。原 64×64 岩石图片的苔面接地点投到新相机后仍舍入为 (32, 51)。采集器和岩石沿自身轮廓保留细黑边。草在建筑下方，前方石头按脚点正常遮挡建筑。

Blender 可通过 `build_states.py -- --render-existing 输出目录` 重渲三态图帧。工作态构建脚本和四方向石头导出脚本也沿用新镜头。原有角色和采集器模型、动作均可继续编辑。

## 人物与攻击动作

战棋在 Godot 中播放像素图集。31 个原始 Blender 工程按当前 `clips.json` 的文件哈希、场景和取帧记录逐项回读。正背两个方向都重新渲染，左右朝向沿用运行时镜像。63 条动作配置共用 58 对正背图集，共 116 张、4,314 帧。另行重渲了精灵地面法杖和行走的 72 帧，并重算每帧宝石位置及配套材质图。

19 个动作针对新视角下的完整武器、翅膀或倒地姿态平移了取景框。新的脚底锚点随取景重新投影，移动与推动沿实际脚点排序。逐张检查每个 80×80 帧都有可见像素，全部外缘留有透明像素。动作采样、帧率、释放帧、循环和共享动作映射与改动前逐项相同。10 张法杖动作图集的特效锚点从新图的紫晶像素重新提取。飞龙的攻击顺序数字位于占格中心上方 21 个原生像素，地精为 17 个，四个朝向均检查过实际身体像素。

[角色正背面动作抽样](poses.png) · [各图集哈希、帧数与脚点](atlas-check.json)

依照当前清单重渲战斗动作可使用 `Blender -b --python art-work/3d/combat-export/bake_combat_sprites.py -- --current`。单个动作可在命令末尾追加单位和动作，例如 `goblin/idle`。更新法杖图集后运行已有 `derive_staff_fx_anchors.py`。


## 编辑器与试玩实测

正式工作区重新导入后，通过原有编辑器按钮进入同窗试玩，点击部署角色，完成部署并播放敌方移动和预告，再返回编辑。在 1280×720 窗口内，编辑与试玩的同一格边都量得横向 43.2、纵向 32.4 个屏幕像素。另从正式工程独立启动 `res://level_editor/level_editor.tscn`，截取当前系统窗口。

[默认关卡的实际窗口](editor-window.png) · [含相邻石头和采集器的编辑画面](level-editor.png) · [局部细节](editor-detail.png) · [部署画面](deployment.png) · [同窗试玩的攻击预告](playtest.png)

最终资源通过下列 21 项 Godot 回归。编辑器测试包含四个角的真实鼠标落笔、64 格点选和部署按钮跨帧按下／松开。视口覆盖 400×240 到 2739×1541，边界与外围花的投影顶点都在窗口内。渲染测试覆盖草与建筑遮挡、普通与燃烧草、六类单位与障碍物的前后关系、采集器三态的晶光和漏气、四朝向的攻击顺序数字、法杖释放、推动和受击。

`board_readability`，`terrain_structure`，`terrain_brush`，`boundary_viewport`，`inline_playtest`，`deployment_opening`，`enemy_intent_visibility`，`battle_turn_hud`，`world_depth`，`crystal_collector`，`collector_health_visibility`，`rock_scene`，`shore_wading`，`water_motion_mask`，`pit_scene`，`ground_crack`，`sand_texture`，`character_action_coverage`，`staff_effects_push`，`attack_interaction`，`camp_opening_movement`。
