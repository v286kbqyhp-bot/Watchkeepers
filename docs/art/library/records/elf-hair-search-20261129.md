# 精灵独立发型候选（2026-11-29）

作者不满意当前短红马尾，提出长马尾、披发或卷发方向。作者已选择第一款优先试装，不合适再试第二、三款。第一款 HairV.blend 与 Texture.rar 已经通过网页下载，原件和贴图保存在 `art-library/sources/3d/hair/darknik-wavy-bob/`。派生工程为 `art-work/3d/characters/elf-silver-armor/elf-wavy-bob-review.blend`，尚未正式采用。第二、三款仍未下载。

## 现有头发检查

检查工程：`art-work/3d/characters/elf-silver-armor/elf-motion-review-front-staff.blend`。
`Hair` 是独立网格，6062 顶点、独立 Hair 材质；与 Face、EyeHair 分离。绑定为 `Elf Quaternius fitted rig` 的 Head 组，无单独发尾骨骼。可以独立替换或局部调整马尾；局部加长的视觉效果、UV 拉伸和摆动尚未验证，不应直接全物体缩放。

## 已核对页面与原图的候选

1. **Free Stylized Female Hairstyle — -DarkNik-**
   - 来源：https://www.cgtrader.com/free-3d-models/character/woman/game-hair-female-hairstyle-v1
   - 原图：https://img-new.cgtrader.com/items/3914376/85f74dd177/free-stylized-female-hairstyle-3d-model-85f74dd177.webp
   - 页面明确 Free for personal and commercial use；Royalty Free License (no AI)，不是 CC0。no AI 是许可限制，不应据此推断制作方法。
   - 实际预览是红色侧分、下巴附近长度的波浪短披发，不是长卷发。3461 三角形，1K alpha/diffuse/normal/specular，含 Blender、FBX、OBJ。
   - 适配重点：侧发与精灵耳朵的空间；颜色与光泽仍由作者确认。若选此款加长，需要额外检查发片与贴图拉伸。
2. **Female Long Straight Hair Free — khaloui / Hamza Khaloui**
   - 来源：https://www.renderhub.com/khaloui/female-long-straight-hair-free
   - 原图：https://cdn.renderhub.com/khaloui/female-long-straight-hair-free/female-long-straight-hair-free-01.jpg
   - 页面 FREE，Extended Use License，明确允许商业及非商业用途；不是 CC0。
   - 实际预览长披发、前部刘海，偏直发。3929 polygons，含 Blender/FBX/OBJ、贴图，未标已绑定。
   - 适配重点：刘海和耳朵、肩甲穿插，以及长发摆动。网页文本同时提取出 AI 提示图标，但不能确认是通用隐藏组件还是本资产实际标记，下载前核对可见页面与包内信息。
3. **Game Ready 3D Female Hair Realistic Ponytail Model — khaloui / Hamza Khaloui**
   - 来源：https://www.renderhub.com/khaloui/game-ready-3d-female-hair-realistic-ponytail-model
   - 原图：https://cdn.renderhub.com/khaloui/game-ready-3d-female-hair-realistic-ponytail-model/game-ready-3d-female-hair-realistic-ponytail-model-01.jpg
   - 页面 FREE，Extended Use License，明确允许商业及非商业用途；不是 CC0。
   - 实际预览为较长、蓬松的高马尾，发丝细节比现有块状短马尾细；头顶仍后梳，不能解决所有正面轮廓问题。页面标记 Rigged，9913 polygons，Blender/FBX/OBJ 等，270.8 MB。
   - 适配重点：实际骨架、发尾与肩背距离；页面 AI 提示图标的真实可见状态同上，尚未确认。

RenderHub 许可：https://www.renderhub.com/info/3d-content-licensing
免费商用不等于可以在公共仓库重新分发源文件。RenderHub/CGTrader 原包入 Git 前须另核对仓库可见性和再分发条款。第一款文件 hash 见其 `PROVENANCE.json`，本地试装署名已记入 CREDITS；原件存在未使用的可疑来源路径残留，详见同目录 ATTRIBUTION，不能声称来源审计通过。

## 其他检索结果

- Female Hair Ponytail / AlexM777：https://sketchfab.com/3d-models/female-hair-ponytail-bb4d9bb056d34391b5a9aec8210c38c7 。Sketchfab API 明确 CC BY 4.0、允许商用、需署名。未查看原图，未下载，备用线索。
- Long Wavy hair with bangs / live-in3d：https://www.cgtrader.com/free-3d-models/character/woman/long-wavy-hair-with-bangs-for-female-characters 。页面免费商用，Blender/OBJ；实际原图为厚块状长发，仅有轻微弯曲，作者注明不能直接应用 image texture。与当前精细度需求差异较大，不优先推荐。
- Long Wavy Brown Hair (With Bones) / zHairezt：作者描述 ALL CREDITS TO ZEPETO；虽页面 CC BY，来源授权未明确，排除可用候选。
- Ponytail 1 (Artemis) / CT Reed：页面已改为 CC BY-NC，且作者说明上游来源不明，排除。

真实大波浪长披发仍未找到质量、来源与免费商用条件都满意的一套。以上是三个可比较方向，不代表已经满足长卷发最终需求。
