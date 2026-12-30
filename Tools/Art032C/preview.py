from pathlib import Path
exec(Path(__file__).with_name('studio.py').read_text())
for name,z,d,a,h in [('casa',3.2,14,18,16),('bosque',2.8,12,22,18),('fonte',.65,4,30,27),('bau',.45,2.9,25,19)]:
    reset()
    bpy.ops.wm.usd_import(filepath=str(dest/(name+'.usdz')))
    render(name+'-teste',(0,0,z),d,a,h,quick=True)
