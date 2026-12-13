"""Original GrandAutoLife architecture. Blender 4.5 -b -P tools/assets/build_business_levels.py
Run at repository root. Coordinates in metres, facade faces Godot +Z. One vertex-painted
mesh per building, shared tiled finish in Godot. L4 uses the original scene geometry.
"""
import bpy
from math import sin,cos,pi
from pathlib import Path
from mathutils import Vector
out=Path('GodotProject/world/levels').resolve()
out.mkdir(parents=True,exist_ok=True)
steel='263e52'; shadow='182935'; cream='f8e6bd'; white='fff6da'; grey='889698'
wood='a56340'; rust='b65334'; gold='ffb82e'; glass='397a97'; light='88d6db'
accents=dict(yard='ea932d',market='e84b38',service='ed6232',tyres='ffba22',
             wash='11b6db',fuel='e33632',storage='c36a37',rental='ffab19',
             garages='45879e',plant='3bac86',dealer='ed8a24',hostel='fa7651')

def solid(points,polys,color):
    start=len(verts)
    verts.extend((x,-z,y) for x,y,z in points)
    for face in polys:
        faces.append(tuple(start+i for i in face))
        paints.append(color)

def prism(contour,y,h,c,slope=0):
    # CCW in plan X/Z. In Blender the footprint is clockwise.
    n=len(contour)
    pts=[(x,y+j*h/2+slope*(x-contour[0][0]),z) for j in [-1,1] for x,z in contour]
    solid(pts,[list(range(n)),list(reversed(range(n,2*n)))]+
          [(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)],c)

def b(x,y,z,w,h,d,c,r=0,slope=0):
    l=x-w/2; a=x+w/2; u=z-d/2; v=z+d/2
    pts=[(l,u),(a,u),(a,v),(l,v)]
    if r:pts=[(l+r,u),(a-r,u),(a,u+r),(a,v-r),(a-r,v),(l+r,v),(l,v-r),(l,u+r)]
    prism(pts,y,h,c,slope)

def cyl(x,y,z,r,h,c,n=12):
    prism([(x+r*cos(2*pi*i/n),z+r*sin(2*pi*i/n)) for i in range(n)],y,h,c)

def window(x,y,z,w,h,count=3):
    b(x,y,z,w+.14,h+.14,.12,steel)
    for i in range(count):
        xx=x-w/2+(i+.5)*w/count
        b(xx,y,z+.065,w/count-.07,h,.04,glass if i%2 else '4a91a8')
        b(xx,y+h*.34,z+.09,w/count-.09,h*.13,.02,light)
    b(x,y-h/2-.08,z+.04,w+.24,.11,.25,cream)

def shutter(x,z,w,h,c):
    b(x,h/2,z,w,h,.14,shadow)
    for i in range(8):
        b(x,(i+.5)*h/8,z+.08,w-.17,h/8-.024,.08,c)
    b(x,.86,z+.14,.46,.085,.09,steel)
    if L>=3:window(x,h*.72,z+.14,w*.7,.32)

def walls(x,z,w,d,h):
    b(x,h/2,z-d/2+.1,w,h,.2,wall)
    for s in [-1,1]:
        xx=x+s*(w/2-.1)
        b(xx,h/2,z,.2,h,d,wall)
        b(xx,.27,z,.27,.54,d,steel)
        for k in range(4):b(xx,h*.5,z+(k/3-.5)*(d-.2),.29,h,.16,trim)

