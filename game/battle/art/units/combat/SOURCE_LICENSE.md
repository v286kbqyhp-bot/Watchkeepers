# 已有角色动作的战场导出

## 2026-12-02 白袍女接入

- EIRVANNA // The Ivory Frost Oracle — 6 (@Atahan3D)，[原始页面](https://sketchfab.com/3d-models/eirvanna-the-ivory-frost-oracle-8956fbef43bf4db9a9cae95987bab55b)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。原来源标记 Generated with AI，保留原标记与作者署名。
- 按作者本轮“白袍女也加入了，把它加入吧”接入已有工程。主体、头发、白袍、绑定和原始动画不修改；源为 `eirvanna-actions-volume-fixed-review.blend`（SHA256 `3bd1cc51f54b225379562cb223f7f272fc098e4c39cd8619eccd3d3ba3a3a09a`）及 `eirvanna-hit-review.blend`（`9edf778f2fdc84ddd18aa49c11c259d1e2249af5c20704a9d71b08d0a15bac91`）。不使用已否定的塌瘪裙摆版本。
- 复用既有 Quaternius CC0 行走/受击/倒地重定向及已有德鲁伊悬浮武器动画。武器、Kevin弓箭等继承下面各项原许可，不统一改为CC BY或项目代码许可。完整模型原包许可见 `art-library/sources/3d/characters/eirvanna/ATTRIBUTION.md`。
- 派生处理为原2:1战场相机、80像素图集、双视角加镜像，保留源材质/灯光/色彩管理和动作范围；命中沿用原悬浮武器第95帧。空中移动复用原悬浮循环，位置由统一棋盘路径驱动，不烘焙审阅场景的横向演示位移。
- 作者随后要求去黑边：当前战斗角色图集移除旧导出器专用颜色RGB(26,20,36)的人工描边，保留模型本身的暗部。导出链也停止补该描边，避免重新导出恢复；正常贴图与材质数据不作全局去暗处理。验证与接入状态见 `docs/art/battle/eirvanna-integration/README.md`。未提交、推送或发布。

2026-12-01，按作者“把已有受击、角色与地精动作加进战斗”的要求接入。没有新建、生成模型、骨骼或原始动作。`clips.json` 记录每个动作的源工程路径、SHA-256、源帧、场景与采样率。导出脚本在 `art-work/3d/combat-export/bake_combat_sprites.py`，源工程不覆盖。

- 地精：GOBLIN，rafa durand (@rafadurand)，https://sketchfab.com/3d-models/goblin-0dba67db8d59445a99ec4891f179cdeb ，CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ 。使用既有已确认绑定、剑击、受击和倒地工程，导出双视角像素图集。完整下载与许可记录：`docs/art/library/records/rafa-durand-goblin.md`。
- 德鲁伊：SYLVERAETH // The Autumn Soulkeeper，6 (@Atahan3D)，https://sketchfab.com/3d-models/sylveraeth-the-autumn-soulkeeper-a5c21d098a46468381c8218df3e18ca8 ，CC BY 4.0。原来源标记 Generated with AI，按实际来源保留声明。使用已确认悬浮三武器攻击、受击与坠落工程，不采用后来未通过的地面站姿。完整记录：`docs/art/library/records/sylveraeth.md`。
- 人体动作：Quaternius Universal Animation Library 1 Standard，https://quaternius.itch.io/universal-animation-library ，CC0。复用已有重定向，不新增动作。包内许可位于 `art-library/sources/3d/animations/quaternius-ual1-standard/`，核对见 `docs/art/library/records/quaternius-animation-originals-20261129.md`。
- 精灵射箭：Kevin Iglesias — Human Archer Animations FREE，作者专有商业项目许可，https://www.keviniglesias.com/#license 。并非 CC0；不允许独立素材再分发。使用既有精灵射箭工程中的动作、弓、箭。许可正文及记录保留于 `art-library/sources/3d/animations/kevin-human-archer-free/` 与 `docs/art/library/records/kevin-human-archer-free.md`。
- 精灵身体、衣甲、红发、剑以及德鲁伊悬浮武器均沿用已确认工程的原资源；继承各源工程和素材记录的 Fab / CGTrader 等许可，不统一改为代码许可。精灵来源详情见 `docs/art/characters/elf-silver-armor-20261129.md`、`art-work/3d/characters/elf-silver-armor/README.md`、`docs/art/library/CREDITS.md`。原包缺少的 Bag_Roughness / Cloth_Opacity 通道保持工程既有标量默认值，未伪造替代贴图，未宣称补齐。

