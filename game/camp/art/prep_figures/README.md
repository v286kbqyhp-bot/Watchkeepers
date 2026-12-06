# 战备角色展示图

本轮针对战备界面放大营地 80×80 小图造成的细节不足，沿用已采用的同一角色工程、待机第 0 帧、相机、灯光和像素化流程，重新输出 160×160 透明图。没有修改原模型、材质、姿势或动作，没有使用 AI 补绘或图像放大。

导出脚本为 `art-work/3d/characters/camp-eyelevel-bake/bake_prep_figures.py`，其参数来自同目录的 `bake_camp_eyelevel.py`。中间渲染与原始输出放在 `art-work/2d/characters/prep-figures/`。本目录 PNG 与该输出逐字节相同。`manifest.json` 记录三个源工程的完整 SHA-256、源帧、相机和输出哈希，脚本在导出前后校验源文件未改变。

许可和 AI 来源声明沿用[战斗角色的原始记录](../../../battle/art/units/combat/SOURCE_LICENSE.md)与[精灵分件署名](../../../../art-work/3d/characters/elf-silver-armor/ATTRIBUTION.md)。这些是既有角色的尺寸适配输出，新增脚本由 Codex 辅助编写。
