"""Original 009 compound meshes, no third-party data or final textures."""
from pathlib import Path
import sys,json,random,math
root=Path(sys.argv[sys.argv.index("--")+1]).resolve()
layouts=json.loads(Path(sys.argv[sys.argv.index("--")+2]).read_text())
helper=(root/"tools/assets/build_originals.py").read_text().split("# length, half-width")[0]
exec(compile(helper,"original_helpers","exec"))
def v(x,z,h):return (x,-z,h)
def b(n,x,z,h,w,d,t,m,k=0):return box(n,v(x,z,h),(w,d,t),m,k)
def rod(n,x,z,h,r,d,m,axis='z',segments=10):return cylinder(n,v(x,z,h),r,d,m,axis,segments)
def stick(n,a,b,w,m):return beam(n,v(*a),v(*b),w,m)
def marker(n,x,z,h):
    o=bpy.data.objects.new(n,None);bpy.context.collection.objects.link(o);o.location=v(x,z,h);return o
def group(name,fn):
    before=set(bpy.context.scene.objects);fn()
    return join(name,[o for o in bpy.context.scene.objects if o not in before and o.type=='MESH'])
def surface(name,triangles,h,m):
    verts=[];faces=[]
    for tri in triangles:
        i=len(verts);verts.extend(v(x,z,h) for x,z in tri);faces.append((i,i+1,i+2))
    return mesh(name,verts,faces,m)
def roof(name,x,z,w,d,h,rise,m):
    pts=[v(x-w/2,z-d/2,h),v(x+w/2,z-d/2,h),v(x+w/2,z+d/2,h),v(x-w/2,z+d/2,h),v(x,z-d/2,h+rise),v(x,z+d/2,h+rise)]
    return mesh(name,pts,[(0,1,4),(3,5,2),(0,4,5,3),(4,1,2,5),(0,3,2,1)],m)
def palette():
    global M
    M={k:mat(k,h,.8 if k not in ['glass','metal','gold'] else .36) for k,h in {'yard':'7e8581','concrete':'b0aba0','wall':'d8cbb1','brick':'ad7660','roof':'526675','rust':'995b43','dark':'343e43','metal':'9ba8a9','white':'e7e2ce','blue':'3e6c8c','red':'b94c3e','green':'678957','glass':'52879d','yellow':'e4bc4b','rubber':'292d32','gold':'d7ae45','cardboard':'ae8c60','purple':'806993','cloth':'d6bc8a'}.items()}
def base(data):
    surface("SitePaving",data['site'],.035,M['yard'])
    surface("Driveway",data['driveway'],.145,M['concrete'])
    marker("Entry",*data['entry'],0)
def parking(x,z,count,spacing=2.45):
    for i in range(count+1):b('Parking_line',x+i*spacing,z,.047,.075,4.35,.018,M['white'])
    b('Parking_end',x+count*spacing/2,z-2.15,.048,count*spacing,.07,.017,M['white'])
    for i in range(count):marker("Parking%d"%(i+1),x+(i+.5)*spacing,z,0)
def tyre(x,z,h,r=.30):
    # true ring profile, open inner bore
    verts=[]
    for zz,rr in [(h-.07,r),(h+.07,r),(h+.07,r*.55),(h-.07,r*.55)]:
        verts.extend(v(x+rr*cos(2*pi*i/12),z+rr*sin(2*pi*i/12),zz) for i in range(12))
    return mesh('Tyre',verts,[(j*12+i,j*12+(i+1)%12,((j+1)%4)*12+(i+1)%12,((j+1)%4)*12+i) for j in range(4) for i in range(12)],M['rubber'])
def bottle(x,z,h,color='green'):
    rings=[]
    for rad,hh in [(.075,h),(.075,h+.20),(.035,h+.26),(.035,h+.34),(.045,h+.35)]:
        rings.append([v(x+rad*cos(2*pi*i/8),z+rad*sin(2*pi*i/8),hh) for i in range(8)])
    loft('Bottle',rings,M[color])
    rod('Bottle_cap',x,z,h+.36,.048,.045,M['white'],segments=8)
def shutters(x,z,w,h,color='metal'):
    b('Shutter',x,z,h/2,w,.075,h,M[color])
    for j in range(1,6):b('Door_rib',x,z+.045,j*h/6,w,.025,.035,M['dark'])
def bollard(x,z):
    rod('Bollard',x,z,.37,.075,.68,M['yellow'],segments=8)
