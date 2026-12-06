# 战场头像与攻击演示

同一场战斗的 640 × 360 视口。左图是收起后的头像，右图是点击同一头像后的资料。点战场收起资料，同时选人、移动或瞄准。悬停头像只高亮边框。点开后，纹章经验条位于四项战斗属性下方。

![收起和展开的凯尔头像](portrait-closed-and-open.png)

白袍女的法杖命中中心地精，四邻各向外退一格。游戏内按 176 × 152 原生像素播放，下图整数放大两倍便于看清落点。

![法杖命中与四向推动](staff-push.gif)

## 录制与复查

`game/battle/art/attack_demos/` 包含三名角色的剑、弓、杖、锤实录。每种武器都有地面、空中以及逆转符文的拉动版本，共 48 段。另有基础地精、射箭地精和飞龙各一段。剑和弓对准一只地精，法杖对准五只地精的中心，战锤对准横排三只地精。录制使用正式战场的命中、受击、碰撞与位移结算，每段保留结算后的停顿。

战锤录像使用 `art-work/3d/weapons/hammer_02/` 的六个原动作工程。清单 `art-work/2d/ui/attack-demos/hammer-clips.json` 保存源文件哈希、取帧区间和命中帧。临时导出的正面图集仅供录制，游戏内的战锤攻击仍沿用现有即时结算。

从仓库根目录运行，需使用图形版 Godot、Blender 和支持 libtheora 的 FFmpeg。

```sh
demo_dir=$(mktemp -d)
COMBAT_JOB_FILE="$PWD/art-work/2d/ui/attack-demos/hammer-clips.json" \
  COMBAT_OUT_DIR="$demo_dir/hammer" \
  blender --background --python art-work/3d/combat-export/bake_combat_sprites.py
ATTACK_DEMO_TEMP="$demo_dir" HAMMER_DEMO_SHEETS="$demo_dir/hammer" \
  godot --fixed-fps 60 --path game --script ../art-work/2d/ui/attack-demos/record.gd
godot --fixed-fps 60 --path game --script ../tests/battle/attack_recordings_test.gd
godot --fixed-fps 60 --path game --script ../tests/battle/unit_hover_tooltip_test.gd
```

如需只更新一类武器，可在录制命令末尾加 `-- weapon_staff` 等武器 ID。可通过 `FFMPEG` 指定编码器路径。
