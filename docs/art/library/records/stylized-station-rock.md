# Ghibli/Anime Style Rocks Smart Material

- 素材 ID：stylized-station-rock
- 作者：Stylized Station https://sketchfab.com/stylizedstation
- 来源：https://sketchfab.com/3d-models/ghiblianime-style-rocks-smart-material-7cd29c1e388f4f17b95465e00e89fa17
- 原始网格作者：PixelGrapher；原作 https://sketchfab.com/3d-models/western-stylised-rock-24c821bbe0a1469ba66b9d5894546d9a
- 许可：CC BY 4.0 https://creativecommons.org/licenses/by/4.0/
- 核对日期：2026-11-29。原作者页面与下载面板均写明 CC Attribution，免费、允许商用、须署名；页面注明原网格也为 CC Attribution。
- 许可要求：保留作者及原网格作者、来源、许可链接及修改说明。允许共享及改编，不暗示作者背书；无相同方式共享要求。第三方资源不适用项目代码许可证。
- 授权证据：本记录转录页面及下载面板。GLB 下载未附单独 LICENSE；非原作者法律文本。
- 下载：官方 GLB 2k，art-library/sources/3d/terrain/stylized-station-rock/rock.glb
- SHA-256：a5c68776168d18976c8d60819851eaec0197cda2353540c845b856e1e4528a34
- AI 来源标记：该页面未见 AI 标记，未独立验证创作过程。助手未生成美术。
- 用户状态：此前保留的备选；2026-11-29 授权替换入场景试放，视觉待验收。
- 技术：Godot 4.7.2 Compatibility，单网格，可导入并渲染四方向；未核验动画/拆件/碰撞。
- 修改：仅原模型转 64×64 透明等轴精灵，四个朝向；未改模型轮廓与贴图配色。原文件不覆盖。环境光与方向光见渲染脚本。
- 工程：art-work/3d/terrain/stylized-station-rock/render.gd
- 运行：game/battle/art/terrain/rocks/stylized_station_rock_0..3.png；obstacles/rock_view.gd 共享单位 Y 排序。
- 适用：战场静态障碍试放。四朝向按岩石遍历序号循环使用，四个以上会重复；不是四个不同模型。
- 审阅：docs/art/battle/stylized-station-rock/in-scene.png
- 验证：rock_scene_test.gd 检查两个对象、增删恢复地面及共享 Y 排序。
- ready：尚未确认，不进入 ready。未提交/推送；跨平台待验收。

Attribution: “Ghibli/Anime Style Rocks Smart Material” by Stylized Station, based on “Western Stylised Rock” by PixelGrapher, licensed under CC BY 4.0. Sources and license linked above. Adapted to four isometric pixel sprites in Godot; original model and texture colors retained.

2026-11-29 用户追加授权地图配色适配：运行时 rock_palette.gdshader 按原纹理绿色优势分离苔藓，将岩石映射到偏暖灰土色，拉开暗部转折；苔藓高光取场景草地代表色 RGB(114,150,84)。原 GLB 与渲染 PNG 不覆盖，调色由独立 Shader 完成。当前截图为调色后；before-palette.png 为同一备选的原色对照。Shader 编译及场景检查通过，视觉待用户验收。

2026-11-29：作者评价调色后石头“挺不错的”，本次调色外观获认可，后续沿用；未授权提交/推送。
