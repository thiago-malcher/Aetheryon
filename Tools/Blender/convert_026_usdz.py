"""GLB -> USDZ bridge. Run in Blender 4.5 with -- <kit root> <output dir>."""
import bpy, pathlib, sys, zipfile
args = sys.argv[sys.argv.index('--')+1:]
kit, out = map(pathlib.Path, args)
out.mkdir(parents=True, exist_ok=True)
for name in (f'valdren_026_{base}{suffix}' for base in ('house','smithy','market_teal','market_red','fountain','lantern','gatehouse','bridge') for suffix in ('','_lod1')):
    source = kit / 'Assets/Models/WebGLB026' / (name + '.glb')
    target = out / (name + '.usdz')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    bpy.ops.object.select_all(action='SELECT')
    op = bpy.ops.wm.usd_export
    props = op.get_rna_type().properties.keys()
    required = ('filepath', 'export_materials', 'generate_preview_surface', 'convert_orientation', 'export_global_up_selection', 'export_global_forward_selection')
    if any(k not in props for k in required):
        raise RuntimeError('Exportador USD incompatível: use o Blender 4.5 LTS.')
    kw = dict(filepath=str(target), selected_objects_only=True, export_materials=True,
              generate_preview_surface=True, export_normals=True, export_uvmaps=True,
              triangulate_meshes=True, convert_orientation=True,
              export_global_forward_selection='NEGATIVE_Z', export_global_up_selection='Y')
    result = op(**{k:v for k,v in kw.items() if k in props})
    if 'FINISHED' not in result or not target.is_file():
        raise RuntimeError(f'Falha ao exportar {target}')
    with zipfile.ZipFile(target) as archive:
        if archive.testzip() or not any(x.lower().endswith(('.usd','.usda','.usdc')) for x in archive.namelist()):
            raise RuntimeError(f'USDZ inválido: {target}')
    print(f'USDZ validado: {target.name}', flush=True)
