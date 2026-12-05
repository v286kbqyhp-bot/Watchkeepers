# 三位角色的战斗配色

![第二关同一场试玩中依次点选三位玩家](party-commands.png)

| 当前角色 | 圆钮底色 | 第二关实机全图 |
| --- | --- | --- |
| 红毛精灵 | 朱红 `#DE1600` | [弓、满血治疗与取消](elf-battle.png) |
| 白袍女 | 银灰 `#A7B4BB` | [法杖、满血治疗与取消](eirvanna-battle.png) |
| 德鲁伊 | 暖黄 `#E8D9B0` | [剑、满血治疗与取消](druid-battle.png) |

攻击、治疗、牵引与取消共用当前人物的圆底，保留上缘的像素高光。弧线只画角色色的一笔，圆钮的下缘也使用盘面色。可治疗时十字是原稿的绿色，满血时十字变灰。切换人物也会更新脚边弧线、说明框、回合牌与底栏。

指针进入时，按钮以圆心为轴弹大一次，亮层随后落回轻微高亮。按住时盘面下沉，使用银灰盘原有的深灰色。松手时盘面回弹，在原按钮内释放才执行指令；拖到别处松开会取消这次按压。点击区域和弧线在整个过程中保持原位。圆盘沿用纹章底图与武器原稿，悬停的停靠缩放和亮度沿用商店按钮的 1.045 倍与 9%。[红毛精灵攻击钮实机回放](command-press.gif)

攻击钮从当前角色的装备记录读取长剑、长弓、法杖或战锤，悬停说明、瞄准范围和出手结算共用该记录。上图下排是从第二关编辑器给同一位白袍女换装后，分别进入试玩截取的攻击按钮。武器签、绿十字和黑叉来自本作已有的分层原稿。[Pixelorama 源文件](../../../art-work/2d/ui/battle-actions/battle-action-icons.pxo) · [三人配色](../../../game/battle/presentation/command_colors.json)

## 当时的三种试色

| 试玩对照 | 原作参考 | 取色依据 |
| --- | --- | --- |
| [银灰](01-compare.jpg) · [第一关全图](01-battle.png) | [Stoic《旗帜的传说》官方商店截图](https://apps.apple.com/us/app/banner-saga/id911006986) | 圆形指令的金属边，配本作原有银灰弧线 |
| [钢蓝](02-compare.jpg) · [第一关全图](02-battle.png) | [Subset Games《陷阵之志》官方商店截图](https://store.steampowered.com/app/590380/Into_The_Breach/) | 冷蓝灰控件、深色战术面板 |
| [羊皮纸](03-compare.jpg) · [第一关全图](03-battle.png) | [Chucklefish《战律 2》官方 Presskit](https://wargroove.com/wargroove2-presskit/) | 地形说明窗的纸色、深色文字与暖金边 |

对照图左上是原作截图节选，版权归各原作权利人，仅供评审。右边和左下均取自本作的第一关试玩。正式精灵朱红沿用本作原武器圆底和锻造手册火漆的深红明暗。

## 复查

运行 `godot --fixed-fps 60 --path game --script ../tests/battle/party_command_colors_test.gd` 会从第二关编辑器进入试玩，部署三人、逐人点选，再给白袍女换装重开试玩。在 2725×1533 渲染尺寸下逐把对照锻造手册的武器像素，同时核对圆钮下缘、悬停位置、治疗状态与面板配色。设置 `PARTY_COMMAND_CAPTURE_DIR` 可保存本轮实机画面。
