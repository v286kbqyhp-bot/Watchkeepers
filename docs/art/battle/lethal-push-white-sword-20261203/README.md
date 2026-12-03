# 致死推动、白袍女剑与试玩光幕 · 2026-12-03

## 致死推动碰撞

`battle_combat.gd` 原先在直接伤害后跳过生命值为0的受推者，导致命中前已经预告的推动和碰撞整段丢失。现在完成同一次命中的推动／碰撞后才执行已有死亡清理。后方单位受到1点碰撞伤害；石头／采集器同样结算，边界仍只阻挡不扣血。无阻挡时，致死目标被推至落点播放已有倒地，不复活也不留下死敌占位。未改变碰撞免疫或采集器保护强化。

`combat_resolution_test.gd` 新增剑／弓／锤四向致死碰撞、死亡清理、石头和采集器碰撞、无阻挡致死推动回归。

## 白袍女剑与衣袍

旧游戏图集仍来自 `eirvanna-actions-volume-fixed-review.blend`。核对 `review-tools/action-batch-20261203.json` 和 `pending-actions-20261203.json`，新地面／空中轻量下劈工程已经获作者通过。本轮仅重新导出并替换 `eirvanna/sword` 与 `eirvanna/air_sword`，其余动作不变。来源、SHA256、场景和采样帧见 `source-receipt.json`；导出登记为 `art-work/3d/combat-export/eirvanna-sword-update-20261203.json`。

保留源动作0～179帧、30fps、87帧（2.9秒）命中；攻击前伸、快下劈、慢收剑，伤害事件只一次。仍使用项目既有80像素图集转换、正背视角加镜像；没有修改模型、配色、剑轨迹或人物原动作。两种图集和实际Godot截图已目视核对。衣袍主体源动作只有轻微呼吸，空中另有悬浮，**没有独立攻击布料摆动**；本轮没有伪造新布料动画或将静态身体宣称为完整挥剑表演。

逐帧检查发现背面第108、111、114源帧的收剑尖端碰到图集右边缘。仅将背面取景沿相机横向平移0.16工程米并重算世界原点锚点，保留正交比例2.75和角色世界站位；正面取景不变。最终4张图集逐帧边缘／空帧结果见 `atlas-validation.json`。这属于取景适配，不改变源剑轨迹。

本轮在独立 Blender 实例打开并播放两份实际轻量工程，材质视图截图为 `native-eirvanna-sword.png`、`native-eirvanna-air_sword.png`。地面记录7个播放采样，空中4个；空中播放至第91帧截图后实例退出，末次交接记录未完成（`handoff=null`），不宣称窗口仍打开或完整空中循环已留证。源文件未保存；源动作六角度审核沿用对应已通过记录，未改变绑定／形变。

## 试运行边界

BoardState默认部署状态会隐藏已有光幕。编辑器 `playtest()` 现在仅将新建试玩副本切为非部署状态，由现有 `deployment_changed → BattleWorld._sync_phase` 显示前后光幕及地面亮边。返回编辑不修改草稿部署状态；重复试玩同样启用。未新增光幕素材或修改其颜色、高度、Shader。

`inline_playtest_test.gd` 覆盖实际按钮点击、两面光幕可见、草稿状态隔离、返回编辑和小窗口重复试玩。已查看实际 `boundary-playing.png`。

## 验证

Mac / Godot 4.7.2 Compatibility；基于main 1c822b9f未提交工作区，无Windows验收、无提交推送。combat_resolution、inline_playtest、eirvanna_integration、staff_push_regression、character_action_coverage五项均0失败；取景修正后重跑白袍女集成检查，其他规则未改变。测试日志和结果保存于本目录。AI辅助代码修复和已有素材导出，未生成新美术。
