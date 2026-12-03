# 横版 2D 像素营地场景第三方素材许可声明

营地地面的草叶与战场共用。**Grass assets by Dylearn**，原草叶图集按 CC BY 4.0 授权。营地按原图块取样，显示时调整尺寸、颜色和风动。使用的云噪声资源来自同一插件。随包保留原插件的 MIT 与 CC BY 4.0 声明。[项目与作者](https://github.com/mlaass/dynamic-2d-grass) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) · [完整许可](../../addons/dynamic_2d_grass/LICENSE.txt)

本目录（`game/camp/art/`）存放横版 2D 像素营地审阅场景使用的免费可商用现成素材及其原始许可证副本：

1. **Free Pixel Art Forest** — 作者：**edermunizz**
   - 原始页面：https://edermunizz.itch.io/free-pixel-art-forest
   - 许可：作者免费商用许可（允许个人与商业游戏使用及修改，须署名 `edermunizz`，禁止将原素材或修改版作为独立美术资产包再分发或用于 NFT/加密货币项目；完整原文见 `forest_layers/LICENSE_edermunizz.txt`）。
   - 使用原分层森林背景。营地另从原图导出 `forest_layers/Layer_0004_Lights_soft.png`、`forest_layers/Layer_0007_Lights_soft.png`，柔化透明边缘后作为昼夜光束遮罩。衍生图沿用同一作者与许可。

2. **Campfire pixel art animated** — 作者：**ArlanTR**
   - 原始页面：https://opengameart.org/content/campfire-pixel-art-animated
   - 许可：[CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)
   - 使用文件：`props/campfire_sheet.png`（128×32 四帧像素篝火精灵表，未改原图）。

3. **Stone Fire Pit** — 作者：**Poly Haven**
   - 原始来源：`art-library/sources/3d/environments/polyhaven-stone-fire-pit/`（见该目录 `LICENSE.txt`）
   - 许可：[CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)
   - 使用文件：通过 `art-work/3d/characters/camp-eyelevel-bake/bake_camp_firepit.py` 离线烘焙生成 `props/camp_stone_firepit_eyelevel.png` 与前沿遮挡层 `props/camp_stone_firepit_front_rim.png`。

4. **Ark Pixel Font（方舟像素字体 12px 比例简体中文）** — 作者：**TakWolf** 及贡献者
   - 原始页面：https://github.com/TakWolf/ark-pixel-font （版本 `2026.11.10`）
   - 许可：[SIL Open Font License 1.1](https://openfontlicense.org/)（完整许可文本见 `fonts/OFL.txt`）。
   - 使用文件：`fonts/ark-pixel-12px-proportional-zh_hans.ttf`。

另在场景中直接引用仓库内已登记的 `game/battle/art/terrain/flowers/`（16×16 像素野花）、`game/battle/art/units/`（精灵与德鲁伊战斗像素角色）及 `game/art/crests/`（纹章像素贴图），各自许可保持原目录声明不变。

## 2026-12-02 本轮授权前景审阅稿

`foreground/observer-breathing.png`、`foreground/hillside.png` 及支撑核对图由作者提供的概念截图与后续意见，经 AI 辅助 Pixelorama 原生脚本绘制、保存分层 PXO。不是第三方下载或图像模型输出；待作者视觉确认。土纹与花点复用既有 battle dirt.png / flower-0-0.png，保留既有来源及许可，不声称原创或统一授权；其中旧花图的逐项许可记录待补齐。原件及过程：`art-work/2d/environments/camp-foreground/`，审阅：`docs/art/camp/foreground-ui/README.md`。
