"""Validação end-to-end do Blender 4.5 LTS: criação de malha, material PBR, renderização headless, exportação USDZ e GLB."""
import os
import sys
import bpy

sys.path.insert(0, os.path.dirname(__file__))
import aetheryon_pipeline_utils as utils

scene = utils.reset_scene()
mat_stone = utils.make_pbr_material("ValdrenStoneTest", texture_set="castle_stone", roughness=0.78)
mat_ether = utils.make_pbr_material("EtherGlowTest", base_color=(0.06, 0.78, 0.84, 1), roughness=0.15, emissive_color=(0.08, 0.88, 0.94), emissive_strength=3.0)

# Pedestal chanfrado + cristal facetado
utils.create_box("TestPedestal", size=(1.0, 1.0, 1.6), location=(0, 0, 0.8), mat=mat_stone, bevel=0.05)
utils.create_lathe("TestCrystal", [(1.65, 0.01), (2.1, 0.34), (2.55, 0.01)], segments=6, mat=mat_ether, smooth=False)

# Câmera e luz para validar renderização headless do Blender
cam_data = bpy.data.cameras.new("ValCam")
cam = bpy.data.objects.new("ValCam", cam_data)
bpy.context.collection.objects.link(cam)
cam.location = (3.8, -3.8, 3.2)
cam.rotation_euler = (1.08, 0.0, 0.785)
scene.camera = cam

light_data = bpy.data.lights.new("ValSun", type='SUN')
light_data.energy = 3.0
light = bpy.data.objects.new("ValSun", light_data)
bpy.context.collection.objects.link(light)
light.rotation_euler = (0.7, 0.2, 0.5)

scene.render.engine = 'BLENDER_EEVEE_NEXT'
scene.render.resolution_x = 512
scene.render.resolution_y = 512
render_out = "/tmp/blender_pipeline_validation.png"
scene.render.filepath = render_out
bpy.ops.render.render(write_still=True)

# Remove câmera e luz antes da exportação do asset limpo
bpy.data.objects.remove(cam, do_unlink=True)
bpy.data.objects.remove(light, do_unlink=True)

res = utils.export_asset_bundle("pipeline_validation_crystal", "Props", export_lod1=True)
print("BLENDER_RENDER_OK:", os.path.exists(render_out), os.path.getsize(render_out))
print("BLENDER_USDZ_OK:", res["usdz"], os.path.getsize(res["usdz"]))
print("BLENDER_GLB_OK:", res["glb"], os.path.getsize(res["glb"]))
