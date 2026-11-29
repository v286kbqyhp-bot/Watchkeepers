# 草地样片：已切换原版系统

作者要求使用原版，当前入口 tests/battle/grass/preview.tscn 已切换到未经修改的 Dynamic 2D Grass 插件。旧截图和 grass-motion.gif 是被替换的自定义样片，不代表当前效果。

当前截图与动画位于 ../grass-original/，来源及许可证在 game/battle/art/terrain/grass/ATTRIBUTION.md。原版17个脚本/材质/贴图文件逐字节比对一致。密度20、尺寸16×12来自原Demo2D，其余草外观参数使用原脚本与材质默认值。

适配层只提供等轴草区覆盖多边形、当前相机范围和占位角色脚底位置。未启用原Demo整张地图、云影与CRT。火焰层不加载，也没有F快捷键。

方向键移动，Enter切换自动行走，G显隐草。空格暂停角色和水；原版草shader使用TIME，风仍会继续（不修改其shader）。

验证 tests/capture_grass_interaction.gd 图形渲染通过，24个覆盖小块，原版R交互通道与G种植通道均有有效像素。游戏规则与声音未接入；待作者审阅。
