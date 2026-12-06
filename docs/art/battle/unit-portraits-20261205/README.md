# 战斗图鉴单位头像

六张透明 PNG 各为 80 × 80 像素。上排依次是白袍女、精灵、德鲁伊，下排是持剑地精、持弓地精、飞龙。联系表用最近邻放大三倍。

![六种单位的脸部与肩部近景](contact-sheet.png)

| PNG | 已接入战斗的源场景 | 源帧 | 源工程 SHA-256 前 12 位 |
| --- | --- | ---: | --- |
| eirvanna.png | 01 White robe - Ground breathing | 0 | 3bd1cc51f54b |
| elf.png | Elf - Idle review | 0 | f100526f6f62 |
| druid.png | Druid - Ground standing idle | 0 | 66cfda42035b |
| goblin.png | Goblin - Sword idle review | 0 | 7ed8bb9c6147 |
| goblin_archer.png | Goblin - Archery shoulder revision | 135 | 09feb8057bce |
| dragon.png | 01 Dragon - Fly | 1 | eaef9b45a4b1 |

脚本从战斗清单核对工程相对路径、完整 SHA-256、场景和源帧。持弓地精选取射箭收弓帧，其余五种取待机首帧。相机框取脸和肩部，复用战斗图集的 160 像素渲染、2×2 采样、色阶及透明遮罩。飞龙使用原 Workbench 贴图与灯光，照相曝光增加 0.75 EV，以便在 80 像素下读出暗色脸部、齿列和颈部。[单位头像目录](../../../../game/battle/art/units/portraits/) · [战斗清单](../../../../game/battle/art/units/combat/clips.json) · [像素化函数](../../../../art-work/3d/characters/elf-silver-armor/bake_battle_sprite.py)

白袍女与德鲁伊源自 6 (@Atahan3D)，原模型保留 AI 来源声明。地精源自 rafa durand，弓沿用 Kevin Iglesias 的原工程部件。飞龙源自 Regina Cachoa。精灵使用 Scol3D 的头部、Kaan Tezcan 的银甲及既有红发。此次派生工作为相机取景与像素渲染，脚本由 Codex 辅助编写。[战斗素材来源与许可](../../../../game/battle/art/units/combat/SOURCE_LICENSE.md) · [精灵分件署名](../../../../art-work/3d/characters/elf-silver-armor/ATTRIBUTION.md) · [项目素材署名](../../library/CREDITS.md)

## 第二关援军的半身像

凯尔与布兰取自表中各自的待机第 0 帧。用同一个导出脚本加 `-- --dialogue`，会从原 Blender 场景重新取景，按各自腰线裁切，输出至 `game/battle/art/units/dialogue/`。两张立绘分别面向场内，游戏按眼睛在原图的位置，将她们放在屏幕中轴的两边。[凯尔](../../../../game/battle/art/units/dialogue/elf.png) · [布兰](../../../../game/battle/art/units/dialogue/druid.png)

底部对白栏的布局参考《ATRI》的实机画面。姓名随说话者换边，正文保持左对齐。角色音节沿用序章已配给 elf 和 druid 的音库。[参考画面](https://www.4gamer.net/games/607/G060771/screenshot.html?num=003) · [音色来源](../../../../game/title/art/prologue/SOURCES.md)

## 持弓地精为什么显得歪

左图为旧头像。它取自持弓待机第 0 帧，这段动作继承剑地精偏身、低头的原姿势。原镜头又从持弓侧的低处拍摄，画面中头骨轴线偏离竖直 19.6°，两肩连线偏离水平 25.7°。右图来自正式射箭工程第 135 帧，角色已收弓。新镜头能同时看到双眼、双肩和右侧的弓，两组投影角分别为 2.7° 和 0.6°。两次测量均取拟合骨架的 Head 头尾及左右 upperarm 起点，按各自无横滚的正交相机投影。[持弓待机来源](../../../../art-work/3d/characters/rafa-durand-goblin/archery/archer-idle-receipt.json)

复测旧版时，从角色指向相机的世界方向取 `(0.39, -1, -0.44)`，焦点取 `(-0.05, -0.15, 1.30)`，正交画幅宽 0.53。新版参数保存在导出的 `FRAMING["goblin_archer"]`。两帧在三维空间中的头骨轴线分别偏离竖直 27.8° 和 3.6°。[导出脚本](../../../../art-work/3d/combat-export/bake_unit_portraits.py)

![持弓地精头像修正前后，左为原待机，右为收弓](archer-before-after.png)

战场使用 48.59° 俯视相机。逐帧核对了正、背待机各 18 帧以及正、背射箭各 49 帧。待机背视角能看出原本的侧倾，骨盆至头骨根部的躯干轴在画面上偏离竖直约 21° 至 23°。射箭时，斜举的弓臂、躯干和收弓动作也随视角改变轮廓。Godot 战斗播放按方向取正／背图集、左右镜像和脚底偏移。[正式图集抽帧](archer-battle-atlases.png) · [动作帧播放](../../../../game/battle/presentation/animated_battle_unit.gd) · [方向镜像](../../../../game/battle/presentation/elf_staff_unit.gd)

## 复现与核对

在仓库根目录使用 Blender 5.3.0 和 Godot 4.7.2。

```sh
blender --factory-startup --background --python-exit-code 1 \
  --python art-work/3d/combat-export/bake_unit_portraits.py -- \
  --sheet docs/art/battle/unit-portraits-20261205/contact-sheet.png
godot --headless --editor --path game --import
```

Mac 上逐张检查了联系表，再通过 Godot 的 ResourceLoader 加载全部六个 PNG。导入纹理均为 80 × 80，含全透明背景及全不透明的角色像素。独立重新启动 Blender 导出后，六张 PNG 及联系表逐字节一致。图鉴在游戏界面中的显示尺寸和交互另由图鉴组件验证。