def roof(x,z,w,d,h,kind=0):
    # Salvaged corrugated sheet, standing seam, skylights, then a solar array.
    col=['', '96604a','547483','42637a','',steel][L]
    rise=(.17 if L==1 else .27)*w/2 if kind else 0
    if L==2:
        for i in [-1,1]:
            xx=x+i*w*.29
            yy=h+rise*.42
            cyl(xx,yy+.28,z-d*.25,.33,.79,steel)
            cyl(xx,yy+.55,z-d*.25,.37,.09,grey)
            cyl(xx,yy+.76,z-d*.25,.43,.12,cream)
        if not kind:
            b(x,h+.23,z,w*.32,.24,d*.36,grey,.1)
            for k in (-1,0,1):b(x+k*w*.1,h+.38,z,w*.09,.07,d*.32,glass)
    if kind:
        for i in [-1,1]:
            slope=-i*rise/(w/2)
            xx=x+i*w/4
            b(xx,h+(rise if i==1 else 0),z,w/2,.16,d,col,slope=slope)
            for k in range(int(w)):
                offset=k*.5
                b(x+i*offset,h+.09+rise+slope*i*offset,z,.06,.055,d,'c48965' if L==1 else grey)
        b(x,h+rise+.12,z,.2,.16,d+.05,trim)
        for side in (-1,1):
            for i in range(10):
                height=rise*(1-(i+.5)/10)
                for s in (-1,1):b(x+s*w*(i+.5)/20,h+height/2-.06,z+side*(d/2-.3),w/20,height+.12,.14,wall)
        return
    b(x,h,z,w,.24,d,col,.19)
    b(x,h-.16,z,w+.04,.13,d+.04,trim,.2)
    if L<=2:
        for i in range(int(w/.55)):b(x-w/2+.32+i*.55,h+.14,z,.045,.045,d-.18,grey if L==2 else 'bb8059')
        if L==1:b(x-w*.26,h+.135,z-d*.2,w*.23,.025,d*.35,'805140')
    else:
        for s in [-1,1]:
            b(x+s*(w/2-.12),h+.19,z,.13,.19,d-.34,trim)
            b(x,h+.19,z+s*(d/2-.12),w-.34,.19,.13,trim)
        for i in [-1,1]:
            xx=x+w*i*.205
            b(xx,h+.23,z,w*.32,.24,d*.46,grey,.1)
            for k in range(4):
                b(xx+w*.076*(k-1.5),h+.365,z,w*.068,.055,d*.42,glass if L==3 else '285696')
                if L==5:
                    for m in (-1,0,1):b(xx+w*.076*(k-1.5),h+.4,z+m*d*.106,w*.068,.018,.03,light)
        if L==5:
            for i in [-1,1]:
                cyl(x+i*w*.31,h+.35,z-d*.34,.38,.42,grey)
                cyl(x+i*w*.31,h+.57,z-d*.34,.31,.05,shadow)
                for k in [-1,0,1]:b(x+i*w*.31+k*.14,h+.61,z-d*.34,.05,.04,.48,grey)

def fascia(x,y,z,w):
    b(x,y,z,w,.75,.22,steel,.08)
    for s in [-1,1]:
        b(x+s*(w*.5-.16),y,z+.125,.18,.61,.05,accent)
    b(x,y-.36,z+.13,w-.1,.055,.07,gold if L<3 else white)

def office(x,y,z,w,d):
    if key!='garages':b(x,y-.265,z,w-.25,.53,d-.15,steel,.14)
    b(x,y+1.24,z,w,2.48,d,wall,.16)
    for i in [-1,1]:
        b(x+i*w*.21,y+2.74,z,w*.36,.16,d*.66,grey,.09)
        for k in range(3):b(x+i*w*.21+(k-1)*w*.11,y+2.84,z,w*.1,.05,d*.59,'275589')
    window(x,y+1.27,z+d/2,w-.54,1.52,max(2,int(w/1.3)))
    for s in [-1,1]:b(x+s*w/2,y+1.25,z,.05,1.65,d*.79,glass)
    b(x,y+2.55,z,w+.42,.28,d+.42,steel,.2)
    b(x,y+2.38,z,w+.44,.12,d+.44,accent,.2)

def shop():
    w,d,h={'yard':(12.1,7.6,3.55),'service':(12.5,5.5,3.8),'tyres':(4.68,4.03,3.1),
           'storage':(11,6,3.65),'rental':(10,6,3.65),'plant':(18.48,8.91,8.4)}[key]
    walls(0,0,w,d,h)
    f=d/2
    if key=='yard':
        for x,width in [(-4.05,4),(4.6,2.9)]:
            b(x,h/2,f-.12,width,h,.24,wall)
            window(x,1.85,f,width-.6,1.25)
        b(.55,3.25,f-.1,5.2,.6,.2,trim)
        for i in range(L+1):
            cyl(-4.95,.17+i*.31,f+.54,.47,.29,shadow)
            cyl(-4.95,.32+i*.31,f+.54,.26,.03,grey)
        if L>=2:
            for x in [-2,3.1]:b(x,1.5,f-.1,.17,3,.32,accent)
            b(.55,3.03,f+.27,5.4,.15,.86,accent)
    elif key=='tyres':
        b(-1.59,1.5,f-.1,1.5,3,.2,wall)
        b(0,2.92,f-.1,w,.28,.2,trim)
        for i in range(3+min(2,L)):cyl(-1.52,.23+.4*i,f+.35,.49,.35,shadow)
        for i in range(L):cyl(-1.64,.18+.31*i,-.98,.44,.28,steel)
    elif key in ('plant','service'):
        plant=key=='plant'
        for x in ([-8.96,-3.36,2.24,8.9] if plant else [-6.05,-2.06,2.06,6.05]):
            b(x,h/2,f-.13,.59 if plant else .41,h,.3,trim)
            b(x,.51,f-.11,.61 if plant else .44,1,.34,gold)
        top=5.1 if plant else 3.08
        b(0,(h+top)/2,f-.1,w,h-top,.24,wall)
        for x in ([-6.16,-.56,5.39] if plant else [-4.12,0,4.12]):
            if plant:window(x,6.55,f,4.55,1.8,5)
            b(x,top+.07,f+.06,3.48,.21,.34,accent)
            if L>1:b(x,top-.07,f+.09,2.7,.08,.28,white)
            if L>=3:
                for s in [-1,1]:b(x+s*.78,.075,0,.24,.065,d-.32,gold)
        if plant:
            for x,high in [(-5.88,15.1),(4.9,13.2)]:
                if L==1 and x>0:continue
                height=high if L==5 else 9.8+L*.72
                cyl(x,height/2,-2.06,.81,height,brick)
                for i in range(3):cyl(x,height-.27-i*.86,-2.06,.85,.39,cream)
                cyl(x,height,-2.06,.89,.24,steel)
                cyl(x,height+.13,-2.06,.68,.03,shadow)
    else:
        for s in [-1,1]:
            x=s*w*.235
            shutter(x,f,w*.42,2.87,trim if s==1 else grey)
            for sign in [-1,1]:b(x+sign*w*.217,1.45,f,.2,2.9,.26,wall)
        b(0,3.26,f,w,.8,.25,wall)
        if key=='storage':
            for i in range(min(L,3)):
                b(-w*.41,.48+i*.92,f+.65,.96,.91,.94,wood)
                for a in [-1,1]:b(-w*.41+a*.32,.48+i*.92,f+1.13,.09,.9,.03,cream)
        else:
            for i in range(9):b(-3.6+i*.9,.27,f+.22,.78,.46,.25,shadow if i%2 else gold)
    pitched=key in ('yard','storage','plant') and L<=2
    roof(0,0,w+.34,d+.36,h,pitched)
    if L==5:office(0,h+.64,.74 if key=='plant' else -.18,w*.7,d*.48)
    fascia(0,h-.12,f+.31,min(w-.25,6.6))

