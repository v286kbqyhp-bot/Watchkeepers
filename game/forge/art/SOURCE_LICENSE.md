# 锻造炉美术来源

正式场景从本目录读取工坊道具、书页和武器像素画，符石读取同一套商店模型的正面取帧。地面、炉火、像素光照着色器和字体直接引用项目内的共有资源。下表按本版画面中的实际用处分列。

| 在锻造炉中的用途 | 原件、修改与许可 |
| --- | --- |
| 锻造手册的封皮、书页和控件 | 作者指定纸页位置、像素风格和营地配色后，为本项目在 Pixelorama 1.2.4 中绘制。单封皮、散纸、页签及面纸分成六层。控件另有四层原稿，保存纹理外沿、材质、导航与键盘焦点。返回、钱包与选框采用相同的四角轮廓。AI 辅助编写绘制与导出脚本。[可编辑工程与绘制说明](../../../art-work/2d/forge/folio/README.md) · [原件与导出校验](../../../art-work/2d/forge/folio/workbook-readback.json) |
| 墙面和拱形炉膛 | Quaternius · Medieval Village MegaKit Standard。复用现有烘焙底色、法线，调整拼放和受光。[包内 CC0 1.0](../../../art-library/sources/3d/environments/quaternius-medieval-village-standard/License_Standard.txt) |
| 带木墩的铁砧、磨刀石和桶 | Quaternius · Fantasy Props MegaKit Standard。复用现有道具 PNG 及法线。[包内 CC0 1.0](../../../art-library/sources/3d/environments/quaternius-fantasy-props-standard/License_Standard.txt) |
| 锻锤和烧红剑坯 | Bruno Simon · folio-2025。从仓库既有模型的 `refHammer`、`refBlade` 烘焙的 `Forge_Hammer.png`、`Hot_Blade.png`。本场景用 2D 变换播放三次敲击。[完整 MIT 许可](LICENSE_bruno_anvil_MIT.md) |
| 早期版的武器模型与烘焙图 | 原件为 Quixel Megascans 的 `sword_claymore_01`、`bow_wood_01`、`hammer_02` 和既有根晶法杖工程，Fab 素材沿用原许可。[武器来源与许可](../../../docs/art/weapons/assets.json) · [锻造模型清单](../../../art-work/3d/forge/forge_models_manifest.json) · [法杖来源](../../../art-work/3d/weapons/root-crystal-staff/sources.json) |
| 纸上四把武器、武器签、属性与初版货币 | 作者要求按手稿重绘。AI 辅助在 Pixelorama 原生像素图层制作。大图、页签、功能图标和单像素外轮廓分层。弓与锤柄用胡桃棕，铁面取中性灰。旧原稿的 16 × 16 货币格保留方孔铜币和晶砂。2026-12-04 起钱包和报价使用共享货币图标。[可编辑武器图集](../../../art-work/2d/forge/folio/forge-illustrations.pxo) · [现用货币来源](../../art/currency/SOURCE.md) |
| 移动属性与移动强化图标 | 共用战场的 16 × 16 棕色短靴。图集的移动格取同一张原图。[短靴图标](../../battle/art/ui/field/movement-boot.png) · [来源与许可](../../../docs/art/battle/field-hud-20261205/README.md) |
| 五种正面符石 | 石形来自 Paul Wortmann 的 Runes 3D（rune_6），刻印来自 Emcee Flesher 的 Tiny Magic Glyphs，两者均为 CC0 1.0。五枚复用商店的晶面、配色、双灯及显示材质，AI 辅助编写正交取帧脚本。原包的作者说明与引用来源保存在 credits.txt。[石形与许可记录](../../../docs/art/library/records/rune-gem-study.md) · [原包署名](../../../art-library/sources/3d/runes/runes-3d/runes_3D/credits.txt) · [五枚刻印](../../../docs/art/runes/catalog/README.md) · [正面取帧](../../../art-work/2d/forge/bake_rune_icons.gd) |
| 2D 道具受光 | 炉膛与铁砧复用项目已有的 [surface.gdshader](../../shop/background_review/surface.gdshader)，读取对应像素图和法线。 |
| 炉房镜头与 UI 用色 | 炉房复用项目营地镜头，面板沿用营地色板。《夜勤人》的锻造实机截图用于观察物件与配方的明暗分区，著作权归原权利方。[营地色板](../../camp/camp_palette.gd) · [营地镜头](../../camp/camp_morning_lens.tres) · [参考截图](https://interfaceingame.com/screenshots/moonlighter-forge/) |
| 炉火、石圈、地面与字体 | 炉火使用 `game/camp/camp_organic_fire.gdshader`。营地石圈和前缘遮挡来自 Poly Haven 的 Stone Fire Pit（CC0 1.0）。地面复用战场的 `game/battle/art/terrain/ground/stone.png`。方舟像素 12px 来自 TakWolf 及贡献者。[营地素材记录](../../camp/art/SOURCE_LICENSE.md) · [字体 OFL](../../camp/art/fonts/OFL.txt) |

早期实时 3D 审阅版的 KayKit Medieval Hexagon Pack 1.0 由 Kay Lousberg 制作，建筑源文件仍随原许可存档。本版使用上表的拱形炉膛。现有道具与武器的烘焙参数记录于原导出脚本。[KayKit CC0 许可](LICENSE_kaykit_CC0.txt) · [原导出参数](../../../art-work/3d/forge/export_forge_2d.gd)
