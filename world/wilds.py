"""Generate animated briars, little animal sprites and landscape accents."""
from math import sin, cos, pi, hypot, tau
from random import Random
from PIL import Image, ImageDraw

def _blade(draw, x, y, dx, dy, base, tip):
    nx,ny = x+dx,y+dy
    draw.polygon([(x,y),(x+dx*.48-1,y+dy*.6),(nx,ny),(x+dx*.6+1,y+dy*.45)],base)
    draw.line((x+dx*.5,y+dy*.5,nx,ny),tip)

def _briar(k):
    # One unbroken loop. Each tapered branch has a flexible distal coil,
    # spurs on the outer curve and a highlight travelling away from the root.
    sheet=Image.new('RGBA',(224,124))
    d=ImageDraw.Draw(sheet)
    phase=tau*k/40
    def stroke(path, widths, color, shift=0):
        for j,(x,y) in enumerate(path):
            radius=widths[j]+shift
            if radius<0: continue
            if radius==0: d.point((x,y),color)
            else: d.ellipse((x-radius,y-radius,x+radius,y+radius),color)
    for side in (-1,1):
        for n,(heading,span,thickness,curl) in enumerate(((0.18,70,4,3.3),(1.42,97,5,-3.75),(.73,93,5,4.36))):
            wave=phase+side*1.03+n*1.76
            x,y=112+side*(13+n),103+n
            path=[]; widths=[]; angles=[]
            for j in range(span):
                f=j/span
                angle=heading+.35*sin(f*10-wave)+.15*sin(f*15-wave*2)
                angle+=max(0,(f-.605)/.395)**1.47*(curl+.7*sin(wave))
                path.append((round(x),round(y)))
                widths.append(int(thickness*(1-f)**1.55+.46))
                angles.append(angle)
                x+=side*cos(angle)
                y-=sin(angle)
            stroke(path,widths,'#33134764',2)
            stroke(path,widths,'#100b20',1)
            stroke(path,widths,'#251132')
            for j in (12,26,42,53):
                angle=angles[j]+(1.05 if j%3 else -1.33)
                xx,yy=path[j]
                length=3+widths[j]*1.75
                tip=(xx+length*side*cos(angle),yy-length*sin(angle))
                d.polygon([path[j-3],tip,path[j+5]],'#110a21')
                d.line([path[j+3],tip],'#643174')
            stroke(path,widths,'#100b20',-1)
            for j,((x,y),rad,a) in enumerate(zip(path,widths,angles)):
                if rad<1: continue
                u,v=x-round(side*rad*sin(a)),y-round(rad*cos(a))
                shine=sin(j*.16-phase*2+side+n)
                if shine>-.55:
                    d.point((u,v),'#bc6cdb' if shine>.94 else '#723780' if shine>.4 else '#4d255c')
                if j%19==8 and rad>1:
                    d.line((u,v,x,y),'#542367')
                if j%29==9 and rad>=2:
                    d.rectangle((x-1,y-1,x+1,y+1),'#8b2870')
                    d.point((x,y),'#ef6494')
        # Blinking amber slit in a knot of entwined roots.
        x,y=112+side*27,97
        d.polygon([(x-12,y+4),(x-9,y-4),(x-1,y-9),(x+9,y-7),(x+12,y+3),(x,y+9)],'#170d29')
        d.line([(x-9,y-2),(x-2,y-7),(x+4,y-7),(x+8,y-5)],'#653282')
        h=round(3*min(1,(1+cos(phase+side*.63))*6))
        d.polygon([(x-6,y),(x,y-h-1),(x+6,y),(x,y+h+1)],'#9d2856')
        d.polygon([(x-5,y),(x,y-h),(x+5,y),(x,y+h)],'#ff9158')
        iris=x+int(sin(phase+side)*2)
        d.line((iris,y-h,iris,y+h),'#251126',2)
        if h>1: d.point((iris-1,y-1),'#fff4ac')
    return sheet

