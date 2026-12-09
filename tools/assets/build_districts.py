"""010: full pedestrian market, organic cooperative, industrial plant and railway. Original geometry."""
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
    pedestrian=len(data['entries'])>1 and 'wash_plan' not in data
    surface("SitePaving",data['site'],.038,M['concrete'] if pedestrian else M['yard'])
    surface("PedestrianAccess" if pedestrian else "Driveway",data['driveway'],.137 if pedestrian else .145,M['concrete'])
    marker("Entry",*data['entry'],0)
    if pedestrian:
        for i,p in enumerate(data['entries'],1):marker("PedestrianEntry"+str(i),*p,0)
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
    # Compact permanent parts-market hall: detailed real geometry, pedestrian frontage.
    def shell():
        b('Market_floor',0,0,.13,12,8,.24,M['concrete'],.025)
        b('Back_wall',0,-3.87,1.70,12,.26,3.40,M['wall'])
        for x in (-5.87,5.87):
            b('Side_wall',x,-.8,1.70,.26,6.2,3.4,M['wall'])
            b('Side_pier',x,3.12,1.70,.26,1.76,3.4,M['brick'])
        for x in (-5.75,-1.30,1.30,5.75):
            b('Front_pier',x,3.86,1.70,.38,.28,3.4,M['brick'])
        for x in (-3.55,3.55):
            b('Window_base',x,3.86,.42,4.05,.26,.84,M['wall'])
            b('Window_frame',x,3.87,1.82,4.05,.19,1.95,M['dark'])
            for dx in (-1.32,0,1.32):
                b('Shop_glazing',x+dx,4.00,1.82,1.24,.035,1.74,M['glass'])
                b('Window_highlight',x+dx,4.023,2.47,1.18,.012,.06,M['metal'])
        b('Entry_header',0,3.86,3.03,2.62,.28,.74,M['brick'])
        b('Front_fascia',0,3.94,3.30,12,.36,.48,M['brick'])
        b('Roof',0,0,3.51,12.40,8.40,.26,M['dark'],.035)
        for x in (-6.10,6.10):
            b('Parapet',x,0,3.80,.16,8.3,.36,M['wall'])
        for z in (-4.10,4.10):
            b('Parapet',0,z,3.80,12.20,.16,.36,M['wall'])
        b('Sign_board',0,4.20,3.61,4.55,.18,.84,M['rust'],.03)
        # Striped fabric canopies over two display windows.
        for x in (-3.55,3.55):
            for i in range(10):
                b('Awning_stripe',x-1.80+i*.40,4.59,2.68,.40,1.06,.10,M['yellow' if i%2==0 else 'white'],.01)
                b('Awning_valance',x-1.80+i*.40,5.10,2.58,.40,.06,.20,M['yellow' if i%2==0 else 'white'])
            for dx in (-1.85,1.85):
                stick('Awning_brace',(x+dx,4.0,2.29),(x+dx,5.05,2.63),.055,M['metal'])
    group('MarketStalls',shell)
    marker('Sign',0,4.31,3.62)
    for key,x in [('PartsCounter',-3.5),('GoodsCounter',3.5),('TraderCounter',0)]:
        marker(key,x,5.72,0)
    def roof_details():
        b('Skylight_frame',0,-.55,3.80,4.15,2.15,.22,M['metal'])
        for x in (-1.45,0,1.45):
            for z in (-1.04,-.05):
                b('Skylight_glass',x,z,3.93,1.33,.89,.06,M['glass'])
        for x,z in [(-4.4,-2.4),(4.4,-2.4),(4.4,2.1)]:
            b('HVAC_base',x,z,3.75,1.22,.91,.18,M['metal'])
            b('HVAC_unit',x,z,4.04,1.06,.77,.50,M['metal'],.035)
            rod('Fan_grille',x,z,4.31,.27,.035,M['dark'],segments=12)
            for i in range(5):b('Vent_slit',x-.32+i*.16,z+.40,4.02,.08,.018,.30,M['dark'])
    group('MarketRoofDetails',roof_details)
    def stock():
        for x in (-4.4,-3.25,3.25,4.4):
            b('Display_crate',x,5.42,.37,.98,.66,.65,M['cardboard'])
            for j in range(3):
                if x<0:tyre(x-.30+j*.30,5.42,.84,.14)
                else:b('Parts_box',x-.30+j*.30,5.42,.79,.25,.36,.21,M[['blue','red','metal'][j]])
        for x in (-5.2,5.2):
            b('Planter',x,5.64,.24,.68,.68,.44,M['brick'])
            rod('Foliage',x,5.64,.58,.30,.34,M['green'],segments=8)
        for x in (-2.0,2.0):
            rod('Bollard',x,5.80,.35,.07,.66,M['dark'],segments=8)
    group('MarketGoods',stock)
    def tents():
        for i,(x,z) in enumerate(data['rows']):
            kind=i%3
            color=['blue','red','purple'][kind]
            w,d,h=2.65,2.4,2.23
            for dx in (-1.20,1.20):
                for dz in (-1.08,1.08):
                    b('Tent_pole',x+dx,z+dz,h/2,.085,.085,h,M['metal'])
            for j in range(6):
                xx=x-w/2+(j+.5)*w/6
                roof('Canvas_strip',xx,z,w/6,d,h,.24,M[color if j%2==0 else 'white'])
            b('Tent_counter',x,z+.72,.88,2.31,.65,.15,M['cardboard'])
            for dx in (-.96,.96):
                b('Counter_leg',x+dx,z+.72,.43,.09,.46,.86,M['metal'])
            if kind==0:
                for j in range(3):tyre(x-.69+j*.69,z+.72,1.04,.24)
                b('Battery',x,z-.32,.43,.51,.46,.36,M['dark'])
            elif kind==1:
                for j in range(3):
                    xx=x-.70+j*.70
                    b('Stereo',xx,z+.72,1.09,.49,.30,.27,M['dark'])
                    b('Screen',xx,z+.89,1.13,.37,.025,.13,M['glass'])
            else:
                for j in range(4):
                    xx=x-.81+j*.54
                    b('Display_tray',xx,z+.72,1.00,.44,.38,.07,M['cloth'])
                    for k in range(3):rod('Jewellery',xx-.12+k*.12,z+.72,1.055,.052,.025,M['gold'],segments=8)
            marker('MarketTent'+str(i+1),x,z,0)
    group('MarketTents',tents)

