> 已被作者否定其中的侧视山包和全身构图；本页保留首轮UI过程说明。当前前景以 [透视与入场修订](../foreground-perspective/README.md) 为准，旧露脚支撑标准不再适用。

## 2026-12-06 战备与出征

后续作者确认：背包全屏底色为不透明纯黑，覆盖营地；移除右下角「返回营地」文字按钮，在窗口左上角复用现有返回箭头。背景像素、箭头渲染与实际点击已由 `tests/battle_prep_layout_test.gd` 验证，见[当前画面](black-return-20261206/01-overview.png)。

战备沿用锻造原稿中的两张纸面。左页外侧的头像签切换已入队角色。只有艾琳时隐藏整条头像栏；第二关结算后三人入营，才显示三个标签。左页同时复用锻造的前纸与背纸两层素材。左页摆放角色、武器和纹章，武器下方显示随身携带的符文。右页把武器和纹章放在同一格阵。拖到对应槽位会列出更换内容，确认后才更新配装。点击背包里的纹章也可发起装备确认。左键点武器会进入该武器的锻造升级页，右键点武器槽会发起卸下确认。

背包、装备槽、拖放预览和拾荒队按纹章 ID 取图。天空纹章使用 [sky-v4 底边修正后的 48×48 原稿导出](../../crests/sky-v4/README.md)。悬停显示该枚纹章的累计经验和已记入的升级词条。攻击击败地精给击杀者纹章 3 点经验，堵洞击败地精给本次同行的纹章各 1 点。撤回攻击时撤回事后计数，完成战斗回营后存入对应实例，赎回时沿用原经验。旧档缺省为零经验。升级词条池及自动抽取尚待实装。

悬停武器读取锻造系统的实战攻击、生命、移动与符文数据。战备和战斗资料卡共用攻击实录，已装备的武器按持有者的角色、陆空状态和牵引符文选片，空闲武器按当前头像签试览。移开或进入锻造时停止播放。图形验证见 `tests/camp_foreground_ui_test.gd` 和 `tests/battle/attack_recordings_test.gd`。击杀、赎回、撤回和读档验证见 `first_island_rules_test.gd`、`player_action_undo_test.gd` 与 `title_screen_test.gd`。

悬停卡采用确认过的紧凑版式。大字显示装备名和攻击力或经验，较小字号显示属性、效果与操作。武器实录在主数值右侧按 110×95 播放。纹章有升级词条时才占一行。作者本次保留标题、数字和描述的比例，要求去掉点状底纹及金框，与其他说明浮框统一。现在由 `game/art/ui/tooltip_skin.gd` 复用原货币说明的纯深绿底、一像素灰绿边，货币与装备共用同一个实现。先前采用的 CC0 [Parchment GUI](https://opengameart.org/content/parchment-gui) 留在素材库，战备悬停卡不再引用。属性分区参考[《最后的咒语》](https://store.playstation.com/zh-hans-hk/concept/10005831)，悬停卡的体量参考[《死亡细胞》实际商店画面](https://www.criticalhit.net/gaming/tips-tricks-surviving-dead-cells/)。

后续按作者要求落实剩余审阅问题：书页后续按作者要求进一步收为最大 900×400，左页姓名和经验与右页背包标题对齐，人物与装备分列。三名人物从同一源工程、相机与待机帧重新导出 160×160 图，替代放大四倍的 80×80 营地帧；原模型与动作没有改动。武器按原稿展示为 48×96，纹章为 48×48，空槽仍使用 32×32 原圈标记。当前武器旁常驻竖排的实战攻击力、生命、移动力及符文，悬停候选时可以同时比较。背包使用锻造原稿的浅纸注框，显示三行后滚动，两行操作说明紧邻格阵。查看背包物品时浮框优先位于格子下方，查看已装备物品时优先放在右侧，保留人物、经验和当前武器可见。未改动装卸、出征和经验规则。前一轮见[逐项核对](layout-v2-20261206/README.md)，当前紧凑版与单人／三人流程见[本轮实机](compact-party-20261206/README.md)。

角色页头右侧常驻「纹章经验」，与悬停卡读同一枚已佩戴纹章的累计经验。切换角色及确认装卸后立即刷新，空槽显示横杠，刚获得的纹章显示零。专项图形验证 `tests/battle_prep_layout_test.gd` 覆盖 1280×720、1150×647、800×600 的布局和实际拖放、确认取消、角色切换、锻造跳转，以及较长的法杖说明和攻击视频逐帧变化。

第一关回营只有艾琳。第二关出发时两位未入营的同伴作为独立援军快照交给原战斗部署流程，第二波出土后支援，第二关正式结算才加入营地；取消出征不提前入营。存档与初始库存按作者要求留待后续，不清空、不迁移。已入队角色一起进入部署。缺少纹章时，「开始」的悬停说明和点击提示列出缺纹章的名字并指向商店。已有纹章的空手角色仍能部署、移动与自疗。旧营地存档中的出战勾选字段可读，名单依据已入队角色重建。

右下的金色「开始」固接到窗口右边缘。左上用结算王冠显示下一次税额，悬停王冠或数字可看金额与预计利息。使用 `tests/camp_foreground_ui_test.gd` 回放拖错槽、取消确认、装备武器、装备纹章、缺纹章提示和全员部署。标题页读档验证覆盖旧存档。

## 2026-12-05 设施导航

营地左缘的弧形框把「锻造」「商店」「战备」和对应实景连成一组。悬停时当前标签沿内侧铜边展开，相邻标签让位，实景在原位置过渡。图案和场景读自本作。构图参考[《世界树的迷宫 HD》城镇菜单](https://ec.nintendo.com/HK/zh/titles/70010000052385)。

`art-work/2d/ui/camp-menu/camp-menu.pxo` 存放四层可编辑原稿。图层中的炉房来自 `forge_background.gd` 实际输出，货架来自正式商店的 `background_review.tscn`，营火来自 `camp_scene.tscn`。打包到 `game/camp/art/menu/camp-menu.png` 时保持两倍最近邻像素。下列命令在 Godot 图形模式保存三张裁图所需原图。

```sh
CAMP_MENU_CAPTURE_DIR="$PWD/art-capture" godot --fixed-fps 60 --path game --script ../art-work/2d/ui/camp-menu/capture_facility_art.gd
```

将同目录的 `author_camp_menu.gd` 与 `author_camp_menu.tscn` 放在 Pixelorama 1.2.4 的项目根下。设置 `CAMP_MENU_ROOT` 指向本仓库，`CAMP_MENU_CAPTURE_DIR` 指向上述取图目录，从 Pixelorama 工程运行 `res://author_camp_menu.tscn`。脚本回读原稿，逐层核对名称、像素与导出合成。

在 macOS 的 Godot 4.7.2 Compatibility 渲染器运行 `tests/camp_foreground_ui_test.gd`。四种窗口尺寸下检查资源栏、三个入口及「开始」，以实际 Viewport 输入验证悬停切图、展开部分的可点击像素、键盘进出锻造、商店赎回和进入战斗。用 `CAMP_CAPTURE_DIR` 指定截图目录可留存当次实机。

# 营地前景与底部导航历史记录 · 2026-12-02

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