def fence_segment(x1,z1,x2,z2):
    dist=math.hypot(x2-x1,z2-z1)
    for i in range(max(2,math.ceil(dist/2))+1):
        t=i/max(2,math.ceil(dist/2));b('Fence_post',x1+(x2-x1)*t,z1+(z2-z1)*t,.65,.085,.085,1.25,M['dark'])
    for h in (.28,1.05):stick('Fence_rail',(x1,z1,h),(x2,z2,h),.055,M['metal'])
def kiosk(x,z,w,d,color,opened=True):
    h=2.5;fr=z+d/2;bk=z-d/2
    b('Floor',x,z,.11,w,d,.14,M['concrete'])
    b('Back',x,bk+.09,h/2,w,.18,h,M['wall'])
    for xx in [x-w/2+.09,x+w/2-.09]:b('Side',xx,z,h/2,.18,d,h,M['wall'])
    if opened:
        b('Counter',x,fr-.30,.58,w-.35,.55,.95,M['wood'] if 'wood' in M else M['cardboard'])
        b('Header',x,fr-.09,2.26,w,.18,.46,M[color])
        for xx in [x-w/2+.11,x+w/2-.11]:b('Post',xx,fr-.09,1.35,.19,.19,2.25,M[color])
    else:
        shutters(x,fr-.09,w-.30,2.12)
        b('Lintel',x,fr-.09,2.3,w,.18,.40,M[color])
    roof('Gable',x,z,w+.14,d+.20,h,.30,M[color])
    b('Awning',x,fr+.29,2.18,w+.08,.62,.11,M[color],.018)
def market(data):
    def shell():
        for x,c in [(-4.55,'blue'),(0,'red'),(4.55,'green')]:kiosk(x,-3.15,4.10,3.0,c)
    group('MarketStalls',shell)
    marker('Sign',0,-1.62,2.30);marker('PartsCounter',-4.55,-1.30,0);marker('GoodsCounter',0,-1.30,0);marker('TraderCounter',4.55,-1.30,0)
    def stock():
        # original spare parts, audio units, household goods, and a jewellery display
        for i in range(3):tyre(-5.75,-1.94,.27+i*.14,.28)
        for i in range(2):
            x=-4.85+i*.75;b('Battery',x,-1.76,1.13,.45,.30,.23,M['dark'],.018)
            for dx in [-.12,.12]:rod('Terminal',x+dx,-1.76,1.27,.045,.045,M['metal'],segments=8)
        for i in range(3):
            x=-.93+i*.67;b('Stereo',x,-1.77,1.10,.48,.23,.17,M['dark'],.018)
            b('Stereo_display',x,-1.64,1.12,.26,.022,.065,M['glass'])
            rod('Knob',x-.15,-1.63,1.10,.041,.025,M['metal'],'y',8)
        for i in range(4):
            x=3.45+i*.58;b('Goods_box',x,-1.78,1.10,.42,.29,.15,M['cloth'])
            for j in range(5):rod('Jewellery_link',x-.14+j*.065,-1.79,1.20,.045,.022,M['gold'],segments=8)
        for i in range(3):b('Crate',-5.8+i*.56,-.63,.24,.46,.49,.42,M['cardboard'],.015)
        for x in [-5.55,5.55]:
            b('Sale_table',x,.04,.65,1.25,.68,.12,M['metal'])
            for xx in [x-.48,x+.48]:
                for z in [-.19,.25]:b('Table_leg',xx,z,.32,.075,.075,.60,M['dark'])
            for i in range(3):b('Merchandise',x-.40+i*.40,.04,.80,.30,.25,.18,M[['red','blue','cardboard'][i]],.012)
    group('MarketGoods',stock)
    def yard():
        parking(-6.3,2.64,2)
        # leave the central entry and front circulation clear
        for i in range(2):bollard(5.2+i*.9,-.85)
        fence_segment(-6.75,-4.75,6.75,-4.75)
    group('MarketYard',yard)