def coop():
    for row in range(2):
        z=-4.5+row*9
        for i in range(6+row):
            x=-14+4*row+i*4
            walls(x,z,3.74,4.65,2.65)
            if i not in (1,4):shutter(x,z+2.23,3.45,2.3,[rust,steel,glass,wood,'619785'][i%5] if L<3 else trim)
            b(x,2.51,z+2.26,3.74,.35,.15,wall)
            if L>=2:b(x,2.42,z+2.42,.84,.12,.17,white)
            if L==1:b(x,2.76,z,3.85,.19,4.78,wood if i%2 else grey)
            else:
                b(x,2.76,z,3.85,.21,4.78,steel,.08)
                b(x,2.7,z+2.39,3.82,.15,.1,accent)
                if L==2:cyl(x,2.99,z-1.42,.27,.39,grey)
                if L>=3:
                    for j in (-1,1):b(x+j*.67,2.94,z,1.18,.15,2.96,glass if L==3 else '265693')
                if L==5 and i==2:office(x+2,2.91,z,7,3.66)
    fascia(0,2.94,6.99,4)

def market():
    walls(0,0,12,8,3.38)
    for s in [-1,1]:
        x=s*3.59
        b(x,.44,3.88,4.6,.88,.25,wall)
        if L>=2:window(x,1.81,4,4.2,1.74)
        for j in [-1,1]:b(x+j*2.25,1.64,3.89,.2,3.28,.24,trim)
        b(x,.94,4.24,4.72,.16,.78,wood)
        for j in range(9):
            b(x+(j-4)*.52,2.82,4.48,.52,.16,1.22,accent if j%2==0 else cream)
            b(x+(j-4)*.52,2.65,5.03,.52,.29,.12,accent if j%2==0 else cream)
    roof(0,0,12.4,8.4,3.41,L==2)
    if L==5:office(0,4.04,0,8.6,5.3)
    fascia(0,3.34,4.23,4.4)

def canopy():
    wash=key=='wash'
    h=3.33 if wash else 3.74
    w=9.8 if wash else 11.25
    for x in ([-4.75,-1.58,1.58,4.75] if wash else [-3.6,3.6]):
        if wash:
            b(x,.62,0,.085,1.15,4.8,glass)
            for s in [-1,1]:
                b(x,h/2,s*2.98,.16,h,.16,trim)
                b(x,.54,s*2.98,.24,1,.24,accent)
        else:
            b(x,h/2,0,.38,h,.38,trim)
            b(x,.16,.44,1.28,.32,1.6,steel,.15)
            b(x,1.1,.48,1,1.82,.78,accent,.12)
            b(x,1.43,.88,.8,.62,.06,shadow)
            b(x,1.5,.92,.6,.15,.03,light)
            for s in [-1,1]:b(x+s*.52,1.12,.56,.11,1.04,.2,shadow)
    if wash:
        for x in [-3.16,0,3.16]:
            b(x,.067,0,.26,.04,5.45,steel)
            for j in range(12):b(x,.095,(j-5.5)*.44,.25,.03,.07,grey)
            if L>=2:
                for s in [-1,1]:
                    b(x+s*1.35,2.75,0,.07,.07,4.5,accent)
                    if L==5:cyl(x+s*1.31,1.56,0,.18,2.21,light)
    roof(0,0,w,6.34,h)
    if L>=2:
        for side in [-1,1]:
            b(0,h,side*3.14,w,.42,.18,accent)
            b(0,h-.1,side*3.25,w-.25,.081,.05,white)
    if L==5:
        for s in [-1,1]:
            b(s*w*.43,h+1.34,0,.2,.17,4.14,accent)
            for i in [-1,1]:b(s*w*.43,h+.64,i*2,.21,1.35,.2,accent)
            b(0,h+1.34,s*2,w,.17,.22,accent)
    fascia(0,h+.13,3.39,4.24)