def transform_group(o,scale,shift):
    # join() applies all transforms, so vertices are already in the compound frame.
    for p in o.data.vertices:
        p.co.x=p.co.x*scale[0]+shift[0]
        p.co.y=p.co.y*scale[1]-shift[1]
        p.co.z=p.co.z*scale[2]+shift[2]
    o.data.update()
def move_anchor(name,scale,shift):
    o=bpy.data.objects.get(name)
    if o:
        o.location.x=o.location.x*scale[0]+shift[0]
        o.location.y=o.location.y*scale[1]-shift[1]
        o.location.z=o.location.z*scale[2]+shift[2]
def recycler(data):
    def building():
        # Tall factory, brick piers, industrial glazing, loading portals and stacks.
        x,z,w,d,h=-4.8,-2.8,13.2,5.4,7.1;fr=z+d/2;bk=z-d/2
        b('Hall_floor',x,z,.12,w,d,.16,M['concrete'])
        b('Hall_back',x,bk+.14,h/2,w,.28,h,M['brick'])
        for xx in [x-w/2+.14,x+w/2-.14]:b('Hall_side',xx,z,h/2,.28,d,h,M['brick'])
        for xx in [-11.2,-7.2,-3.2,1.55]:b('Masonry_pier',xx,fr-.10,h/2,.44,.38,h,M['brick'])
        for xx in [-9.2,-5.2,-.95]:
            b('Gate_lintel',xx,fr-.10,5.75,3.55,.28,2.70,M['brick'])
            for dx in [-1.77,1.77]:b('Gate_frame',xx+dx,fr+.03,2.14,.13,.20,4.27,M['blue'])
            b('Gate_header',xx,fr+.03,4.33,3.62,.20,.20,M['blue'])
            # clerestory window band, inset mullions
            b('Clerestory_frame',xx,fr+.065,6.10,3.10,.11,1.20,M['metal'])
            for j in range(3):b('Window',xx-.99+j*.99,fr+.132,6.10,.91,.035,1.01,M['glass'])
        shutters(-9.2,fr-.08,3.30,4.12)
        shutters(-5.2,fr-.08,3.30,4.12,'blue')
        b('Raised_gate',-.95,fr-.10,4.00,3.28,.13,.32,M['metal'])
        b('Sign_fascia',-4.8,fr+.15,4.80,8.0,.13,.64,M['blue'])
        roof('Industrial_roof',x,z,w+.32,d+.3,h,1.12,M['roof'])
        b('Roof_monitor',-4.8,-3.1,8.20,7.5,1.15,.62,M['blue'],.025)
        for i in range(6):b('Monitor_glass',-7.7+i*1.12,-2.49,8.22,.91,.04,.39,M['glass'])
        for xx,hh in [(-9.0,12.6),(-1.3,11.0)]:
            # Segmented smokestack taper, rim and cap; open smoke anchor.
            rod('Stack_base',xx,-4.05,6.85,.56,1.1,M['brick'],segments=16)
            rings=[]
            for rad,high in [(.49,7.0),(.46,8.5),(.36,hh-.38),(.37,hh)]:
                rings.append([v(xx+rad*cos(2*pi*i/16),-4.05+rad*sin(2*pi*i/16),high) for i in range(16)])
            loft('Chimney',rings,M['brick'])
            rod('Stack_rim',xx,-4.05,hh-.11,.47,.22,M['metal'],segments=16)
            rod('Stack_mouth',xx,-4.05,hh+.01,.33,.035,M['dark'],segments=16)
            marker('Smoke'+('1' if xx< -5 else '2'),xx,-4.05,hh+.11)
    hall=group('ProcessingHall',building);marker('Sign',-4.8,.18,4.81)
    transform_group(hall,(1.40,1.65,1.19),(0,4.1,0))
    for key in ['Sign','Smoke1','Smoke2']:move_anchor(key,(1.40,1.65,1.19),(0,4.1,0))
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
    equipment=group('RecyclingEquipment',machinery)
    transform_group(equipment,(1.30,1.25,1.18),(0,4.1,0))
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
    stock=group('ResourceSorting',sorting)
    transform_group(stock,(1.20,1.0,1.0),(0,9.0,0))
    for key in ['Dropoff_glass','Dropoff_plastic','Dropoff_metal','Dropoff_paper','TruckUnload']:move_anchor(key,(1.20,1.0,1.0),(0,9.0,0))
    def cranes():
        for i,(x,zc) in enumerate([(-9,-11),(4,-11)]):
            for zz in [zc-3.1,zc+3.1]:
                for xx in [x-1.25,x+1.25]:
                    b('Crane_foot',xx,zz,.20,.75,.65,.36,M['dark'])
                    stick('Crane_leg',(xx,zz,.38),(x+(-.78 if xx<x else .78),zz,5.8),.32,M['yellow'])
                stick('Crane_brace',(x-1.25,zz,.75),(x+.78,zz,4.7),.12,M['dark'])
                stick('Crane_brace',(x+1.25,zz,.75),(x-.78,zz,4.7),.12,M['dark'])
            for xx in [x-.82,x+.82]:b('Crane_bridge',xx,zc,6.15,.42,7.0,.62,M['yellow'],.025)
            for zz in [zc-2.7,zc+2.7]:b('Bridge_end',x,zz,6.15,2.0,.35,.55,M['yellow'])
            b('Crane_trolley',x,zc+1.15,5.88,1.42,1.0,.43,M['dark'])
            stick('Hoist_cable',(x,zc+1.15,5.66),(x,zc+1.15,4.55),.055,M['dark'])
            b('Grab',x,zc+1.15,4.42,.73,.75,.30,M['metal'],.035)
            marker('RailLoad'+str(i+1),x,zc,0)
        for i in range(5):
            for j in range(2):b('Finished_bale',-12+i*2.7,-6.8+j*.9,.47,1.23,.81,.82,M[['metal','green','cardboard','blue'][i%4]],.035)
    group('LoadingCranes',cranes)
    def perimeter():
        # A single opaque corrugated-metal placeholder panel per perimeter segment;
        # deduplicate posts at shared vertices and avoid dozens of bevelled rail pieces.
        posts=set()
        for a,c in data['fence']:
            dx,dz=c[0]-a[0],c[1]-a[1]
            length=math.hypot(dx,dz)
            n=max(1,math.ceil(length/2.5))
            for i in range(n+1):
                t=i/n;x=a[0]+dx*t;z=a[1]+dz*t
                key=(round(x,3),round(z,3))
                if key not in posts:
                    posts.add(key);b('Factory_fence_post',x,z,.88,.12,.12,1.72,M['dark'])
            o=b('Factory_fence_panel',(a[0]+c[0])/2,(a[1]+c[1])/2,.85,length,.075,1.55,M['metal'])
            o.rotation_euler.z=-math.atan2(dz,dx)
        ex,ez=data['entry']
        for xx in [ex-3.0,ex+3.0]:b('Gate_pier',xx,ez-.55,1.35,.38,.38,2.65,M['brick'])
        # Open gate leaves, truck clearance unrestricted.
        for xx in [ex-3.05,ex+3.05]:
            b('Gate_leaf',xx,ez-1.7,1.20,.12,2.1,2.35,M['blue'])
        marker('FactoryGate',ex,ez,0)
    group('FactoryFence',perimeter)
