# 拾取宝箱与战后开箱

关卡编辑器第一波的「单位」页可以放置一只宝箱。点箱盖或箱子所在格，再点「添加奖励」，可以把强化硬币、水晶、纹章和符文放进同一只箱子。每种奖励各占一行，可单独改数量或点「移除」。水晶按克计。点「删除宝箱」清除整只箱子，也可以先选「删除」再点地图上的箱盖。[编辑器实机](editor.png)

部署确认后，宝箱随开场光束落地。玩家走过它会留在原地，停在格心才拾取。撤回移动会还原宝箱，重开关卡会还原本场状态。未拾取时直接进入常规结算。[战场实机](board.png)

撤离后点击放大的金边宝箱。原模型的箱盖打开，金光随开盖照亮可见的箱底和内壁，短暂停留后出现奖励书页。鼠标悬停可读名称、用途和本次数量。右下角「进入结算」转入正式战果，在「宝箱奖励」一行以相同的图标与数量再次列出。完成附加目标的硬币列在「任务奖励」一行，所有收获在回营时一次入账。[完整实机回放](open-chest.gif) · [开盖发光](opening.png) · [奖励说明](hover.png) · [正式结算](settlement.png)

## 烘焙与实测

作者选定的 ARTEL_3D_STUDIO 原 GLB 提供箱身、箱盖、铰链、三张贴图及开盖动作。主光从正面偏上照亮木板，侧面补光保留提手和金边。地图图为 48×48，开箱为 36 帧、每帧 80×80，按整数倍最近邻放大。箱内发光使用单独的逐帧遮罩。闭合姿势的遮罩全黑。[模型、哈希和许可](../../art/library/records/treasure-chest-20261206.md) · [导出脚本](../../../art-work/3d/environments/artel3d-treasure-chest/bake.gd) · [运行时 Shader](../../../game/battle/presentation/chest_glow.gdshader)

对闭合姿势的可见像素按 sRGB 通道加权计算亮度，范围 0～255。地图宝箱的中位数从 100 升到 154，开箱大图从 81 升到 154。地图箱体使用 57 种像素色，开箱闭合姿势使用 66 种。

在 Mac、Godot 4.7.2 Compatibility 下，用独立关卡副本跑编辑、同窗试玩和营地出征。测试通过实际按钮按下与松开、地图移动、撤回、重开、胜利与失败，核对背包到账。1280×720 和 640×360 两种视口都检查了箱体整数放大、奖励说明及结算入口。测试还比较了开盖同一帧开启和关闭 Shader 的实际像素。[专项测试](../../../tests/battle/treasure_chest_test.gd)

```sh
godot --rendering-method gl_compatibility --path game --script ../art-work/3d/environments/artel3d-treasure-chest/bake.gd
godot --headless --path game --import
godot --fixed-fps 60 --path game --script ../tests/battle/treasure_chest_test.gd
```

可用 `CHEST_CAPTURE_DIR` 指定实机截图及 12 fps 回放帧的输出目录。
