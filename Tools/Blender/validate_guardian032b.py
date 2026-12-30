"""Reimporta as duas montagens do Guardião e verifica deformação amostrada."""
import bpy
import math
from pathlib import Path

folder = Path.cwd() / "Assets/Models/Characters"
reference = None
for variant in ("guardian", "buckler"):
    for clip in ("idle", "walk", "run", "attack", "block", "hit", "jump", "dodge", "interact"):
        path = folder / f"{variant}_032b_{clip}.usdz"
        bpy.ops.wm.read_factory_settings(use_empty=True)
        assert 'FINISHED' in bpy.ops.wm.usd_import(filepath=str(path))
        scene = bpy.context.scene
        rig = next(obj for obj in scene.objects if obj.type == 'ARMATURE')
        bones = tuple(sorted(b.name for b in rig.data.bones))
        if reference is None:
            reference = bones
        assert reference == bones and 'hand_l' in bones
        action = rig.animation_data.action
        start, end = map(int, action.frame_range)
        assert end > start
        parts = [o for o in scene.objects if o.type == 'MESH' and o.find_armature() == rig]
        assert parts
        body = max(parts, key=lambda obj: len(obj.data.vertices))
        samples = []
        for frame in sorted({start, (start*2+end)//3, (start+end)//2, end}):
            scene.frame_set(frame)
            deps = bpy.context.evaluated_depsgraph_get()
            for part in parts:
                evaluated = part.evaluated_get(deps)
                for corner in evaluated.bound_box:
                    assert all(math.isfinite(c) and abs(c) < 5 for c in corner), (part.name,frame)
            mesh = body.evaluated_get(deps).data
            samples.append([mesh.vertices[i].co.copy() for i in range(0, len(mesh.vertices), 97)])
        delta = max((a-b).length for pose in samples[1:] for a,b in zip(samples[0], pose))
        assert delta > .00001, path.name
        print("CHECK032B", path.name, len(bones), len(parts), start, end, round(delta,6), flush=True)