def coop(data):
    def garages():
        counts={1:0,2:0}
        for row,x,z in data['rows']:
            i=counts[row];counts[row]+=1
            w,d,h=3.74,4.65,2.7;fr=z+d/2;bk=z-d/2
            col=['brick','wall','concrete','brick','wall','brick'][i%6]
            door=['blue','rust','green','metal','red','dark'][i%6]
            b('Garage_floor',x,z,.105,w,d,.13,M['concrete'])
            b('Garage_back',x,bk+.09,h/2,w,.18,h,M[col])
            for xx in [x-w/2+.09,x+w/2-.09]:b('Garage_side',xx,z,h/2,.18,d,h,M[col])
            b('Garage_header',x,fr-.09,2.52,w,.18,.36,M[col])
            if i in (1,4):
                b('Raised_door',x,fr-.12,2.29,w-.32,.10,.26,M[door])
                b('Workbench',x,z-1.75,.65,1.7,.45,.95,M['dark'])
                tyre(x-1.12,z-1.25,.25,.27)
            else:shutters(x,fr-.1,w-.32,2.24,door)
            roof('Garage_roof',x,z,w+.13,d+.13,h,.15+(i%3)*.10,M['roof'] if i%2 else M['rust'])
            b('Roof_gutter',x,fr+.07,h-.02,w+.1,.075,.075,M['metal'])
            marker('Garage_%d_%d'%(row,i+1),x,fr+.25,0)
    group('GarageRows',garages)
    # Irregular waterfront meeting area follows the actual parcel, not a rectangular island.
    surface('MeetingCourt',data['meeting'],.052,M['yard'])
    def meeting():
        # Open assembly court with furniture concentrated at its sides.
        for xx in [17.0,22.0]:
            for zz in [10.0,13.2]:b('Canopy_post',xx,zz,1.3,.14,.14,2.5,M['dark'])
        roof('Meeting_canopy',19.5,11.6,5.35,3.55,2.50,.24,M['blue'])
        b('Bench',19.5,11.6,.52,3.6,.45,.15,M['cardboard'],.015)
        for xx in [18,21]:b('Bench_leg',xx,11.6,.25,.10,.30,.46,M['dark'])
        for j in range(4):rod('Barrel',-9.0,14.2+j*.64,.42,.26,.78,M[['blue','rust','dark','metal'][j]],segments=12)
        for j in range(3):tyre(21.3,16.8,.18+j*.14,.32)
        for x,z in [(-9,3.0),(-8,10),(15,9),(20,18),(5,24)]:
            rod('Yard_lamp',x,z,1.7,.075,3.35,M['dark'],segments=8)
            b('Lamp_head',x,z,3.36,.55,.26,.15,M['white'])
        # Low barriers away from the access mouths; don't enclose the coastal activity area.
        fence_segment(-5,25,9,25)
        fence_segment(18,19,21,16)
    group('MeetingYard',meeting)
    marker('Sign',-4,-9.6,2.53);marker('RaceMeet',8,19,0);marker('TuningBay',4,-9.4,0);marker('QuestMeet',-13,15,0);marker('StoryCourt',2,16,0)