def recycler(data):
    def building():
        # Deep industrial hall with real open receiving bay and two roof monitor sections.
        x,z,w,d,h=-4.8,-2.8,13.2,5.4,3.8;fr=z+d/2;bk=z-d/2
        b('Hall_floor',x,z,.12,w,d,.16,M['concrete'])
        b('Hall_back',x,bk+.14,h/2,w,.28,h,M['wall'])
        for xx in [x-w/2+.14,x+w/2-.14]:b('Hall_side',xx,z,h/2,.28,d,h,M['wall'])
        for xx in [-9.7,-5.7,-1.7,1.55]:b('Hall_column',xx,fr-.10,h/2,.32,.28,h,M['blue'])
        for xx in [-7.7,-3.7,.1]:
            b('Hall_lintel',xx,fr-.10,3.47,3.7,.28,.66,M['wall'])
            b('Portal_header',xx,fr+.04,3.13,3.7,.15,.15,M['blue'])
        shutters(-7.7,fr-.11,3.45,3.00)
        b('Raised_door',-3.7,fr-.16,2.9,3.45,.12,.33,M['metal'])
        b('Raised_door',.1,fr-.16,2.9,3.30,.12,.33,M['metal'])
        roof('Industrial_roof',x,z,w+.32,d+.3,h,.78,M['roof'])
        b('Monitor',-4.8,-3.0,4.50,5.2,.9,.42,M['blue'],.025)
        for i in range(5):b('Monitor_glass',-6.8+i, -2.52,4.50,.80,.035,.25,M['glass'])
        rod('Exhaust_stack',.15,-3.5,4.75,.28,2.1,M['metal'],segments=12)
    group('ProcessingHall',building);marker('Sign',-4.8,.12,3.50)
    def machinery():
        # recognizable hopper and inclined conveyor with belt, supports and roller drums
        x,z=6.9,-2.6
        rings=[]
        for ww,dd,h in [(2.4,2.2,.35),(2.4,2.2,1.10),(3.45,3.15,2.85),(3.45,3.15,3.15)]:
            rings.append([v(x+dx*ww/2,z+dz*dd/2,h) for dx,dz in [(-1,-1),(1,-1),(1,1),(-1,1)]])
        verts=sum(rings,[]);faces=[]
        for i in range(3):
            for j in range(4):faces.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
        mesh('Hopper',verts,faces,M['yellow'])
        b('Hopper_dark',x,z,.38,2.28,2.08,.08,M['dark'])
        for xx in [5.8,8.0]:
            for zz in [-3.6,-1.6]:b('Hopper_leg',xx,zz,.52,.24,.24,1.05,M['dark'])
        # conveyor running from front sorting point toward rear hopper
        for xx in [8.9,10.4]:stick('Conveyor_rail',(xx,1.15,.72),(xx,-3.4,3.45),.18,M['blue'])
        q=b('Conveyor_belt',9.65,-1.13,2.09,1.35,5.31,.16,M['dark'])
        q.rotation_euler.x=math.atan2(2.73,4.55)
        for zz,hh in [(1.15,.72),(-3.4,3.45)]:
            rod('Roller',9.65,zz,hh,.19,1.52,M['metal'],'x',12)
        for zz,hh in [(0,.75),(-2.2,2.08)]:
            for xx in [8.95,10.35]:b('Conveyor_support',xx,zz,hh/2,.19,.19,hh,M['dark'])
    group('RecyclingEquipment',machinery)
    def sorting():
        # four public drop-off bins, visually differentiated. Open tops and sorted contents.
        for i,(color,goods) in enumerate([('green','glass'),('blue','plastic'),('yellow','metal'),('rust','paper')]):
            x=-9.2+i*3.0;z=2.2
            b('Bin_floor',x,z,.16,2.48,1.85,.22,M[color])
            for xx in [x-1.18,x+1.18]:b('Bin_wall',xx,z,.68,.12,1.85,1.1,M[color])
            b('Bin_back',x,z-.86,.68,2.38,.12,1.1,M[color])
            b('Bin_front',x,z+.86,.39,2.38,.12,.58,M[color])
            if goods in ['glass','plastic']:
                for j in range(5):bottle(x-.79+j*.34,z,.30,'green' if goods=='glass' else 'blue')
            else:
                for j in range(4):b('Sorted_resource',x-.77+j*.47,z,.37+j*.025,.40,.65,.22,M['metal'] if goods=='metal' else M['cardboard'],.012)
            marker('Dropoff_'+goods,x,z+1.25,0)
        # receiving scale and clear truck apron on right
        b('TruckScale',7.0,3.45,.083,3.7,4.5,.095,M['metal'])
        for xx in [5.25,8.75]:b('Scale_mark',xx,3.45,.141,.07,4.4,.015,M['yellow'])
        marker('TruckUnload',7,3.45,0)
        fence_segment(-11.7,-5.8,11.7,-5.8)
        fence_segment(-11.7,-5.8,-11.7,5.7)
    group('ResourceSorting',sorting)