def _flowers(b,k,g,p):
    rng=Random(973+b*10+k)
    image=Image.new('RGBA',(48,26))
    d=ImageDraw.Draw(image)
    for i in range(21):
        x,y=rng.randint(6,40),rng.randint(12,21)
        if abs(x-24)+abs(y-16)*1.9>20: continue
        d.ellipse((x-5,y-1,x+5,y+1),g[1][:3]+(100,))
        for j in [-1,0,1]:
            _blade(d,x,y,j*rng.randint(2,6),-rng.randint(2,6),g[2],g[5+j])
        if i%2: continue
        h=rng.randint(4,10)
        d.line((x,y,x+1,y-h),g[2])
        y-=h
        if b==3:
            d.line((x,y,x-2,y-3),g[0])
            d.line((x,y,x+3,y-4),g[0])
            d.ellipse((x-3,y-4,x,y-2),'#ce3841')
            d.point((x-2,y-4),'#ffb583')
            d.ellipse((x+2,y-5,x+4,y-3),'#e24a42')
        elif b==2:
            d.ellipse((x-2,y,x+4,y+2),'#25405a')
            d.pieslice((x-2,y-3,x+4,y+3),180,360,p[3 if k==0 else 1])
            d.line((x,y-2,x+2,y-2),'#e9fffa')
            d.point((x+1,y+2),p[4])
        elif b==1:
            for j in range(5):
                d.line((x+(j%2)*2,y-j,x+1,y-j+2),p[3 if j%2 else 2])
            d.point((x+1,y-5),p[-1])
        else:
            col=p[(i//6+k)%(len(p)-1)]
            for xx,yy in [(-1,0),(1,0),(0,-1),(0,1)]:
                d.rectangle((x+xx*2,y+yy*2,x+xx*2+1,y+yy*2+1),col)
            d.rectangle((x,y,x+1,y+1),'#ffbe44')
            d.line((x-1,y-2,x+1,y-2),'#fffad9')
    return image

def _pavers(b,k,q):
    image=Image.new('RGBA',(42,27))
    d=ImageDraw.Draw(image)
    rng=Random(715+b*3+k)
    for i in range(6):
        x=7+12*(i%3)+rng.randint(-3,3)
        y=8+8*(i//3)+rng.randint(-2,2)
        w=rng.randint(3,7)
        if i==k or i==4: continue
        d.polygon([(x-w,y),(x-w+1,y-3),(x+3,y-4),(x+w,y-1),(x+w-1,y+2),(x-2,y+3)],q[1])
        d.polygon([(x-w,y-1),(x-w+2,y-3),(x+3,y-4),(x+w,y-1),(x+2,y+1),(x-3,y+1)],q[4])
        d.line((x-w+1,y-2,x+1,y-3),q[5])
        d.line((x-2,y,x+w-1,y-1),q[3])
        d.point((x+2,y-2),q[2])
    return image

def _moth(k,b,p):
    image=Image.new('RGBA',(15,13))
    d=ImageDraw.Draw(image)
    for s in (-1,1):
        def face(shape,color):
            d.polygon([(7+s*x,6+y) for x,y in shape],color)
        w=[2,4,6,4][k]
        face([(0,0),(w-1,-5),(w,-5),(w,0),(2,1),(w-1,3),(w-2,5),(0,3)],'#28233f')
        face([(1,0),(w-1,-4),(w-1,-1),(2,1)],p[0])
        face([(1,1),(w-2,3),(1,3)],p[1])
        d.point((7+s*(w-1),4),'#fff7d1')
        d.point((7+s,4),'#261838')
    d.line((7,5,7,9),'#2a2337')
    return image

def _shaft(k):
    # Several partially overlapping bands, with brighter dust close to the source.
    image=Image.new('RGBA',(228,272))
    d=ImageDraw.Draw(image)
    rng=Random(k*53+3)
    bands=[(0,37,11),(8,27,19),(14,17,22),(32,45,6),(47,49,13),(56,77,6)]
    for y in range(272):
        x=int((272-y)*.53)
        for a,b,v in bands:
            a8=round(v*(1-(y/272)**1.6)*min(1,y/23))
            d.line((x+a,y,x+b,y),(255,250,207,a8))
        if rng.random()<.18:
            d.point((x+rng.randrange(40),y),(255,249,211,rng.randrange(36,103)))
    return image

def _blessing():
    image=Image.new('RGBA',(108,46))
    d=ImageDraw.Draw(image)
    for r in (42,47):
        d.ellipse((54-r,22-r*.36,54+r,22+r*.36),outline='#fcf8ab95')
    for j in range(16):
        a=tau*j/16
        x=round(54+44*cos(a));y=round(22+16*sin(a))
        h=4 if j%4==0 else 2
        d.polygon([(x-3,y),(x,y-h),(x+3,y),(x,y+h)],'#96622a')
        d.line((x-1,y,x+1,y),'#ffdb74')
        d.line((x,y-h+1,x,y+h-1),'#ffffc7')
    for side in (-1,1):
        for j in range(7):
            x=54+side*(19+4*j)
            y=39-round(j*j*.27)
            _blade(d,x,y,-side*2,-5,'#399888','#fff9c5')
            _blade(d,x,y,side*6,1,'#50c3a0','#ffffc7')
    return image

def generate(sprites,grass,dirt,flowers):
    for i in range(40): sprites[f'briar{i}']=_briar(i)
    sprites['blessing']=_blessing()
    for i in range(3): sprites[f'shaft{i}']=_shaft(i)
    for b,col in enumerate([('#fba738','#fb6d32'),('#ed542e','#f5ad35'),('#62eff3','#a6b5fd'),('#f6fffd','#90bff9'),('#ffb5da','#ed6c94')]):
        for k in range(4):
            sprites[f'wings{b}_{k}']=_moth(k,b,col)
            sprites[f'meadow{b}_{k}']=_flowers(b,k,grass[b],flowers[b])
            sprites[f'stones{b}_{k}']=_pavers(b,k,dirt[b])
