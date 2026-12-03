# 营地三渲二 3D 候选素材核对记录 · 2026-11-30

本轮针对**开放式无围栏营地**（商店、铁匠铺、补给/搜刮小队、中央备战区、外围自然与前景斜向单峰）整理免费商用现成 3D 候选，用于 Blender 三渲二统一打光前的外观挑选。**当前均为入库候选，尚未由作者选定外观，未接入 `game/`。**

预览联系表：[camp-candidates-contact-sheet-20261130.png](../../camp/camp-candidates-contact-sheet-20261130.png)

---

## 1. Bruno Simon `folio-2025` 铁砧与砂轮组（MIT）

- 素材 ID：`bruno-folio-2025-anvil`
- 作者 / 来源：Bruno Simon · `folio-2025`（取自作者本地 RSM 仓库 `/Users/a488/Documents/ChatGPT/RSM/references/upstream/folio-2025/`）
- 许可证：**MIT License**（Copyright (c) 2025 Bruno Simon）；允许免费商用、修改与再分发，须保留版权与 MIT 许可声明。原许可证已保存至 `art-library/sources/3d/environments/bruno-folio-2025-anvil/LICENSE.md`。
- 提取内容：从 `static/areas/areas.glb` 干净提取 `refAnvilPhysicalDynamic`（含铁砧 `Cube.094`、锤子 `refHammer`、烧红刀刃 `refBlade`）与 `grinderPhysicalDynamic`（含砂轮架 `Cube.073`、旋转砂轮 `Cylinder.031`），同时保存配套调色板 `palette.png`。
- 动画与材质参考：锤子敲击公式 `rotation.x = pow(1 - abs(sin(time)), 5) - 1`，刀刃自发光色 `#ff8641` → `#ff3e00`（来源 `ProjectsArea.js`）。
- 排除项：`ProjectsArea.js` 引用的外部打铁 `.mp3` 音效未提取、不复用。
- 本地路径：`art-library/sources/3d/environments/bruno-folio-2025-anvil/bruno_anvil_grinder.glb` 与 `.blend`。

## 2. KayKit — Medieval Hexagon Pack 1.0（CC0）

- 素材 ID：`kaykit-medieval-hexagon-1.0`
- 作者 / 来源：Kay Lousberg · https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0
- 核对日期：2026-11-30
- 许可证：**CC0 1.0 Universal**（已读取包内 `addons/kaykit_medieval_hexagon_pack/LICENSE.txt` 确认）。
- 原包文件：`art-library/sources/3d/environments/kaykit-medieval-hexagon-1.0/KayKit-Medieval-Hexagon-Pack-1.0.zip`（ZIP CRC 校验通过，1035 条目，221 件 glTF）。
- SHA-256：`abe5b0c00456ab66a82883a6b16e860c419d822db5597596efccb09e57820c42`
- 可取候选：`building_blacksmith_red`（带烟囱/炉体的铁匠建筑）、`building_market_red`（集市商摊）、`tent`（营地帐篷）、`tree_single_A/B`（外围树木）、`mountain_A/B`、`rock_single_A`、`crate_open`、`building_well_red`。

## 3. KayKit — Dungeon Remastered 1.0（CC0）

- 素材 ID：`kaykit-dungeon-remastered-1.0`
- 作者 / 来源：Kay Lousberg · https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0
- 核对日期：2026-11-30
- 许可证：**CC0 1.0 Universal**（已读取包内 `addons/kaykit_dungeon_remastered/Assets/LICENSE.txt` 确认）。
- 原包文件：`art-library/sources/3d/environments/kaykit-dungeon-remastered-1.0/KayKit-Dungeon-Remastered-1.0.zip`（ZIP CRC 校验通过，629 条目，203 件 glTF/GLB）。
- SHA-256：`8e92aa460f5be4252dff0cf030f92846ab74b875ce4756076ecce75b5d0c9bee`
- 可取候选：`table_long_decorated_A`（带桌布与物件的备战桌）、`torch_lit`（火把）、`crates_stacked`（堆叠补给箱）、`chest_gold`（回收宝箱）、`pillar_decorated`（结界柱底座候选）。

## 4. Poly Haven — Stone Fire Pit & Namaqualand Cliff 01（CC0）

- 素材 ID：`polyhaven-stone-fire-pit`、`polyhaven-namaqualand-cliff-01`
- 来源：https://polyhaven.com/a/stone_fire_pit 、https://polyhaven.com/a/namaqualand_cliff_01
- 核对日期：2026-11-30
- 许可证：**CC0 1.0 Universal**（Poly Haven 全站 CC0，已保存 `LICENSE.txt`）。
- 可取候选：`stone_fire_pit_1k.gltf`（中央篝火石坑）、`namaqualand_cliff_01_1k.gltf`（前景斜向悬崖单峰候选）。
- 视觉差异提醒：Poly Haven 模型偏写实扫描材质，需在 Blender 像素化与降色阶后对照低模风格是否融洽。

## 5. 本仓库既有 CC0 资产复用

- `quaternius-fantasy-props-standard`（CC0 1.0）：已提取 `Stall_Empty`（商摊）、`Stall_Cart_Empty`（带轮商车/小推车）、`WeaponStand`、`Table_Large`、`Crate_Wooden`、`Cauldron`、`Workbench` 至 `camp-candidates-glTF/`。
- `stylized-station-rock`（本地已有岩石 `rock.glb`）与 `quartz_02`（本地已有水晶模型，可作结界水晶柱候选）。

## 待补项

- **四轮中世纪补给马车（Wagon）**：本批已提取 Quaternius 的 `Stall_Cart_Empty`（两轮棚车）；若需要更大的四轮货车/马车，可从 Quaternius `Medieval Village Pack`（官网 Google Drive CC0 包）补充提取。