def coop(data):
    def garages():
        # Six full-depth rear bays plus four offset front bays; all fronts face the camera.
        for row,xs,z in [(0,[-10,-6,-2,2,6,10],-6.3),(1,[-10,-6,-2,2],3.8)]:
            for i,x in enumerate(xs):
                w,d,h=3.74,4.65,2.7;fr=z+d/2;bk=z-d/2
                col=['brick','wall','concrete','brick','wall','brick'][i]
                door=['blue','rust','green','metal','red','dark'][i]
                b('Garage_floor',x,z,.105,w,d,.13,M['concrete'])
                b('Garage_back',x,bk+.09,h/2,w,.18,h,M[col])
                for xx in [x-w/2+.09,x+w/2-.09]:b('Garage_side',xx,z,h/2,.18,d,h,M[col])
                b('Garage_header',x,fr-.09,2.52,w,.18,.36,M[col])
                open_bay=(row==0 and i in (1,4)) or (row==1 and i==3)
                if open_bay:
                    b('Raised_door',x,fr-.12,2.29,w-.32,.10,.26,M[door])
                    b('Workbench',x,z-1.75,.65,1.7,.45,.95,M['dark'])
                    for j in range(2):tyre(x-1.12,z-1.25,.25+j*.15,.27)
                else:shutters(x,fr-.1,w-.32,2.24,door)
                roof('Garage_roof',x,z,w+.13,d+.13,h,.15+(i%3)*.10,M['roof'] if i%2 else M['rust'])
                b('Roof_gutter',x,fr+.07,h-.02,w+.1,.075,.075,M['metal'])
                marker('Garage_%d_%d'%(row+1,i+1),x,fr+.25,0)
    group('GarageRows',garages)
    def meeting():
        # central aisle plus larger open meeting area right of front row.
        parking(4.7,5.9,3,2.55)
        for xx in [5.2,10.6]:
            b('Canopy_post',xx,-.25,1.3,.12,.12,2.5,M['dark'])
            b('Canopy_post',xx,1.6,1.3,.12,.12,2.5,M['dark'])
        roof('Meeting_canopy',7.9,.65,5.7,2.1,2.50,.24,M['blue'])
        b('Bench',7.9,.65,.52,3.6,.45,.15,M['cardboard'],.015)
        for xx in [6.3,9.5]:b('Bench_leg',xx,.65,.25,.10,.30,.46,M['dark'])
        for j in range(3):rod('Barrel',-12.5,-1.2+j*.64,.42,.26,.78,M[['blue','rust','dark'][j]],segments=12)
        for j in range(3):tyre(12.4,-1.8,.18+j*.14,.32)
        fence_segment(-13.65,-8.7,13.65,-8.7)
        fence_segment(-13.65,-8.7,-13.65,-.7)
        fence_segment(13.65,-8.7,13.65,8.7)
    group('MeetingYard',meeting);marker('Sign',2,-3.92,2.53);marker('RaceMeet',7.9,2.3,0);marker('TuningBay',6,-3.7,0);marker('QuestMeet',-6,-1.2,0)
for name,fn in [('parts_market_lv5',market),('recycling_plant_lv5',recycler),('garage_coop_lv5',coop)]:
    reset();palette();data=layouts[name];base(data);fn(data)
    bpy.context.view_layer.update()
    # all geometry apart from approach must fit the plot, with small numerical margin.
    for o in bpy.context.scene.objects:
        if o.type!='MESH' or o.name=='Driveway':continue
        for p in o.data.vertices:
            q=o.matrix_world@p.co
            assert abs(q.x)<=data['width']/2+.03 and abs(q.y)<=data['depth']/2+.03,(name,o.name,tuple(q))
    export(name,{'kind':'business_territory','level':5,'origin':data['origin'],'yaw':35,'area_m2':data['area_m2'],'road_clearance_m':data['road_clearance_m'],'entry':data['entry'],'provenance':'Original Blender-authored geometry; no imported third-party resources','status':'prototype geometry; no final textures'})
    expected=[o.name for o in bpy.context.scene.objects if o.type in ('MESH','EMPTY')]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    assert 'FINISHED' in bpy.ops.import_scene.gltf(filepath=str(out/(name+'.glb')))
    for key in expected:assert bpy.data.objects.get(key) is not None,(name,key)
    print('DISTRICT_BLENDER_OK',name)
(out/'districts_manifest.json').write_text(json.dumps(report,indent=2))
print('DISTRICTS_BLENDER_OK 3')
