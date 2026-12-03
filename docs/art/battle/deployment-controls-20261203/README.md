# 部署点击、收回与角色替换

作者确认：重新部署只用于每个关卡的部署阶段，全部玩家放好后可以进入战斗，也可以收回重摆；把第二名角色放到第一名的格上时，第二名占格，第一名回到鼠标选择等待放置，不自动互换站位。

修复根因：`_update_end_turn_button()` 原先每帧先按敌方阶段禁用按钮，再按部署条件启用。这会取消 BaseButton 的按压状态。旧测试同帧按下/松开漏检；本次复现按下后等待5帧，修复前仍 `active=true phase=deployment`，修复后 `active=false phase=planning`。现在只赋最终 disabled 状态。

重新部署按钮放在既有角色图标栏旁，复用已有普通控件，部署时可反复收回所有玩家，保留玩家属性、敌人和地形。完成部署后隐藏且接口拒绝重置。角色替换会清除被换下者的占位并隐藏本体／血条，选择该角色的已有静态虚影；只有全部角色落位，完成部署才可用。敌人和非法地形不能被替换。

验证：Mac / Godot 4.7.2 Compatibility，本轮最终基于共享工作区 `6f605c99`，本对话未执行提交或推送。AI 辅助代码，无新美术素材。

- `godot --path game --script ../tests/battle/deployment_opening_test.gd`：跨帧点击完成／重新部署、未部署者与已部署者替换、原格释放、接续放置、不能替换敌人、重置后可完成、开战后接口保护、三角色800×600试玩布局；failures=0。
- `godot --path game --script ../tests/battle/inline_playtest_test.gd`：已改跨帧点击，实际完成部署、战斗伤害、返回编辑与草稿隔离；failures=0。
- `godot --path game --script ../tests/battle/end_turn_button_test.gd`：回合阶段及按钮回归；failures=0。

图形测试需逐个执行，避免多个窗口抢焦点干扰跨帧 GUI 按压。本轮一次并发窗口运行出现角色按钮点击失败，独立顺序复验通过。最终日志存于本目录；`deployment.png`、`redeploy-800.png` 为最终版本实际渲染，已目视检查。未Windows或人工鼠标验收。