def wash(data):
    center=data['wash_plan']['center'];angle=math.radians(data['wash_plan']['angle'])
    def place(x,z):
        return center[0]+math.cos(angle)*x-math.sin(angle)*z,center[1]+math.sin(angle)*x+math.cos(angle)*z
    before=set(bpy.context.scene.objects)
    def canopy():
        # Shared thin metal roof, three open-ended wash lanes, exposed uprights.
        for xx in [-4.75,-1.58,1.58,4.75]:
            for zz in [-2.98,2.98]:b('Wash_column',xx,zz,1.62,.15,.15,3.20,M['blue'])
            b('Low_splash_partition',xx,0,.60,.075,4.8,1.15,M['glass'])
        b('Canopy_roof',0,0,3.30,9.78,6.35,.17,M['blue'],.025)
        for zz in [-3.10,3.10]:
            b('Canopy_fascia',0,zz,3.23,9.78,.11,.44,M['blue'])
            b('Fascia_stripe',0,zz+(.065 if zz>0 else -.065),3.12,9.62,.025,.10,M['white'])
        for i,xx in enumerate([-3.16,0,3.16],1):
            b('Drain_channel',xx,0,.075,.22,5.75,.025,M['dark'])
            for j in range(13):b('Drain_grate',xx,-2.65+j*.44,.092,.29,.07,.022,M['metal'])
            b('Control_panel',xx+1.30,-.95,1.18,.22,.48,1.20,M['blue'],.018)
            b('Panel_screen',xx+1.30,-.696,1.51,.15,.025,.25,M['glass'])
            stick('Boom_arm',(xx+1.4,-1.0,2.80),(xx,-.2,2.80),.08,M['metal'])
            stick('Hose',(xx,-.2,2.80),(xx+.7,-.1,1.28),.035,M['dark'])
            stick('Wash_lance',(xx+.7,-.1,1.28),(xx+1.0,-.1,.8),.05,M['metal'])
            marker('WashBay'+str(i),xx,0,0)
    group('WashCanopy',canopy)
    def equipment():
        b('Equipment_room',6.02,-1.25,1.38,2.30,3.65,2.72,M['wall'],.025)
        b('Equipment_roof',6.02,-1.25,2.82,2.58,3.90,.20,M['roof'])
        b('Equipment_door',6.02,.60,1.09,.94,.06,2.05,M['blue'])
        b('Vent',6.02,.61,2.35,1.35,.05,.33,M['metal'])
        for j in range(5):b('Vent_slit',5.50+j*.26,.65,2.35,.10,.018,.22,M['dark'])
        for zz in [1.32,2.46]:
            rod('Vacuum_body',6.02,zz,.78,.28,1.40,M['blue'],segments=10)
            rod('Vacuum_cap',6.02,zz,1.49,.34,.15,M['metal'],segments=10)
            stick('Vacuum_hose',(6.02,zz,1.33),(6.58,zz,.85),.045,M['dark'])
        marker('Vacuum',5.45,2.1,0);marker('EquipmentRoom',6.02,1.0,0)
    group('WashEquipment',equipment)
    marker('Sign',0,3.20,3.27)
    # Two distinct marked 2.6 x 5.1 m drying stalls, outside the wash lanes.
    from mathutils import Matrix
    for i,(px,pz,pa) in enumerate(data['wash_plan']['drying'],1):
        previous=set(bpy.context.scene.objects)
        def drying_lines():
            for x in (-1.25,1.25):b('Drying_line',x,0,.062,.07,5.0,.019,M['white'])
            b('Drying_end',0,-2.48,.062,2.50,.075,.019,M['white'])
            # Yellow corner accents distinguish drying from the wash lane.
            for x in (-1.05,1.05):
                b('Drying_corner',x,-2.34,.075,.25,.22,.02,M['yellow'])
        group('DryingMarkings'+str(i),drying_lines)
        marker('DryingParking'+str(i),0,0,0)
        P=Matrix.Translation((px,-pz,0))@Matrix.Rotation(-math.radians(pa),4,'Z')
        for o in set(bpy.context.scene.objects)-previous:o.matrix_world=P@o.matrix_world
    # Rotate and move the actual meshes and anchors in the parcel's local coordinate frame.
    from mathutils import Matrix
    T=Matrix.Translation((center[0],-center[1],0))@Matrix.Rotation(-angle,4,'Z')
    for o in set(bpy.context.scene.objects)-before:o.matrix_world=T@o.matrix_world
    for i,p in enumerate(data['entries'],1):marker('VehicleAccess'+str(i),*p,0)
