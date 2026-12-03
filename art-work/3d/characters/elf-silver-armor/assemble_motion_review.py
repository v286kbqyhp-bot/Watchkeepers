"""Put walk and floating-staff attack into separate editable scenes in one review file."""
import bpy
from pathlib import Path
O=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(O/'elf-staff-cast-review.blend'),load_ui=False)
attack=bpy.context.scene;attack.name='02 Staff attack'
with bpy.data.libraries.load(str(O/'elf-walk-light.blend'),link=False) as (a,b):
    b.scenes=[a.scenes[0]]
walk=b.scenes[0];walk.name='01 Walk - shorter landing'
walk['review_show_staff']=False
text=bpy.data.texts.get('ANIMATION_REVIEW') or bpy.data.texts.new('ANIMATION_REVIEW');text.clear()
text.write('单文件动作审阅\n右上角 Scene 切换：\n01 Walk - shorter landing：只缩短落脚停留，整体仍为 40 帧／1.33 秒。\n02 Staff attack：伸手、呼吸蓄能、悬浮法杖释放、收手；0–202 帧。\n空格暂停／继续。两段动作、骨骼与权重都保留可编辑。\n法杖当前只有已有宝石发光，尚无粒子、弹道和目标命中特效。\n')
if bpy.context.window:bpy.context.window.scene=attack
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-motion-review.blend'))
print('REVIEW_SCENES',[x.name for x in bpy.data.scenes], 'active',bpy.context.scene.name)
