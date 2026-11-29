# 状态图标像素原件

作者授权制作的UI试样，尚待外观审核。由Codex编写像素稿，在Pixelorama 1.2.4原生Project、PixelLayer、OpenSave流程内生成和保存，未使用AI图像生成。

四个PXO分别为潮湿（水滴）、沙尘（问号）、燃烧（火焰）、濒死（骷髅）。每份包含base_color、edge_shadow、highlight三层；透明背景、无圆框。validation.json记录逐层回读和合成校验。review.png为四图并排放大稿。

author.gd是可编辑像素稿与导出脚本，author.tscn继承Pixelorama自身Main场景，仅用于美术制作，不是游戏预览。通过Godot --main-pack Pixelorama.pck 加载该作者场景运行；本机路径见脚本，其他机器调整WORK/OUT和author.tscn脚本路径即可。headless运行时Pixelorama已有Shader编译警告不影响像素原件回读，验证failures=0。运行时导出在game/battle/art/ui/status，真实游戏截图在docs/art/battle/status-icons。
