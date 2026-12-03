# 射箭骨骼动画替代候选 · 2026-11-29

## 清理结果

作者明确淘汰 KayKit Character Animations 1.1。`art-library/sources/3d/animations/kaykit-character-animations-1.1/` 和 `art-work/3d/animations/kaykit-character-animations-1.1/` 已移至本机废纸篓 `16days-kaykit-retired-20261129`，内含 RESTORE.json。已从当前候选表移除；历史失败样片和说明留作追溯，不能继续作为可用动作。当前精灵使用 Quaternius，未修改其模型、动画或新发型。

## 1. Human Archer Animations FREE — Kevin Iglesias

- 官方下载与预览：https://kevdev.itch.io/human-archer-animations-free
- 作者说明及许可：https://www.keviniglesias.com/assets/archerAnimationsFREE.html
- 完整动作清单：https://www.keviniglesias.com/documentation/Human%20Archer%20Animations%20FREE.pdf
- 价格：免费／自愿捐款。页面列 Godot/Unreal 16 MB、Unity 17 MB，含 FBX 和 Blender 文件。
- 已核对女性动作 `HumanF@BowShot01 - Load / Hold / Release`，以及 BowIdle、行走、跑步、冲刺、收取弓箭。提供男性和女性两版。
- 136 是文件数量，包含性别、方向和 root-motion 变体，不代表 136 套独立射箭动作。
- 作者明确免费包可商用、可用于任意引擎，署名可选；属于专有素材许可，不是 CC0 或开源。不得作为独立素材再分发。允许 AI 辅助适配、禁止训练。
- 原图：https://www.keviniglesias.com/assets/ArcherAnimations/images/CoverFREE.png
- 已核对官方原图、功能清单及许可；2026-11-29 已下载 Gumroad 原包并通过 ZIP CRC 检查。实际包内为 FBX，没有 .blend，不能将平台介绍当成该包实含文件。原始动作播放与精灵重定向另记。

## 2. Universal Animation Library 2 Source — Quaternius

- 官方介绍：https://quaternius.com/packs/universalanimationlibrary2.html
- 购买页：https://quaternius.itch.io/universal-animation-library-2/purchase
- 2026-11-29 页面价格：原价 US$14.99，当前 US$10.49；结账金额为准。
- CC0，支持商用及编辑；含完整 130+ 动作和 .blend 源工程。
- 已目视读取官方 Source 分类图：https://quaternius.com/assets/images/fullres/universalanimationlibrary2/source.jpg
- 图中明确包含 Bow_Aim_Down、Bow_Aim_Neutral、Bow_Aim_Up、Bow_Notch、Bow_Shoot、Bow_Rapidshoot_Loop。
- 当前本地 Standard 精简包只有 42 个非 T-Pose 动作，没有这些射箭条目。不能把免费包缺失说成整个系列没有射箭。
- 与当前动作同系列，预计适配成本较小，这是推断，不等于已验证。官方实时查看器本轮加载未完成，不宣称已播放其弓箭动作。
- 购买页明确有 PayPal、Pay with Card；用户有 Visa，可考虑银行卡渠道，实际授权由发卡行决定。尚未购买。

## 3. Archery (Bow) Combat Animation V1 — Game Dev Hero

- 商品／预览：https://gamedev-hero.itch.io/archery-bow-combat-animation-v1
- 购买页：https://gamedev-hero.itch.io/archery-bow-combat-animation-v1/purchase
- 商用许可：https://itch.io/blog/1578239/animation-asset-license
- 2026-11-29 商品页显示原价 US$19.99、优惠 US$17.99；购买页检索快照仍为 US$19.99，需在实际结账核对，不保证折扣。
- 当前商品页为 316 个动画文件，包含 root motion/in-place 变体；40 个攻击条目、瞄准、八向移动、闪避、受击、死亡等。含 UE FBX、Mixamo 格式与 Unity 包。
- 专有商用许可，允许重定向、Blender/引擎使用及同项目协作，不允许独立转售或公开再分发。不是开源／CC0。
- 购买页列 PayPal、Pay with Card。未购买、未下载、未做动态质量判断。

## 用户条件与下一步

用户可用支付宝／微信、国内银行卡及 Visa。没有核实上述付费页直接支持支付宝／微信或银联，不作支持承诺；Visa 可走其银行卡支付入口尝试。当前预算仅按单套 US$20 左右筛选，并非购买授权。

选定后先查看原始动作连续播放，再套到精灵；检查肩肘、手指与弓弦对位、腿部和头发穿插，必须打开实际 Blender 工程供作者检查。未经作者选择不替换当前动作，也不付款。

## 作者选定第一款后的进展

2026-11-29 作者明确要求先试 Kevin Iglesias 免费包。Gumroad 领取先卡在 Processing，随后作者完成领取；已从该领取页面的正式链接下载成功。原包 17,054,887 字节，SHA-256 为 `87565026f3a3b0aa8aeaadbcc155533ee58d927f5c443a6b2a11f396a461c904`，178 个 ZIP 条目 CRC 全部通过；136 个动作 FBX、6 个模型/道具 FBX，含女性 Load / Hold / Release。原包与解压文件保存在 `art-library/sources/3d/animations/kevin-human-archer-free/`。尚未提交推送。

适配基线为 `art-work/3d/characters/elf-silver-armor/elf-wavy-bob-review.blend`；保留原文件，另存射箭审阅稿。先检查原始 HumanF 拉弓／瞄准／释放，再映射到现有骨骼与蒙皮，并进行连续姿势与原生 Blender 播放检查。
