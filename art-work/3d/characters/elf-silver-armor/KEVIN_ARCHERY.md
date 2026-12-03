# Kevin 女性射箭 · 精灵审阅稿

工程：`elf-kevin-archery-review.blend`。基线：`elf-wavy-bob-review.blend`，原文件不覆盖。

- `01 Elf - Kevin female archery`：精灵重定向，原有红色短卷发、银甲和身体比例。
- `02 Kevin - original female`：同时间线在作者女性模型上的动作对照。
- 30 fps，0–144 帧循环：0–24 拉弓；25–104 原版 Hold 起伏循环两次；105–128 释放；129–144 用原动作端点混合出收势衔接。混合过渡是本轮适配，不标为作者原始动作。
- Action：`Elf Kevin Female - Load Hold Release`；原始三段 Kevin Action 保留供检查。

## 适配与检查

下载原件与许可：`art-library/sources/3d/animations/kevin-human-archer-free/`。使用 Kevin Iglesias 女性 Load/Hold/Release 及包内弓模型。

读取 FBX 时归一原文件的 100 倍根骨缩放和 90° 坐标轴转换，再按源、目标的骨骼方向及 rest pose 重定向。针对 T-pose 到精灵 A-pose 做参考方向校正，保持目标骨骼长度，髋部只按角色尺度转换位移。目标骨骼 scale 全程为 1；身体网格、蒙皮权重与基线一致，没有重绑腿部或缩放肢体。

146 个含重复端点采样帧：骨骼缩放误差 0，首尾骨骼旋转差 0，骨长最大浮点误差低于 0.000003 米。Cloth 包含袖口、裙摆与裤装，沿用原权重，局部网格仍会随姿势弯折；这些数值不等于所有衣物与手部细节已获视觉认可。已查看正、侧、背关键姿势，未见此前严重扭腿或肢体拉长。证据在 `art-work/2d/characters/elf-silver-armor/kevin-archery/`。

原材料内残留 Bag_Roughness、Cloth_Opacity 两个缺失贴图节点，但无任何输出连线，不参与当前可见材质；未使用替代贴图掩盖问题。实际可见贴图已打包，弓和原作者人偶按原包 UV 接入原调色板。

## 当前范围

这是角色动作检查稿，等待作者视觉确认。包内弓用于握持审阅；弓弦形变、搭箭、箭矢发射尚未联动。没有修改正式 Godot 游戏资源，没有提交推送。

重建顺序：`build_kevin_archery.py` → `finalize_kevin_review.py` → `compact_kevin_review.py`；最后一个仅从派生文件剔除隐藏的旧法杖等未使用对象并压缩保存，不更改基线文件。原生播放：Blender 打开上述工程后运行 `play_kevin_review.py`，或切到第一个 Scene、进入相机材质视图并按空格。脚本生成 `archery-blender-handoff.json` 与实机窗口截图。
