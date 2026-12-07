import json, pathlib, zipfile, struct, zlib
root=pathlib.Path('.')
out=root/'qa-017';out.mkdir(exist_ok=True)
src=min((root/'assets/world3d/materials').rglob('*.webp'),key=lambda p:p.stat().st_size)
webp=src.read_bytes()
def chunk(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>2I5B',1,1,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(b'\x00\xff\xff\xff\xff'))+chunk(b'IEND',b'')
textures='asphalt asphalt_worn asphalt_patched paving grass grass_dirt dirt rocky_dirt cliff rock_surface water_deep water_shallow water_foam water_caustics sky mountains clouds'.split()
sprites='tree_01 tree_02 tree_03 tree_flower tree_berries pine_01 pine_02 pine_03 rock_01 rock_02 rock_03 rock_04 rock_05 bush_01 bush_02 bush_03 bush_04 bush_05 bush_06 grass_01 grass_02 flowers_01 flowers_02 fern'.split()
files={**{'textures/'+n+'.webp':webp for n in textures},**{'sprites/'+n+'.webp':webp for n in sprites},'textures/lane_white.png':png,'textures/lane_yellow.png':png}
prefix='assets/engine017/environment/'
with zipfile.ZipFile(out/'fixture.zip','w',zipfile.ZIP_DEFLATED) as z:
 z.writestr(prefix+'manifest.json',json.dumps({'build':'017','assets':[{'path':n} for n in files]}))
 for n,b in files.items():z.writestr(prefix+n,b)