for name,fn in [('parts_market_lv5',market),('recycling_plant_lv5',recycler),('garage_coop_lv5',coop),('car_wash_lv5',wash)]:
    reset();palette();data=layouts[name];base(data);fn(data)
    bpy.context.view_layer.update()
    # Exact parcel containment (including concave sides), not only a bounding rectangle.
    def inside(x,z):
        ring=data['outline'];ok=False
        for a,b in zip(ring,ring[1:]):
            dx=b[0]-a[0];dz=b[1]-a[1]
            t=max(0,min(1,((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz or 1)))
            if math.hypot(x-a[0]-t*dx,z-a[1]-t*dz)<.06:return True
            if (a[1]>z)!=(b[1]>z) and x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0]:ok=not ok
        return ok
    for o in bpy.context.scene.objects:
        if o.type!='MESH' or o.name in ('Driveway','PedestrianAccess'):continue
        for p in o.data.vertices:
            q=o.matrix_world@p.co
            assert inside(q.x,-q.y),(name,o.name,tuple(q))
    export(name,{'kind':'business_territory','level':5,'origin':data['origin'],'yaw':data['yaw'],'area_m2':data['area_m2'],'road_clearance_m':data['road_clearance_m'],'entry':data['entry'],'provenance':'Original Blender-authored geometry; no imported third-party resources','status':'prototype geometry; no final textures',**({'wash_plan':data['wash_plan']} if name=='car_wash_lv5' else {})})
    expected=[o.name for o in bpy.context.scene.objects if o.type in ('MESH','EMPTY')]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    assert 'FINISHED' in bpy.ops.import_scene.gltf(filepath=str(out/(name+'.glb')))
    for key in expected:assert bpy.data.objects.get(key) is not None,(name,key)
    print('DISTRICT_BLENDER_OK',name)
