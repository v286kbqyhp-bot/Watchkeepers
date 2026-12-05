# 三位守望者的封面故事

![游戏主菜单实拍](menu.png)

三人的脸接近同一尺度。中间的白袍女高出两侧，左边精灵的弓指向地精，右边德鲁伊的飞行方向横过裂口。精灵、白袍女的眼睛参考正式角色模型的近景。[1672 × 941 海报原画](../../../../art-work/2d/ui/watchkeepers-title-silhouettes/story-poster.png) · [640 × 360 实机](menu-640.png)

| 人物 | 镜头里发生的事 |
| --- | --- |
| 红发精灵 | 肩甲的弧线接到山脊。地精逼近水晶采集器，她放出的箭已经出了弦。 |
| 白袍女 | 白色斗篷接成晨光里的小路。石圈中余火未熄，她留下脚印，独自走向远处亮着蓝光的第一台采集器。 |
| 德鲁伊 | 树根从断崖两边垂下。脚下的碎石正在坠落，她已经离开近岸，向对岸伸手。 |

开局的单人小队、守护水晶采集器与首岛后段的断层来自游戏。海报用三个叙事镜头表现这些内容。[游戏设计文档](../../../design/游戏设计文档.md) · [首岛关卡](../../../reviews/first-island/README.md)

## 角色与制作

- 白袍女 **EIRVANNA // The Ivory Frost Oracle** 和德鲁伊 **SYLVERAETH // The Autumn Soulkeeper** 原模型作者为 **6 (@Atahan3D)**，许可为 CC BY 4.0。本次从营地所用的既有角色工程渲染近景，作为海报插画的造型参考。[白袍女来源及许可](../../library/records/eirvanna.md) · [德鲁伊来源及许可](../../../../art-library/sources/3d/characters/sylveraeth/ATTRIBUTION.md) · [白袍女近景](../../../../art-work/2d/ui/watchkeepers-title-silhouettes/eirvanna-bust.png) · [德鲁伊近景](../../../../art-work/2d/ui/watchkeepers-title-silhouettes/druid-model.png)
- 精灵使用 **Scol3D 的 Female Elf Head** 和 **Kaan Tezcan 的 Free Female Fantasy Armor 2** 作头部与银甲参考，均为 CC BY 4.0。供生成工具使用的渲染中已隐藏额外的发型网格，红色短发按设定描述。[头甲来源与许可](../../../../art-work/3d/characters/elf-silver-armor/ATTRIBUTION.md) · [精灵头甲近景](../../../../art-work/2d/ui/watchkeepers-title-silhouettes/elf-head-and-armor.png)
- 海报为本次内置 ImageGen 根据角色近景与作者提供的构图参考重绘的插画，画中小景为美术演绎。主菜单使用游戏已有按钮、字体和交互逻辑。[字体许可](../../../../game/camp/art/fonts/OFL.txt)

## 本地试玩

在仓库根目录运行以下命令。试玩使用独立临时存档，关闭后清理。加上 `-- --capture` 可复现桌面和小窗口实拍。F5 入口仍为营地封面。

```sh
godot --path game --script ../art-work/2d/ui/watchkeepers-title-silhouettes/preview.gd
```

2026-12-05 在 macOS、Godot 4.7.2 Compatibility 核对 1280 × 720、800 × 600、640 × 360 三种窗口。实测覆盖完整海报与按钮位置、营地 HUD、设置与返回、键盘跳过无存档的「继续」、新开营地、续读、覆盖确认及「退出」。

<details>
<summary>本次采用的生成提示词</summary>

```text
Use case: ads-marketing. Design ONE finished wide 16:9 collectible screenprint game cover for 《守望者们》 / WATCHKEEPERS with THREE independently staged miniature stories and natural attractive human faces. Input 1 is the real female elf's face and silver armor (in the game she has a simple RED, chin-length, wavy bob). Input 2 is the exact actual white-robed oracle Eirvanna: preserve her facial likeness, her normal blue eyes with real pupils and clean eyelids, nose proportions, lips, pale long hair and ivory rolled mantle. Input 3 is our actual windblown leaf-haired druid, preserve the curls and pointed leaves and side profile. Input 4 is ONLY a reference for the optical silhouette storytelling / spot ink technique: do not copy film characters, helmets, compositions or any letters from it. NEVER put an object on a face or use an object as an eye. For all three portraits, use naturally drawn human eyes with iris, pupil, eyelid and catchlight. The anatomical face takes priority. No mask, no bridge across eyes, no flaming pupils, no bow-eye, no opaque shades. Faces and costume drawn as an elegant editorial game illustration with sophisticated ink shapes and natural subtle facial planes; use the actual references.
Composition: three DISTINCT standalone bust-shaped illustrations on flat warm uncoated ivory paper. Give each its OWN camera, horizon, shapes and small human action. Preserve a clean uninterrupted cream gutter between neighboring busts at all visible heights, >=3% of canvas width; no linked landscape or shared horizon. Optical head size from crown to chin nearly identical in all three, not three giant central/small side heads. The main white-robed heroine is just 5% higher, centered, standing calm and nearly frontal. The left red elf is set down and left looking toward the center; the right teal druid is set down and right looking inward, mane flows to the right with all tips in frame. Broad shoulders are spaces for illustrated action scenes big enough to see, not busy scenery decoration. Natural costume edges transform into terrain using negative space.
LEFT STORY, carmine twilight: within the elf's shoulder her silver pauldron makes the curved lip of a stony ledge. On it a clearly readable red-haired archer in profile has just fired her bow at a squat, large-eared goblin advancing on a small blue crystal extractor. The small archer, horizontal arrow in flight, and recoil of the goblin are LARGE. Their opposing gestures tell the story even without words. The small extractor has a wooden round base, a glass chamber of blue crystal and an arched brass pipe. Omit generic skyline, show the interception, not an empty bow. Keep the large portrait's eyes completely natural.
CENTER STORY, amber dawn: Eirvanna's ivory mantle forms a high curving trail. Far end of the glowing trail: a small wooden crystal extractor and a single distant watchtower. At the near end a stone-ring fire is dying. ONE lone white-cloaked wayfarer, clearly visible with her BACK TO THE FIRE, walking away from the fire toward that first extractor; her stride and a few prints behind her tell her decision. No other figures in this panel. Warm honey shadow, inked ivory, fine teal eye color of the big NATURAL HUMAN portrait. The architecture remains in the landscape only, well below her chin.
RIGHT STORY, jade woodland: two opposite freshly broken cliff faces and hanging torn roots clearly enclose a large vertical gap. A small LEAF-CLOAKED DRUID in full silhouette is suspended in midair, moving ACROSS the gap toward the opposite bank, her cloak tails behind her, loose stones tumbling into the darkness beneath. Use the flowing outline of the big druid's leaf-hair to echo this crossing. Dramatic diagonal movement, a few branches near the hairline; keep the profile and eye immediately legible as a living person. No birds, no generic figure simply standing by the trees.
Screenprint with crisp silhouettes, reserved paper, deep oxblood, amber, peacock teal, a little very dark ink. Limit hatching to a few edges, each small narrative is bold and prominent at poster thumbnail scale, not lost in fine detail. Compose artwork in upper 77–80% of page. Bottom center on free paper: beautiful confident Chinese display title exactly “守望者们”, underneath small widely tracked “WATCHKEEPERS”. This is the ONLY lettering. No captions under heads, UI, decorative stickers, brands, film credits, watermark, border or mockup. Flat print full bleed, horizontal 16:9.
```

</details>
