# 精灵悬浮动作审阅包 · 2026-12-02

打开 `elf-flight-actions-review.blend`。右上方 Scene 下拉框切换动作，空格暂停／继续。

| 场景编号 | 动作 | 帧范围（30 fps） | 审核状态 |
|---|---|---|---|
| 01 | 放松悬浮待机 | 0–74 | 作者已通过 |
| 02 | 前倾飞行移动（原地循环） | 0–74 | 作者已通过 |
| 03 | 悬浮挥剑 | 0–99 | 作者已通过（2026-12-02） |
| 04 | 悬浮拉弓／放箭 | 0–144 | 作者已通过（2026-12-02） |
| 05 | 悬浮法杖施法／回弹 | 0–202 | 作者已通过（2026-12-02） |
| 06 | 悬浮受击 | 0–172 | 作者已通过（2026-12-02） |
| 07 | 失去悬浮并向后倒地 | 0–96 | 作者已通过（2026-12-02） |

作者“可以然后加入其他动作”确认了新待机、移动姿势，并授权延伸到其他动作；不代表本轮五项自动通过。派生动作沿用已经选择的上身表演和武器，只把腿部改为已通过的自然下垂、微弯膝和脚尖向下。保留原来脸型、骨长、网格基础形状、UV 和权重。武器同步原手部关系；箭离弦后仍按原轨迹飞行。倒地前 24 帧渐变回原动作，之后保留原版倒地；同段烘焙衣摆同步位移以避免腰部分离。

## 检查记录

工程 SHA-256：`79b59bacaa7fa2aca63d2c30a0c9ca3c24b664ecaa233d1e048de435caac76d6`。来源与哈希见 `manifest.json`，保存后的几何和纹理回读见 `package-verification.json`。已连接材质贴图无缺失；继承的 12 个未连接旧贴图节点引用缺文件，不参与实际材质输出。

五项动作均完成逐帧数值检查：骨长误差最大约 0.0000041 m；脸相对头骨、武器相对手的差异小于 0.0000006 m。倒地从第 24 帧起与原版几何最大差异约 0.00000054 m。详细报告在 `../elf-silver-armor/relaxed-air-*-verification.json`。

六方向材质关键帧与全帧结构图在 `art-work/2d/characters/elf-silver-armor/relaxed-air-*-review/`。已目视检查各方向关键姿势和挥剑、离弦、回弹、受击、坠落衔接的连续片段，未发现明显脸部变形、腿部反折或衣甲结构塌陷；不等于保证所有细小穿插为零。Workbench 连续图中头发偏白是该预览模式未呈现原红发 shader；材质图和 Blender 中保留实际红发。

本轮已在原生 Blender 5.3.0 打开上述哈希的工程，依次播放 03、04、05、06、07、01、02，最后返回 03 挥剑继续播放。记录与截图为 `elf-flight-actions-review-native-playback.json`、`elf-flight-actions-review-window-*.png`。材质预览实际帧率低于时间轴 30 fps，采用 Frame Drop；启动及场景切换存在预热，不宣称实时 30 fps。

## 复现与来源

动作构建：`../elf-silver-armor/build_relaxed_air_actions.py -- sword|bow|staff|hit|fall`；检查：同目录 `check_relaxed_air_actions.py`。合包：`../review-tools/package_elf_flight.py`；回读：`../review-tools/check_player_package.py -- review-20261202-elf-flight`。脚本通过 Blender Python 执行，后台时使用 `--python-exit-code 1`。

沿用现有角色、衣甲、头发和动作库，来源署名见 [ATTRIBUTION](../elf-silver-armor/ATTRIBUTION.md)。Codex 按作者授权适配姿势、编写构建与验证脚本；没有新增模型或贴图。原通过的源工程保留。本包是 Blender 审阅稿，尚未像素导出、接入 Godot、Windows 实测或提交推送。

## 2026-12-02 本轮确认

作者回复“可以还有什么没做？”，确认 03–07 五项悬浮动作通过。此条覆盖上文制作阶段的待审核状态；不扩大为其他角色或游戏接入、发布授权。记录见 `approval.json`。


## 2026-12-03 游戏接入更新

作者要求把已有动作接入游戏，本轮像素图集与运行接入记录见 `docs/art/battle/action-coverage-20261203/README.md`、`source-receipt.json`。使用该记录中的精确源文件与SHA；原工程/Action未覆盖。已否定旧稿仍禁用，不将本轮接入授权倒写为历史视觉批准。Mac本轮验证见记录，未Windows验收、未提交推送。
