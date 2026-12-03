# 武器锻造界面 3D 运行时资产来源与许可声明

本目录包含锻造界面像素化 3D 视口所使用的既有仓库模型副本，均未新建或修改原始三维网格、骨骼与 UV；转换脚本与 SHA-256 清单位于 `art-work/3d/forge/prepare_forge_models.py` 与 `forge_models_manifest.json`。

1. **`models/bruno_anvil_grinder.glb`**
   - 来源：Bruno Simon · `folio-2025`（`art-library/sources/3d/environments/bruno-folio-2025-anvil/`）
   - 许可证：**MIT License**（完整版权与许可保留于同目录 `LICENSE_bruno_anvil_MIT.md`）
   - 使用部件：`refAnvilPhysicalDynamic`（铁砧 `Cube.094`、锤子 `refHammer`、烧红刀刃 `refBlade`）与敲击动画曲线，不含外部音效。

2. **`models/building_blacksmith_red.gltf` / `.bin` / `hexagons_medieval.png`**
   - 来源：Kay Lousberg · KayKit Medieval Hexagon Pack 1.0（`art-library/sources/3d/environments/kaykit-medieval-hexagon-1.0/`）
   - 许可证：**CC0 1.0 Universal**（保留于同目录 `LICENSE_kaykit_CC0.txt`）
   - 修改：仅修正相对贴图路径以供 Godot 直接导入，网格与贴图未改动。

3. **`models/weapon_sword.glb`、`weapon_bow.glb`、`weapon_hammer.glb`、`weapon_staff.glb`**
   - 来源：仓库既有武器原件（`art-library/sources/3d/weapons/` 下的 `sword_claymore_01`、`bow_wood_01`、`hammer_02`，以及 `art-work/3d/weapons/root-crystal-staff/staff.glb`）
   - 许可证：沿用各原件既有 Fab Standard License（参见 `docs/art/library/CREDITS.md` 与 `docs/art/weapons/assets.json`，仅供本项目运行，不重标为代码许可，亦不作为独立素材公开分发）
   - 修改：仅将内嵌 2K 贴图等比降采样至 512px 以适配像素视口，原始网格与 UV 未修改。

4. **符文外观与火焰贴图**
   - 符文直接实例化 `res://runes/types/rune_*.tscn`（Paul Wortmann CC0 石形 + Emcee Flesher CC0 刻印）。
   - 炉火点缀复用 `res://camp/art/props/campfire_sheet.png`（ArlanTR CC0）。