# Rail bed, continuous twin rail strips and sleepers, all in world metres.
reset();palette()
rail=layouts['railway'];pts=rail['points']
surface('Ballast',rail['ballast'],.03,M['concrete'])
def rails():
    for side in (-1,1):
        vv=[];ff=[]
        for i,p in enumerate(pts):
            a=pts[max(0,i-1)];c=pts[min(len(pts)-1,i+1)];dx,dz=c[0]-a[0],c[1]-a[1];n=math.hypot(dx,dz);nx,nz=-dz/n,dx/n
            for off,h in [(-.045,.10),(.045,.10),(.045,.20),(-.045,.20)]:
                vv.append(v(p[0]+nx*(side*.76+off),p[1]+nz*(side*.76+off),h))
        for i in range(len(pts)-1):
            for j in range(4):ff.append((4*i+j,4*i+(j+1)%4,4*(i+1)+(j+1)%4,4*(i+1)+j))
        ff.extend([(0,3,2,1),tuple(range(4*(len(pts)-1),4*len(pts)))])
        mesh('Rail',vv,ff,M['metal'])
    for i,p in enumerate(pts[:-1]):
        a=pts[max(0,i-1)];c=pts[i+1];ang=math.atan2(c[1]-a[1],c[0]-a[0])
        o=b('Sleeper',p[0],p[1],.072,.22,2.35,.105,M['dark'])
        o.rotation_euler.z=-ang
group('Track',rails)
# Separate railroad tunnel: real open arch, inner shell and hillside covering the track.
px,pz=rail['portal']
def tunnel():
    N=12
    inner=[(-2.60,0),(-2.60,2.65)]+[(2.60*cos(pi-i*pi/N),2.65+2.60*sin(pi-i*pi/N)) for i in range(1,N+1)]+[(2.60,0)]
    outer=[(-3.35,0),(-3.35,2.65)]+[(3.35*cos(pi-i*pi/N),2.65+3.35*sin(pi-i*pi/N)) for i in range(1,N+1)]+[(3.35,0)]
    n=len(inner)
    def ring(coords,x):return [v(x,pz+z,h) for z,h in coords]
    verts=ring(inner,px)+ring(outer,px)+ring(inner,px+26)
    fs=[(i,i+1,n+i+1,n+i) for i in range(n-1)]+[(i,2*n+i,2*n+i+1,i+1) for i in range(n-1)]
    mesh('RailTunnelPortal',verts,fs,[M['concrete'],M['dark']],[0]*(n-1)+[1]*(n-1))
    b('TunnelDarkEnd',px+29,pz,2.7,.25,5.2,5.4,M['dark'])
    sections=[(0,7.0,6.6),(5,9.0,8.6),(14,10.0,9.7),(27,9.4,9.0),(32,8.5,8.0)]
    V=[];F=[]
    for dx,w,h in sections:
        V.extend([v(px+dx,pz+z,hh) for z,hh in [(-w,0),(-w*.74,h*.57),(-3.35,h*.88),(0,h),(3.35,h*.88),(w*.74,h*.57),(w,0)]])
    for i in range(len(sections)-1):
        for j in range(6):F.append((7*i+j,7*i+j+1,7*(i+1)+j+1,7*(i+1)+j))
    mesh('RailTunnelHill',V,F,M['wall'])
    for side in [-1,1]:
        pts=[v(px,pz+side*z,h) for z,h in [(3.35,0),(7,0),(5.18,3.76),(3.35,5.80),(3.35,2.65)]]
        mesh('PortalWing',pts,[(0,1,2,3,4)],M['brick'])
    arc=outer[1:-1]
    top=[(z,6.60-.79*abs(z)/3.35) for z,h in arc]
    mesh('PortalCrown',ring(arc,px)+ring(top,px),[(i,i+1,i+1+len(arc),i+len(arc)) for i in range(len(arc)-1)],M['wall'])
    marker('RailPortal',px,pz,0)