本轮派生修改：使用原战场 80×80、2:1 投影相机与像素转换；保留动作时间，双视角水平镜像覆盖四朝向，排除源工程明确标注的 QA 地面。地精与德鲁伊保留源光照和 AgX 色彩管理，精灵沿用原战场烘焙参数。游戏像素导出与运行接入不自动代表公开分发全部源素材的权限，未提交／推送／发布。

2026-12-01 基础地精行走接入：复用 `art-work/3d/characters/rafa-durand-goblin/goblin-walk-review.blend`，SHA-256 `3369ce200ec1c0c7ddb6d6f14a98ddfca50f054f3485d70861875c99affd07ff`；Action 为 `Goblin Walk - fitted sword carry loop`，源工程30 fps、0～39帧。每3帧采样，14帧图集按10.5 fps循环，保持原动作时长。源模型、绑定、动作和材质均未修改，继承上述地精与动作来源许可。已在独立 Blender 窗口打开本轮同一源工程、材质视图播放，并核对游戏四朝向。接入检查稿待作者视觉审阅，不将既有内部动作检查当作作者最终认可。记录见 `docs/art/battle/basic-goblin/`。


## 2026-12-03 动作补接与飞行龙

新增25段来自已有角色源工程的像素图集；精灵悬浮使用已通过relaxed包，德鲁伊使用各项最新approval对应源文件，地精待机和第二受击共用原素材/Quaternius许可。无源模型、绑定或Action修改；来源和SHA见clips.json及art-work/3d/combat-export/action-update-20261203.json。

European Dragon — Regina Cachoa，[原始页面](https://sketchfab.com/3d-models/european-dragon-82f393a2e6c048ad80c171ce3b3a7b87)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。本轮复用已通过的dragon-rising-roar-low-memory-review.blend，保留原Fly与已适配的抬升咆哮、1K贴图。转换为80像素双视角图集并去掉额外黑描边，保留源Workbench纹理/光照，重设战场投影与取景，原文件不覆盖。原包/许可见art-library/sources/3d/characters/regina-european-dragon/SOURCE.json。代码与导出由AI辅助，不新增AI生成美术。
# 2026-12-03 白袍女剑动作更新

仅替换 eirvanna/sword 与 eirvanna/air_sword 四张图集，复用已获作者通过的 `eirvanna-ground-sword-downslash-lightweight-review.blend` 与 `eirvanna-air-sword-downslash-lightweight-review.blend`。原角色／武器来源和许可不变。源SHA256与30fps、0～179帧、87帧命中记录见 `docs/art/battle/lethal-push-white-sword-20261203/source-receipt.json`；AI辅助导出及事件接入，无新增美术、模型或原始Action。

## 2026-12-04 飞龙后仰与倒地

Regina Cachoa 的 European Dragon，沿用原网格、权重、纹理和 Fly，倒地亦复用 Idle Sit。作者选定已有 `dragon-hit-low-memory-review.blend` 和 `dragon-death-low-memory-review.blend`。AI 辅助在原骨架上适配的两段动作按 12 帧/秒转为四张 80 像素正背图集，镜像显示四向，保留源 Workbench 光照。来源哈希和命中姿势见导出配置及战斗实测。[素材原页](https://sketchfab.com/3d-models/european-dragon-82f393a2e6c048ad80c171ce3b3a7b87) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
