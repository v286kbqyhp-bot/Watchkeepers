> 已被作者否定其中的侧视山包和全身构图；本页保留首轮UI过程说明。当前前景以 [透视与入场修订](../foreground-perspective/README.md) 为准，旧露脚支撑标准不再适用。

# 营地前景与导航审阅 · 2026-12-02

本轮依据作者附件及后续更正制作：前景人物为**炭黑袍子、深灰明暗**，不是绿色人物或纯黑剪纸；人物完整站在暗色土坡的坡顶，露出袍摆和双脚。土坡有暗苔草、草叶和复用花点。当前为审阅稿，尚未获作者最终视觉确认；未提交或发布。

## 图层与动画

- `03c_CampLens`：z=14。首轮接入了商店暗角，后续已改用[原营地 HD-2D 镜头](../lighting/README.md)。
- `CampWorld/04_ForegroundCliffBlur`：z=15；`CliffSprite` 为相对 z=1，`MysteryShadowSlot` 为相对 z=2，人物画在坡面之前。前景不进入营地镜头调色，UI 为 z=30。
- 人物本地位置 `(452,44)`、均匀缩放 `0.65`，脚底参考原像素 `(56,294)`、`(103,294)`，对应世界 `(488.4,235.1)`、`(518.95,235.1)`；土坡顶部 y=235，支撑误差小于 2 原生像素。呼吸不移动脚部。
- 人物 160×300、12 帧、3 fps，4 秒呼吸循环。进入营地后等待 60 秒，原位渐入 2 秒、停留 120 秒、渐出 2 秒，随后再次等待。**本轮是渐入/渐出，不含行走动画**。商店或战斗打开时暂停前景时间，返回继续。
- 人物高斯半径 2.4 原图像素、坡 1.2；沿用现有 5×5 高斯采样，输出落在源像素网格。修复原 Shader 重复乘贴图导致暗部压黑，使用 vertex tint 正确处理渐隐，保留非纯黑层次。
- `hillside-support.png` 是同一 Pixelorama 土坡基底的透明轮廓，仅供支撑验证，不渲染隐藏地板、不创建碰撞。

## UI 与行为

底部从左到右为 **装备 / 商店 / 锻造炉 / 图鉴 / 出发**。四个设施沿用深绿木色；出发用暖土金强调。沿用 JuiceButton 按压/回弹/悬停与已有出发文字动效，增加可见键盘焦点。使用仓库已登记的 Ark Pixel 12px 字体及原许可。

主屏不再常驻人物、纹章与武器卡，真实配装控件移入“装备 · 背包”，保留出战/休整、轮换武器和纹章及出征校验。窄窗口配装纵排。营地主屏在 800×600 下不缩小字号和点击高度。

赎回入口位于商店右下方，由营地传入启用状态。独立商店没有营地库存宿主时不显示空操作。赎回使用现有 `EconomyConfig.redeem_g`，同步商店和营地余额，防止重复赎回。弹层绘制与输入树顺序一致，商店及其返回按钮在弹层期间不能抢键盘焦点。

图鉴为已有内容的只读入口：武器名称来自营地 `WEAPON_NAMES`，纹章/符文来自现有商店货品池。未添加新的条目设定、解锁进度或收藏规则；目前不是完整怪物/全资产图鉴。锻造仍复用原营地试算实现，不代表完整正式锻造系统。

## 可编辑原件与来源

`art-work/2d/environments/camp-foreground/`：

- `hillside.pxo`：4 层，暗坡基底、土层阴影、坡缘苔草、草叶与同源小花。
- `observer-breathing.pxo`：3 层×12 帧，外套背影、布料暗部与肩线、头发与头颈。
- `author_foreground.gd`：在 Pixelorama 1.2.4 原生 Project / PixelLayer / PixelCel / Frame 环境执行的 AI 辅助绘制脚本，**不是逐点鼠标手绘，也未使用图像生成模型**。作者本轮明确授权像素绘制前景；不扩展为其他原创美术授权。
- `validation.json`：保存后重新打开 PXO，逐帧逐层按名称检查像素与导出 PNG 合成一致，failures=[]。
- `pixelorama-editor.png`：最终炭黑袍、可见双脚版本在实际 Pixelorama 编辑器中播放的画面。该编辑器独立实例保留供继续编辑，未覆盖其他软件中的未保存工作。

人物、坡形、草叶按作者本次概念与反馈绘制；土层纹理复用 `game/battle/art/terrain/ground/dirt.png`，花点复用 `game/battle/art/terrain/flowers/flower-0-0.png`（裁透明、最近邻放大、压暗），未引入新第三方下载。既有素材的来源声明见 `game/camp/art/SOURCE_LICENSE.md`，原许可不改写。仓库中未找到这张旧花贴图的逐项作者/许可记录，来源追溯仍待补齐；本轮不新增公开分发。

## 验证与限制

Mac / Godot **4.7.2 Compatibility** / 基于 main `1c822b9f` 的未提交工作区：

```sh
godot --path game --script ../tests/camp_foreground_ui_test.gd
godot --path game --script ../tests/camp_scene_test.gd
godot --headless --path game --script ../tests/shop_scene_test.gd
godot --headless --path game --script ../tests/expedition_test.gd
```

专项验证 `Camp foreground UI failures=0`，覆盖 800×600、1150×647、1280×720、1600×1000，导航与配装真实 Viewport 输入派发、键盘确认/焦点、商店内赎回与余额同步/重复扣款保护、前景时间边界/脚底支撑和图层顺序。已有商店、出征检查均零失败。测试不移动用户系统鼠标；不称为人工鼠标验收或 Windows 验收。

主图 `hub-1280x720.png`；小窗口 `hub-800x600.png`；配装 `equipment.png`、`equipment-800x600.png`；赎回 `shop-redemption.png`。截图均来自最终炭黑袍、站在坡顶版本，实际源码与资源哈希见 `version.json`。

审阅窗口可运行：

```sh
godot --path game --script ../tests/camp_foreground_ui_test.gd -- --review
```

此审阅入口只把前景时间推进到首次停留开始，方便立即查看；正常营地入口仍先等待 60 秒。