tunnel()
export('railway_010',{'kind':'railway','length_m':round(rail['length'],2),'gauge_m':1.52,'origin':[0,0],'status':'visual single-track route'})
# One locomotive and one wagon mesh, both centred at local origin, +X forward.
reset();palette()
def wheels(length):
    for x in [-length*.34,length*.34]:
        for z in [-.76,.76]:
            rod('Rail_wheel',x,z,.41,.25,.19,M['dark'],'y',12)
            rod('Hub',x,z+(.12 if z>0 else -.12),.41,.12,.045,M['metal'],'y',10)
    b('Chassis',0,0,.65,length,2.05,.26,M['dark'])
def loco():
    wheels(5.4)
    b('Engine_hood',.6,0,1.30,3.8,1.8,1.12,M['green'],.045)
    b('Cab',-1.65,0,1.65,1.58,2.12,1.78,M['green'],.04)
    b('Cab_roof',-1.65,0,2.59,1.74,2.26,.18,M['roof'],.03)
    for z in [-1.07,1.07]:b('Cab_window',-1.62,z,2.01,.92,.035,.68,M['glass'],.012)
    b('Front_window',-.84,0,2.10,.04,1.64,.62,M['glass'],.012)
    b('Nose_trim',2.52,0,1.13,.14,1.85,.42,M['yellow'],.018)
    for z in [-.55,.55]:rod('Headlamp',2.63,z,1.65,.14,.10,M['white'],'x',10)
    for x in [-2.78,2.78]:b('Coupler',x,0,.60,.28,.34,.19,M['metal'])
    for j in range(5):b('Engine_vent',-.3+j*.47,.917,1.28,.28,.025,.42,M['dark'])
l=group('Locomotive',loco)
transform_group(l,(1.22,1.0,1.25),(0,0,-.04))
def wagon():
    wheels(4.8)
    b('Wagon_floor',0,0,.87,4.80,2.13,.18,M['rust'])
    for z in [-1.06,1.06]:
        b('Wagon_wall',0,z,1.46,4.80,.14,1.05,M['rust'])
        for x in [-2.24,-1.15,0,1.15,2.24]:b('Rib',x,z*1.02,1.46,.13,.17,1.08,M['metal'])
    for x in [-2.33,2.33]:
        b('End_wall',x,0,1.46,.14,2.13,1.05,M['rust'])
        b('Coupler',x*1.10,0,.60,.35,.34,.18,M['metal'])
    for j in range(4):
        b('Resource_bale',-1.66+j*1.1,0,1.29,.89,1.73,.69,M[['metal','cardboard','green','blue'][j]],.035)
w=group('Wagon',wagon)
transform_group(w,(1.33,1.0,1.23),(0,0,-.035))
export('freight_train_010',{'kind':'rail_vehicle','locomotive_length_m':6.6,'wagon_length_m':6.4,'origin':[0,0],'status':'visual freight consist'})
for name,keys in [('railway_010',['Track','Ballast','RailTunnelPortal','RailPortal']),('freight_train_010',['Locomotive','Wagon'])]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    assert 'FINISHED' in bpy.ops.import_scene.gltf(filepath=str(out/(name+'.glb')))
    assert all(bpy.data.objects.get(k) is not None for k in keys)
    print('RAIL_BLENDER_OK',name)
(out/'districts_manifest.json').write_text(json.dumps(report,indent=2))
print('DISTRICTS_BLENDER_OK 4')
