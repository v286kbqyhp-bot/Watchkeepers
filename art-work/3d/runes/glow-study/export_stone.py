"""Run with Blender against the unmodified runes.blend source from Paul Wortmann."""
import bpy
from pathlib import Path
from mathutils import Vector

root = Path(__file__).resolve().parents[4]
stone = bpy.data.objects["rune_6"]
bpy.ops.object.select_all(action="DESELECT")
stone.select_set(True)
bpy.context.view_layer.objects.active = stone
# Export only the approved source stone, preserving its geometry and proportions.
stone.location = (0, 0, 0)
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
low = Vector(tuple(min(v.co[i] for v in stone.data.vertices) for i in range(3)))
high = Vector(tuple(max(v.co[i] for v in stone.data.vertices) for i in range(3)))
center = (low + high) / 2
scale = 2 / max(high.x-low.x, high.y-low.y)
for vertex in stone.data.vertices:
    vertex.co = (vertex.co-center)*scale
# The new shader supplies the explicitly requested material treatment.
stone.data.materials.clear()
# Flat facet normals expose the original faces for the gemstone material.
for polygon in stone.data.polygons:
    polygon.use_smooth = False
bpy.ops.wm.save_as_mainfile(filepath=str(root/"art-work/3d/runes/glow-study/source-adaptation.blend"))
bpy.ops.export_scene.gltf(filepath=str(root/"game/runes/glow_study/stone.glb"),
    use_selection=True, export_materials="NONE", export_animations=False)
print("SOURCE rune_6",len(stone.data.vertices),"vertices",len(stone.data.polygons),"polygons")
