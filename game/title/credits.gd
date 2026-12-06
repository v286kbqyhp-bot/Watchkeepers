extends PanelContainer
## 从设置进入的完整署名。

const AUTHOR := "ZIDYI"
const CREDIT_TEXT := """[b]制作与设计[/b]  %s
[b]开发协助[/b]  OpenAI Codex · Google Antigravity

[b]配乐[/b]
《Stories of Long Ago》 · Eric Matyas
[url=https://www.soundimage.org]soundimage.org[/url] · [url=https://opengameart.org/content/stories-of-long-ago-looping]来源[/url] · [url=https://creativecommons.org/licenses/by/3.0/]CC BY 3.0[/url]
《Tiny Swords Duel》 · Alexandr Zhelanov
[url=https://opengameart.org/content/tiny-swords-duel]来源[/url] · [url=https://www.youtube.com/c/AlexandrZhelanovsMusic]作者主页[/url] · [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url]
《Won! (Orchestral winning jingle)》 · spuispuin
[url=https://opengameart.org/content/won-orchestral-winning-jingle]来源[/url] · [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url]
《Music Box Game Over I》 · Kim Lightyear (KLY)
[url=https://opengameart.org/content/music-box-game-over-i]来源[/url] · [url=https://creativecommons.org/licenses/by/3.0/]CC BY 3.0[/url]

[b]美术与动作[/b]
[url=https://sketchfab.com/3d-models/treasure-chest-open-animation-9f3a4e2db338426dafc1ee985cfc15dd]Treasure Chest - Open Animation[/url] · ARTEL_3D_STUDIO · [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url] · 原模型与开盖动画经补光烘焙为像素图集，箱内发光由游戏 Shader 绘制
[url=https://edermunizz.itch.io/free-pixel-art-forest]Free Pixel Art Forest[/url] · edermunizz · 原分层背景与派生光束遮罩
[url=https://github.com/mlaass/dynamic-2d-grass]Grass assets by Dylearn[/url] · [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url] · 草叶缩放、调色与风动
[url=https://sketchfab.com/3d-models/eirvanna-the-ivory-frost-oracle-8956fbef43bf4db9a9cae95987bab55b]EIRVANNA[/url]、[url=https://sketchfab.com/3d-models/sylveraeth-the-autumn-soulkeeper-a5c21d098a46468381c8218df3e18ca8]SYLVERAETH[/url] · 6 (@Atahan3D) · [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url] · 原模型标注 AI 生成，转为战场像素图集
[url=https://sketchfab.com/3d-models/goblin-0dba67db8d59445a99ec4891f179cdeb]GOBLIN[/url] · rafa durand · [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url] · 战场像素图集与射箭动作适配
[url=https://sketchfab.com/3d-models/european-dragon-82f393a2e6c048ad80c171ce3b3a7b87]European Dragon[/url] · Regina Cachoa · [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url] · 适配动作与像素图集
[url=https://sketchfab.com/3d-models/elixir-collector-clash-royale-217ac6060d3f4df294905f695450b1ea]Elixir Collector[/url] · Bernardo de Aquino · [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url] · 改为水晶采集器并制作三态像素图集
苔岩 · [url=https://sketchfab.com/3d-models/ghiblianime-style-rocks-smart-material-7cd29c1e388f4f17b95465e00e89fa17]Stylized Station[/url] / 原网格 [url=https://sketchfab.com/3d-models/western-stylised-rock-24c821bbe0a1469ba66b9d5894546d9a]PixelGrapher[/url] · [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url] · 四向像素化、地图着色与第一、三、四关外围布景烘焙
[url=https://quaternius.itch.io/universal-animation-library]Universal Animation Library[/url] 与场景道具 · Quaternius · CC0
[url=https://quaternius.com/packs/stylizednaturemegakit.html]Stylized Nature MegaKit[/url] · Quaternius · [url=https://creativecommons.org/publicdomain/zero/1.0/]CC0 1.0[/url] · 首岛林地、河岸、河谷岩地与树影
[url=https://www.keviniglesias.com/#license]Human Archer Animations FREE[/url] · Kevin Iglesias · 弓箭与重定向射箭动作
[url=https://github.com/brunosimon/folio-2025]folio-2025[/url] · Bruno Simon · MIT · 炉锤、剑坯与涉水遮挡算法

[b]字体与制作工具[/b]
[url=https://github.com/TakWolf/ark-pixel-font]Ark Pixel Font[/url]、[url=https://github.com/TakWolf/fusion-pixel-font]Fusion Pixel Font[/url] · TakWolf 及贡献者 · [url=https://openfontlicense.org/]SIL OFL 1.1[/url]
Godot · Blender · Pixelorama"""

@onready var close_button: Button = $Rows/Header/Close
@onready var details: RichTextLabel = $Rows/Details


func _ready() -> void:
	details.text = CREDIT_TEXT % AUTHOR
	details.meta_clicked.connect(func(target: Variant): OS.shell_open(String(target)))


func show_credits() -> void:
	show()
	details.scroll_to_line(0)
	close_button.grab_focus()