def hostel():
    floors={1:1,2:2,3:2,5:4}[L]
    for i in range(floors):
        y=i*3.15
        b(0,y+1.57,0,8.5,3.15,6.6,wall,.13)
        b(0,y+.14,0,8.6,.28,6.69,trim,.16)
        for k in [-1,0,1]:
            x=k*2.71
            if not k and not i:
                b(0,1.27,3.32,1.58,2.54,.18,wood)
                window(0,1.64,3.44,1.12,1.27,2)
            else:window(x,y+1.68,3.31,1.87,1.52,2)
            window(x,y+1.68,-3.49,1.87,1.52,2)
        for s in [-1,1]:
            for z in [-1.56,1.56]:
                b(4.25*s,y+1.74,z,.14,1.66,1.74,steel)
                b(4.33*s,y+1.74,z,.05,1.44,1.53,glass)
            if i and L>=3:
                b(2.71*s,y+.18,3.68,2.44,.2,.94,cream)
                b(2.71*s,y+.68,4.08,2.42,.95,.1,glass)
                b(2.71*s,y+1.16,4.08,2.51,.1,.16,accent)
    roof(0,0,8.96,7.04,3.15*floors,L<=2)
    b(0,2.7,3.78,2.77,.16,1.23,accent)
    fascia(0,2.99,4.34,2.84)

def dealer():
    b(0,.15,0,10.06,.27,6.12,grey,.16)
    b(0,1.77,-2.94,10.08,3.54,.22,steel)
    for x in [-4.97,-1.72,1.72,4.97]:
        b(x,1.78,2.94,.18,3.56,.18,trim)
        b(x,1.78,-2.9,.18,3.56,.18,trim)
    for x in [-3.44,0,3.44]:
        b(x,.29,.62,3.06,.1,4.56,cream,.21)
        b(x,3.15,2.98,3.05,.12,.12,white)
        if L>=2:b(x,1.74,-2.8,2.91,1.65,.12,glass)
    if L>=3:
        for s in [-1,1]:
            b(s*4.96,1.72,0,.15,3.38,5.8,glass)
            for z in [-2,0,2]:b(s*5.04,1.72,z,.12,3.4,.12,steel)
    roof(0,0,10.45,6.32,3.56)
    if L==5:office(0,4.18,-.31,8.41,4.44)
    fascia(0,3.66,3.21,6.29)

def export():
    name=key+'_'+str(L)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    assert not mesh.validate(),name
    mesh.update()
    mesh.uv_layers.new()
    colors=mesh.color_attributes.new(name='COLOR_0',type='BYTE_COLOR',domain='CORNER')
    uv=mesh.uv_layers.active
    for p,c in zip(mesh.polygons,paints):
        assert p.area>1e-6 and p.normal.length>.99
        axes=sorted(range(3),key=lambda j:abs(p.normal[j]))[:2]
        rgb=[int(c[j:j+2],16)/255 for j in (0,2,4)]+[1.]
        for k in p.loop_indices:
            pt=mesh.vertices[mesh.loops[k].vertex_index].co
            uv.data[k].uv=tuple(pt[j]/2.4 for j in axes)
            colors.data[k].color_srgb=rgb
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    mesh.materials.append(bpy.data.materials.get('Finish') or bpy.data.materials.new('Finish'))
    ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,
                              export_vertex_color='ACTIVE',export_materials='EXPORT',export_yup=True)
    ob.select_set(False)

bpy.ops.object.select_all(action='DESELECT')
for key,accent in accents.items():
    for L in (1,2,3,5):
        verts,faces,paints=[],[],[]
        brick='b7684b'
        wall={1:'b7916d',2:brick,3:'e0cfaa',5:'f0e5cc'}[L]
        trim={1:wood,2:steel,3:accent,5:accent}[L]
        dict(hostel=hostel,market=market,garages=coop,wash=canopy,fuel=canopy,dealer=dealer).get(key,shop)()
        export()
