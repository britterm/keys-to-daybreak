"""Rebuild the terrain and scenery sprite sheet. Run with Python 3 + Pillow."""
from PIL import Image, ImageDraw, ImageFilter, ImageColor
from random import seed, randint as ri, choice as pick, random, shuffle
from math import sin, cos, pi, hypot, atan2, exp
from pathlib import Path
seed(92468)
HERE=Path(__file__).parent
sprites={}
def pal(s):
    return [ImageColor.getrgb('#'+k)+(255,) for k in s.split()]
def mix(a,b,t=.5):
    return tuple(int(x+(y-x)*t) for x,y in zip(a,b))
def rgba(a,v):
    return a[:3]+(int(v),)
black,ink,violet,slate,steel,sand,white=pal('100f20 1c192b 332740 594555 87727a d5b888 fff3cc')
wood=pal('291e2c 4a2935 66343a 8a4940 b46946 de9555 ffca79')
stone=pal('1d2033 33334c 46485e 616176 848397 a6a2a7 cbc1ab')
fire=pal('b13b32 f77532 ffb541 fff090 fffde3')
mint=pal('135060 239190 50e2bc 97ffdc effffa')
def begin(w,h):
    global im,d
    im=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(im)
def done(key):
    sprites[key]=im.copy()
def outline(col=ink):
    alpha=im.getchannel('A')
    m=Image.new('RGBA',im.size,col);m.putalpha(alpha.filter(ImageFilter.MaxFilter(3)))
    im.paste(Image.alpha_composite(m,im))
def pt(x,y,c): d.point((int(x),int(y)),fill=c)
def box(x,y,w,h,c):
    if w>=1 and h>=1:d.rectangle((x,y,x+w-1,y+h-1),fill=c)
def oval(x,y,w,h,c):
    d.ellipse((x-w,y-h,x+w,y+h),fill=c)
def line(x,y,u,v,c,b=1):
    d.line((x,y,u,v),fill=c,width=b)
def poly(pts,c):
    d.polygon(pts,fill=c)
def rock(x,y,w,h,p):
    j=ri(0,max(1,h//3))
    poly([(x-w,y-h//3),(x-w//2,y-h+j),(x+w//3,y-h),(x+w,y-h//2),(x+w-1,y),(x-w+2,y+1)],p[0])
    poly([(x-w+1,y-h//3),(x-w//2,y-h+j+1),(x+w//3,y-h+1),(x+w-1,y-h//2),(x+w-2,y-1),(x-w+2,y)],p[2])
    poly([(x-w+1,y-h//3),(x-w//2,y-h+j+1),(x+w//3,y-h+1),(x+w-3,y-h//2),(x-2,y-h//3+1)],p[4])
    line(x-w+1,y-h//3,x-w//2,y-h+j+1,p[5])
    line(x+w//3,y-h+1,x+w-3,y-h//2,p[3])
    line(x-1,y-h//3+1,x-1,y-1,p[3])
    pt(x-2,y-h//3+2,p[5])
    for i in range(w//3):
        pt(x+ri(-w//2,w//2),y-ri(1,max(1,h//3)),p[1])
def tile_block(x,y,w,h,p):
    box(x,y,w,h,p[0])
    box(x,y,w-1,h-1,p[1])
    col=pick([p[2],p[2],p[3]])
    box(x,y,w-2,h-2,col)
    box(x+1,y,w-3,1,p[4])
    box(x,y+1,1,h-3,p[3])
    for i in range(ri(1,6)):
        box(x+ri(1,w-3),y+ri(1,h-3),ri(1,3),1,pick(p[1:4]))
    if random()<.25:
        line(x+w//2,y,x+w//2-3,y+h//2,p[1])
        line(x+w//2-3,y+h//2,x+w//2-1,y+h//2+1,p[1])
def gem(x,y,p):
    poly([(x,y-4),(x+3,y),(x,y+4),(x-3,y)],p[0])
    poly([(x,y-3),(x+2,y),(x,y+3),(x-2,y)],p[-3])
    line(x,y-2,x,y+1,p[-1])
    pt(x+1,y,p[-2])
def lantern(x,y):
    line(x,y-6,x,y,ink)
    box(x-3,y-3,7,2,ink)
    box(x-2,y-4,5,8,wood[1]);box(x-1,y-2,3,5,fire[1]);box(x-1,y-2,2,4,fire[3])
    pt(x,y,white);box(x-3,y+3,7,1,ink)
def vine(x,y,n,p):
    for i in range(n):
        y+=1
        if i%3==0:x+=ri(-1,1)
        pt(x,y,p[0])
        if random()<.45:
            s=pick([-1,1]);line(x,y,x+2*s,y+2,p[2],2)
            pt(x+s,y,p[4])
def mushroom(x,y,w,h,p):
    line(x,y,x+1,y-h,ink,max(3,w//2+1))
    line(x-1,y-1,x,y-h,p[-2],max(1,w//3))
    oval(x,y-h,w,w//2,p[0]);oval(x,y-h-1,w-1,w//2,p[2])
    box(x-w+1,y-h,w*2-1,1,p[4])
    for i in range(w//2):
        pt(x+ri(-w//2,w//2),y-h-ri(1,w//3+1),p[-1])
    line(x-w//2,y-h-w//2+1,x-1,y-h-w//2,p[-2])
def crystal(x,y,w,h,tilt,p):
    top=(x+tilt,y-h)
    a=(x+tilt-w,y-h+w+2); b=(x+tilt+w,y-h+w)
    poly([top,a,(x-w,y),(x,y+1),(x+w,y),b],p[1])
    poly([top,a,(x-w,y-1),(x,y)],p[3])
    poly([top,a,(x+tilt+1,y-h+w+5),b],p[4])
    line(x+tilt,y-h,x+tilt-w,y-h+w+2,p[5])
    line(x+tilt,y-h+w+5,x,y,p[4])
    line(x+tilt+w-1,y-h+w,x+w-1,y-1,p[2])
    pt(x+tilt,y-h+2,white)
    pt(x-1,y-h//3,white)
# Five light palettes per surface, darkest shadow to sun.
grass=[
 pal('275759 34725a 468658 54974f 62a952 81bd54 a4cf60 d5e671'),
 pal('67323c 8a4a3c ad5c39 c2713e d68a46 eba550 f7bc55 ffe681'),
 pal('233552 2a4561 335968 3c6a74 437b7c 568f86 74ad92 a4d5a3'),
 pal('54739b 768bb0 8aa4c3 9eb8d4 b3cde3 cce0f1 ddeefa ffffff'),
 pal('335263 4b736f 5b886c 70a572 80b676 9fcc7b bfd886 ddeb96')]
trees=[
 pal('172d3e 174744 21604c 24794d 34924e 54ac47 83c64d bce257 e4f884'),
 pal('421d34 67243b 90293a b83b2d d55126 ed7426 fa9e27 ffc34e ffee88'),
 pal('191b3d 2c255a 44336d 5e3e88 744ba0 9456b0 b475c2 d299d3 f6c0ed'),
 pal('18324b 1a4857 285e69 347780 54969e 8fb8d6 b1d7ee d3eafc f3ffff'),
 pal('4c2649 752f5c a63e69 c85179 e56b90 f487a4 fda3b9 ffc6c4 ffecd5')]
dirt=[
 pal('8e6a45 ac804a bc9457 d0a861 e4c078 f5d795'),
 pal('87423c a0563d c47445 e39751 f6b462 ffd58b'),
 pal('4c4051 5f5261 715f61 886c64 997e6f b0977c'),
 pal('5c6382 717e99 8390ac 99acc3 aac0d4 c9d9e9'),
 pal('a5696b b87c6e cd916d dba580 e6b98b ffd8a5')]
water=[
 pal('13445a 135b72 16748a 208f95 49b8ba 98e4ca'),
 pal('263956 2b4863 315f75 3e7986 559699 87c7b6'),
 pal('162c4f 1d3a60 25486b 2c5570 417e89 74beb9'),
 pal('1c4161 235984 3375a1 5e9ec3 88c9e3 c5f7ff'),
 pal('254362 275674 336e86 408a9b 60b0b9 96dcc8')]
flowers=[pal('e94653 fe7c43 ffc23b fef99b fffdf1 a497ff'),pal('ad3031 fa613a e98432 ffe984 fff8c8'),pal('828aff c75eb2 ff90ee a1f6f5 84ecaa'),pal('6184a2 9fb9cf d9fbfd fffefe'),pal('ee4e89 f992bb ffafc0 f6e5ca fff8f2')]
walls=[
 pal('281b27 4c3131 634039 774d3c 99643f b17c57 d9aa7b'),
 pal('1e1c2b 332f40 443e4a 59505a 72676a 988176 bb9d85'),
 pal('111728 1a2c40 243d4e 305458 386a61 499566 7ab676'),
 pal('190f20 342030 482432 5d3039 773837 99513d c27745'),
 pal('14142e 24213f 353058 40396e 504886 6a64ab 9897df')]
floors=[
 pal('523534 603e35 704b3e 795340 895e48 a27555 c08e63'),
 pal('3c3441 47404a 544b51 5d5356 6b5f5d 8c7866 b6967c'),
 pal('1a293d 23364a 2a4351 304f57 3a5b61 4b786e 73a87c'),
 pal('3d2131 4a2b37 53323c 5f3942 724245 905146 b57450'),
 pal('252042 2f2b4b 38335c 413e71 4b4982 5f61a2 8786cb')]
magic=[pal('652c24 b64625 e06c2f ff9f34 ffc358 fff599'),pal('355257 5e7f71 87a585 aec970 dfe777 fffff4'),pal('144563 176974 1f9d99 31d6aa 88fed2 edfff1'),pal('832229 af322a e75229 fe8526 ffc736 fffb99'),pal('3a287b 5444b4 6977ea 66acf9 8eeaff f2ffff')]
for b in range(5):
    g=grass[b];p=trees[b];q=dirt[b];a=water[b];u=walls[b];v=floors[b];m=magic[b]
    for k in range(12):
        begin(24,24)
        base=4 if k<8 else 3
        box(0,0,24,24,g[base])
        for i in range(16):
            x=ri(0,23);y=ri(0,23); col=pick(g[base-1:base+2])
            oval(x,y,ri(2,5),ri(1,2),col)
        for i in range(25):
            x=ri(0,23);y=ri(0,23)
            col=pick(g[base-2:base+3])
            box(x,y,ri(1,3),1,col)
            if random()<.4:
                line(x,y,x-1,y-2,col);pt(x+2,y-1,col)
        done(f'g{b}_{k}')
        begin(24,24)
        box(0,0,24,24,v[2])
        if b in [0,1,4]:
            for row in range(3 if b==0 else 2):
                h=8 if b==0 else 12
                for i in range(-1,2):
                    x=i*24+row%2*12;y=row*h
                    col=pick([v[2],v[2],v[3]])
                    box(x,y,24,h,col)
                    box(x,y,24,1,v[1])
                    box(x,y,1,h,v[1])
                    box(x+1,y+1,ri(3,19),1,v[4])
                    if b==0:
                        box(x+2,y+3,1,2,v[0])
                        for part in range(4):box(x+ri(2,10),y+ri(2,h-1),ri(2,12),1,pick(v[2:4]))
                    elif random()<.4:
                        line(x+3,y,x+8,y+6,v[1])
                        line(x+8,y+6,x+6,y+8,v[1])
        else:
            for i in range(12):
                x=ri(0,23);y=ri(0,23)
                oval(x,y,ri(2,6),ri(1,3),pick(v[1:4]))
            if k<4:
                x=ri(0,10);y=ri(0,23)
                for j in range(4):
                    nx=x+ri(1,7);ny=y+ri(-4,4)
                    line(x,y,nx,ny,v[0]);x=nx;y=ny
        for i in range(20):
            box(ri(0,23),ri(0,23),ri(1,2),1,pick(v[1:5]))
        done(f'f{b}_{k}')
    for k in range(5):
        begin(56,56)
        for i in range(30):
            x=ri(8,47);y=ri(7,48)
            if hypot(x-28,y-28)<20:
                oval(x,y,ri(4,7),ri(2,5),pick(q[2:4]))
        oval(28,28,18,18,q[3])
        for i in range(135):
            x=ri(4,52);y=ri(4,52)
            if hypot(x-28,y-28)<24:
                box(x,y,ri(1,4),1,pick(q[1:5]))
        for i in range(5):
            x=ri(11,43);y=ri(11,43)
            box(x,y,3,2,q[1]);box(x,y-1,2,2,q[4]);pt(x,y-1,q[5])
        done(f'path{b}_{k}')
        begin(24,24)
        box(0,0,24,24,a[2])
        for i in range(9):
            box(ri(0,21),ri(0,23),ri(2,14),ri(1,2),pick(a[1:4]))
        done(f'pool{b}_{k}')
        begin(24,24)
        box(0,0,24,24,u[0])
        for row in range(3):
            for i in range(-1,2):
                x=i*24+row%2*12;y=row*8
                if b==0:
                    box(x,y,23,7,u[2]);box(x,y,23,1,u[4])
                    for j in range(4):box(x+ri(1,15),y+ri(1,6),ri(2,8),1,pick(u[1:4]))
                    pt(x+2,y+3,u[0])
                elif b in [1,4]:
                    tile_block(x,y,24,8,u)
                else:rock(x+12,y+7,ri(11,15),ri(7,11),u)
        for i in range(8):
            box(0,i+16,24,1,rgba(u[0],255) if i==7 else mix(u[0],u[2],.6-i*.08))
            for j in range(4):pt(ri(0,23),i+16,u[1])
        if b==2:
            for i in range(5):vine(ri(0,23),1,ri(4,16),g)
        if b==3:
            if k%2==1:
                x=ri(3,16)
                for y in range(24):
                    x+=ri(-1,1);box(x,y,ri(1,3),1,pick(m[:4]))
        done(f'wall{b}_{k}')
        begin(24,24)
        base=m[1] if b==3 else mix(black,u[0],.62)
        box(0,0,24,24,base)
        for i in range(9):
            if b==3:
                oval(ri(0,23),ri(0,23),ri(4,10),ri(2,5),pick(m[:3]))
            else:
                oval(ri(0,23),ri(0,23),ri(4,10),ri(2,5),mix(base,u[1],random()*.35))
        if b==3:
            x=ri(0,23);y=ri(0,23);oval(x,y,ri(1,5),1,m[3]);pt(x,y,m[4])
        done(f'void{b}_{k}')
        begin(14,12)
        for i in range(ri(3,7)):
            x=ri(3,11);y=ri(8,10)
            h=ri(3,7);s=ri(-3,2)
            line(x,y,x+s,y-h,pick(g[1:3]),2)
            line(x,y-1,x+s,y-h-1,pick(g[5:8]))
            if k in (1,3):
                col=pick(flowers[b])
                box(x+s-1,y-h-1,3,2,col)
                pt(x+s,y-h-2,col);pt(x+s,y-h-1,white)
        done(f'tuft{b}_{k}')
        begin(26,18)
        for i in range(6):
            x,y=ri(3,21),ri(4,13)
            if b==2:mushroom(x,y,ri(2,4),ri(2,4),m)
            elif b==4:crystal(x,y,ri(1,2),ri(4,10),ri(-3,3),m)
            else:
                box(x,y,ri(2,4),2,u[0]);box(x,y-1,ri(1,3),2,v[4]);pt(x,y-1,v[5])
        done(f'rubble{b}_{k}')
    for side in range(4):
        begin(24,24)
        # N,E,S,W edge when dry land is in the given direction.
        for i in range(24):
            x=ri(0,4);j=ri(2,7)
            box(i,0,1,x+j+2,a[3]);box(i,0,1,x+j,a[4]);box(i,0,1,x+3,a[5])
            box(i,0,1,x+2,g[0]);box(i,0,1,x,g[2]);box(i,0,1,max(1,x-1),g[4])
        im.paste(im.rotate(-side*90))
        done(f'bank{b}_{side}')
        begin(24,24)
        for i in range(24):
            h=ri(4,8)
            box(i,0,1,h+1,u[0]);box(i,0,1,h-1,u[2]);box(i,0,1,h-3,u[3])
            if i%8!=0:pt(i,h-2,u[4])
        im.paste(im.rotate(-side*90))
        done(f'rim{b}_{side}')
def leaf_mass(x,y,r,p,shade=0):
    """A shaggy bough with a shaded lip, broken leaf highlights and sunlit crown."""
    pale=min(8,max(2,shade+3))
    edge=max(0,shade-1)
    oval(x,y,r,int(r*.76),p[edge])
    for i in range(17):
        a=i*2*pi/17;lx=x+int(cos(a)*r*.82);ly=y+int(sin(a)*r*.65)
        rad=ri(max(2,r//5),max(2,r//3))
        oval(lx,ly,rad,rad-1,p[edge])
        box(lx+ri(-1,1),ly+rad,ri(1,2),ri(1,2),p[edge])
    oval(x-1,y-2,r-1,int(r*.66),p[shade])
    for i in range(r*3):
        a=random()*6.28;dist=random()**.5
        lx=x+int(cos(a)*r*dist);ly=y+int(sin(a)*r*.73*dist)-3
        rad=ri(1,max(2,r//4))
        j=shade+int((-cos(a)*.5-sin(a)*1.1)*dist+random()*1.7)
        j=max(edge,min(8,j))
        oval(lx,ly,rad,rad-1,p[j])
        if random()<.6:
            box(lx-1,ly-rad,ri(1,3),1,p[min(j+1,8)])
            box(lx+1,ly-rad-1,2,1,p[min(j+1,8)])
    for i in range(r):
        lx=ri(-r,r-1);ly=ri(-r*2//3,r*2//3)
        if abs(lx)+abs(ly)>r:continue
        j=min(8,shade+ri(1,3)) if lx+ly<0 else min(8,shade+1)
        box(x+lx,y+ly,ri(1,3),1,p[j]);pt(x+lx+2,y+ly-1,p[j])
def tree_base(z):
    # Separate lower trunk so the crown may rustle without shaking the roots.
    begin(56,56)
    k=z%3-1
    for s in [-1,1]:
        line(28,30,28+s*18,49,wood[1],6)
        line(28,28,28+s*17,48,wood[3],3)
        line(28,25,28+s*14,47,wood[4],1)
    poly([(19,50),(23,36),(21+k*3,17),(27+k*2,10),(34+k*3,20),(33,35),(36,50)],wood[1])
    for i in range(12):
        x=21+i;y=ri(38,49);j=ri(2,4) if i<6 else ri(1,3)
        line(x+(1 if i<6 else -1),y,x+k*2,ri(8,27),wood[j],2)
    for i in [-1,1]:
        y=ri(14,25)
        line(26,31,27+i*16,y,wood[1],6)
        line(26,29,27+i*16,y-1,wood[3],3)
        line(26,28,27+i*16,y-3,wood[4])
    for i in [0,1,2]:
        x=24+i*4
        line(x,34,x+(i-1)*3,51,wood[2],3)
        line(x-1,35,x+(i-1)*3-1,50,wood[4])
    oval(26,37,2,3,wood[1]);oval(26,37,1,2,wood[0])
    for i in range(5):line(13+i*6,51,ri(9,44),ri(46,50),wood[2])
    outline();done(f'trunk{z}')
for k in range(3):tree_base(k)
for b in range(5):
    g=grass[b];p=trees[b];m=magic[b];u=walls[b]
    for z in range(3):
        begin(94,92)
        if b==3 or (b==0 and z==2):
            # Layered spruces with split tips.
            for row in range(6):
                x=47;y=76-row*11;w=30-row*4
                poly([(x-w,y-1),(x,y-23),(x+w,y-1),(x+6,y),(x,y+4),(x-5,y)],p[0])
                for off in range(-w+2,w-1,3):
                    h=y+ri(-4,4)-abs(off)//6
                    j=ri(1,2)+(1 if off<0 else 0)
                    poly([(x+off,h),(x+off-3,h-2),(x+off//2,y-18),(x+off+4,h-2)],p[j])
                    col=pick([p[6],p[6],p[7],p[8]]) if b==3 else pick([p[4],p[5],p[6]])
                    line(x+off//2,y-17,x+off,h-6,col,ri(2,4))
                    box(x+off-2,h-7,4,1,mix(col,white,.22))
                    pt(x+off,h-4,p[5])
                for i in range(w):
                    pt(47+ri(-w,w),y-ri(0,12),pick(p[3:7]))
        elif b==2 and z==2:
            mushroom(46,78,34,42,p)
            for i in range(34):
                x=ri(19,71);y=ri(26,37)
                oval(x,y,ri(1,3),ri(1,2),p[5]);box(x,y-1,2,1,p[7])
            for x in (17,22,24,57,61,65,76):
                vine(x,42,ri(10,28),m)
            mushroom(27,80,16,17,p)
        else:
            scale=[1,.82,.91][z]
            # Irregular silhouette and stacked boughs.
            for dx,dy,r,shade in [
                (-6,9,24,1),(15,10,19,1),(-21,10,15,1),
                (-8,20,16,2),(20,15,11,2),(-24,0,15,3),
                (22,-5,15,2),(6,0,18,3),(-7,-15,19,4),
                (12,-14,16,3),(-17,-6,15,4),(24,-8,10,3),(-13,12,9,4),
                (-26,1,9,5),(5,-11,14,4),(-6,-21,13,5)]:
                x=47+int(dx*scale)+ri(-3,3);y=46+int(dy*scale)+ri(-3,3)
                leaf_mass(x,y,int(r*scale),p,shade)
            if b==2:
                for i in range(9):
                    x=ri(19,70);vine(x,ri(43,57),ri(10,26),p)
                    if i%2==0:gem(x,ri(63,76),m)
            if b==4:
                for i in range(68):
                    x=ri(20,75);y=ri(24,62)
                    box(x-1,y,3,1,p[7]);box(x,y-1,1,3,p[8]);pt(x,y,white)
            if b==1:
                for i in range(16):
                    x=ri(21,71);y=ri(33,65)
                    oval(x,y,2,2,p[2]);oval(x-1,y-1,1,1,p[5]);pt(x-1,y-2,p[7])
        outline();done(f'crown{b}_{z}')
        begin(52,34)
        q=g+[g[-1]] if z==1 else p
        leaf_mass(26,20,12,q,2)
        leaf_mass(13,22,8,q,3)
        leaf_mass(36,23,9,q,3)
        leaf_mass(24,15,9,q,4)
        if z!=1:
            for i in range(9):
                x=ri(9,40);y=ri(14,25)
                col=pick(flowers[b]);box(x-1,y,3,2,col);pt(x,y-1,col);pt(x,y,white)
        outline();done(f'bush{b}_{z}')
        begin(42,42)
        if b==4:
            crystal(29,36,5,24,6,m);crystal(14,37,6,22,-4,m);crystal(23,37,7,34,-3,m)
        elif b==2:
            mushroom(22,38,14,24,m)
            mushroom(10,40,7,12,p);mushroom(29,40,9,15,m)
        elif b==3:
            for i in [-12,-6,0,8,13]:
                h=ri(18,34);x=21+i
                rock(x,38,7,h,u)
                line(x-2,39-h//2,x,37-h,m[3],1)
                pt(x+1,39-h,m[5])
        elif b==0:
            for x,y in [(12,29),(30,29),(21,21)]:
                oval(x,y,8,8,wood[0]);oval(x,y,7,7,wood[2])
                for i in range(-5,5,3):line(x+i,y-4,x+i,y+4,wood[1])
                oval(x+1,y,1,1,wood[5])
            line(5,35,36,35,wood[3],3);line(4,34,36,34,wood[5])
        else:
            # Broken grave markers
            tile_block(12,13,18,24,u)
            oval(20,15,9,8,u[2]);oval(19,14,7,6,u[3])
            box(19,14,3,14,u[0]);box(15,17,11,3,u[0])
            box(12,31,17,6,u[1]);tile_block(8,34,25,6,u)
            vine(15,13,ri(6,13),g)
        outline();done(f'relic{b}_{z}')
    begin(48,52)
    tile_block(9,43,30,7,u);tile_block(12,38,24,5,u)
    for y in range(14,38,8):tile_block(15,y,18,8,u)
    tile_block(12,10,24,5,u);tile_block(9,5,30,6,u)
    box(18,15,2,21,u[4]);box(22,15,2,21,u[1]);box(26,15,2,21,u[1])
    gem(24,23,m)
    if b in [1,2]:vine(14,9,22,g)
    outline();done(f'pillar{b}')
    begin(100,100)
    for y in range(100):
        for x in range(100):
            a=hypot(x-50,y-50)/50
            if a<1:pt(x,y,rgba(m[3],(1-a)**2*136))
    done(f'aura{b}')
    # Dust, fog and dappled light patches.
    begin(116,86)
    for i in range(17):
        x=ri(30,86);y=ri(21,65)
        oval(x,y,ri(14,28),ri(6,19),rgba(g[0],ri(35,50)))
    done(f'shade{b}')
    begin(142,112)
    for i in range(27):
        x=ri(31,107);y=ri(22,83)
        oval(x,y,ri(14,32),ri(10,20),rgba(g[7],ri(32,56)))
    done(f'sun{b}')
    begin(38,40)
    for y in range(7,36):
        tile=ri(0,1)
        box(9,y,20,1,mix(u[2],u[3],tile*.45))
    for x in range(9,30,4):
        line(x,7,x,34,u[1]);line(x+1,7,x+1,34,u[4])
    for y in [5,30]:
        tile_block(6,y,26,6,u)
    vine(9,7,18,g)
    outline();done(f'column{b}')
# Small shared props
for z in range(3):
    begin(28,26)
    for i in range(4):
        box(3+i*5,4,4,18,wood[3+i%2])
        box(3+i*5,4,1,17,wood[5])
        for k in range(3):box(4+i*5,ri(5,18),ri(1,2),ri(1,3),wood[2])
    for y in [2,19]:
        box(2,y,22,4,wood[2]);box(2,y,22,2,wood[4]);box(2,y,22,1,wood[6])
    for x in [2,21]:
        box(x,4,3,16,wood[2]);box(x,4,2,16,wood[4])
        for y in [3,20]:pt(x+1,y,stone[0])
    line(5,18,20,6,wood[1],4);line(5,17,20,5,wood[5],3);line(5,16,19,5,wood[6])
    if z==1:
        line(5,6,20,18,wood[3],4);line(5,5,20,17,wood[4],2)
    outline();done(f'crate{z}')
    begin(26,30)
    oval(13,16,10,11,wood[1])
    for i in range(-8,9,4):
        x=13+i
        line(x,5,x,24,wood[3] if i>=0 else wood[4],3)
        line(x-1,6,x-1,24,wood[5] if i<0 else wood[4])
    for y in [8,19]:
        oval(13,y,10,4,stone[0]);oval(13,y-1,10,3,stone[3])
        box(5,y,6,2,stone[5]);box(6,y,2,1,white)
        oval(13,y-3,9,3,wood[2]);box(8,y-4,6,4,wood[4])
    oval(13,6,9,4,wood[5]);oval(13,6,7,3,wood[1]);oval(13,7,6,2,wood[3])
    line(13,5,13,8,wood[2]);pt(9,6,wood[6])
    outline();done(f'barrel{z}')
    begin(24,25)
    q=[pal('492539 843e46 b3584d d98260 f3b080 ffe0a0'),pal('1c243d 243950 356977 509699 80cbbc e4f7c9'),pal('30223d 4d3756 7b546f a36682 e5938b ffd8a5')][z]
    oval(12,14,9,8,q[1]);oval(11,13,8,7,q[2]);oval(10,12,6,6,q[3]);oval(7,11,2,3,q[4])
    for y in [13,16]:box(4,y,16,1,wood[5])
    for i in range(6,18,3):pt(i,14,white);pt(i+1,15,white)
    box(7,4,10,5,q[2]);oval(12,5,7,3,q[4]);oval(12,5,5,2,q[0])
    outline();done(f'pot{z}')
    begin(42,34)
    rock(19,28,ri(12,17),ri(16,24),stone)
    rock(29,30,9,10,stone)
    rock(9,30,6,7,stone)
    outline();done(f'rock{z}')
roof=pal('241c32 452239 723449 9d4351 c05650 e97e5c ffa769')
def skull(x,y,r,u):
    oval(x,y,r+1,r,u[0]);oval(x,y,r,r-1,u[5]);oval(x,y-2,r-2,r-3,u[6])
    box(x-r+3,y,r*2-5,r+1,u[5])
    for s in [-1,1]:
        oval(x+s*(r//2),y,r//3,r//3,u[0]);pt(x+s*(r//2),y-1,magic[1][3])
    line(x-1,y+4,x,y+2,u[1]);line(x+1,y+4,x,y+2,u[1])
    for k in range(x-r+4,x+r-3,3):box(k,y+r-2,1,3,u[1])
def chain(a,b,c0,h):
    for y in range(b,h,5):
        box(a-2,y,5,5,ink);box(a-1,y,3,4,c0[3])
        pt(a,y+1,c0[1]);line(a-1,y,a+1,y,c0[5])
        box(a,y+2,1,5,c0[1])
def flame(x,y,h,m):
    for i in range(3):
        x0=x+i*4-4
        poly([(x0-4,y),(x0+ri(-4,4),y-h+ri(0,7)),(x0+3,y)],m[1])
        poly([(x0-3,y-1),(x0+ri(-3,3),y-h+ri(4,9)),(x0+2,y-1)],m[3])
    poly([(x-4,y-1),(x+1,y-h+8),(x+4,y-1)],m[5])
def ring(x,y,w,h,p,t=1):
    d.ellipse((x-w,y-h,x+w,y+h),width=t,outline=p)
# Small entrances belong to the surrounding land. Even similar structures
# acquire a coat of snow, rain-darkened moss or fallen flowers by region.
for b in range(5):
    p=trees[b];g=grass[b];a=water[b]
    u=[mix(c,g[0],.2) for c in stone]
    def moss(x,y,w):
        for j in range(w):
            yy=y+ri(-1,1)
            box(x+j,yy,1,ri(2,4),g[1]);box(x+j,yy-1,1,2,g[5 if b!=3 else 7])
            if j%4==0:pt(x+j,yy-2,pick(flowers[b]))
    def garden(kind):
        for s in [-1,1]:
            for i in range(4):
                x=60+s*ri(26,48);y=ri(75,83)
                rock(x,y,ri(4,9),ri(5,9),u)
                if i%2:leaf_mass(x-2,y-4,ri(4,7),p,ri(2,4))
                if b==3:moss(x-5,y-8,11)
            for _ in range(10):
                x=60+s*ri(18,54);y=ri(80,86)
                line(x,y,x+1,y-5,g[2],2);line(x,y,x-2,y-3,g[6])
                if random()<.4:box(x-1,y-6,2,2,pick(flowers[b]))
        outline();done(f'{kind}{b}')
    def brace(x,y,xx,yy,w=6):
        line(x,y,xx,yy,ink,w+2)
        line(x,y,xx,yy,wood[3],w)
        line(x-1,y-2,xx-1,yy-2,wood[5])
        for i,j in [(x,y),(xx,yy)]:box(i-1,j-1,3,3,wood[1]);pt(i-1,j-1,sand)
    def hollow(w,h):
        oval(60,81-h,w,w,ink);oval(60,81-h,w-2,w-2,black)
        box(60-w,81-h,w*2+1,h,black)
        for i in range(4):
            box(61-w,76-i*4,2*w-1,3,mix(wood[2],black,.12+i*.23))
    begin(120,90)
    # Round well. Rope winch, recessed opening and a crooked bucket.
    for x in [39,81]:brace(x,29,x,59)
    brace(32,37,88,37)
    for i in range(8):
        x=54+i*2;box(x,33,2,10,wood[1]);box(x+1,34,1,9,wood[5])
    line(61,39,61,65,wood[4],2);line(61,39,61,65,wood[6])
    brace(88,37,93,44,3)
    for y in [12,18,24]:
        w=29+y//3
        for x in range(60-w,60+w,11):tile_block(x,y,11,7,roof)
    brace(23,31,97,31);moss(24,28,67)
    for x in [32,38,76,83]:vine(x,27,ri(9,18),g)
    for y in [65,74]:
        for i in range(5):
            tile_block(32+i*11,y-abs(i-2)*2,12,10,u)
    oval(60,60,30,11,u[0]);oval(60,59,29,10,u[4])
    oval(60,59,23,8,u[2]);oval(60,60,22,7,black)
    for i in range(10):
        q=i*pi/5
        line(60+cos(q)*29,59+sin(q)*10,60+cos(q)*23,59+sin(q)*8,u[1])
    line(61,51,61,65,wood[4],2);line(61,51,61,62,wood[6])
    for x in [35,40,46,80]:vine(x,64,ri(6,13),g)
    for x in range(72,85,3):line(x,68,x,78,wood[1],3);line(x,68,x,78,wood[4])
    ring(78,69,6,6,steel);oval(78,69,8,3,wood[5]);oval(78,69,6,2,a[2])
    garden('well')
    begin(120,90)
    # Low hillside cellar with two lifted lids and a ladder into shadow.
    for y in range(50,81,9):
        for x in range(20,99,14):tile_block(x,y,14,9,u)
    for x in range(22,98,16):leaf_mass(x,48,13,p,3)
    for s in [-1,1]:
        for i in range(7):
            x=60+s*(19+i*4)
            line(x,43-i,x,79-i,wood[1],5);line(x,44-i,x,78-i,wood[3],3)
            line(x-1,44-i,x-1,73-i,wood[4])
        for y in [47,72]:
            brace(60+s*18,y,60+s*43,y-6,4)
        ring(60+s*39,57,3,4,ink,2)
    box(43,43,35,39,black)
    for x in [52,68]:line(x,59,x,82,wood[3],3)
    for y in [62,69,76]:box(52,y,18,3,wood[3]);box(52,y,18,1,wood[5])
    moss(40,40,42);garden('cellar')
    for kind in [('mill','barrow','stump','mine','arch')[b],'den']:
        begin(120,90)
        if kind=='mill':
            for i in range(10):tile_block(18+i*8,33,9,47,wood)
            for i in range(5):tile_block(24+i*15,74,15,9,u)
            for j in range(4):
                for x in range(19-j*3,95+j*3,10):tile_block(x,13+j*6,10,8,roof)
            brace(14,37,106,37);moss(22,12,71)
            for x in [24,51,65,87,94]:vine(x,12,ri(14,28),g)
            hollow(13,26)
            for x in [43,77]:brace(x,42,x,81)
            brace(41,42,79,42)
            for r,col in [(21,ink),(19,wood[4]),(17,wood[2])]:ring(30,61,r,r,col,3)
            for i in range(8):
                q=i*pi/4;brace(30,61,30+int(cos(q)*18),61+int(sin(q)*18),2)
            oval(30,61,5,5,stone[1]);oval(29,60,3,3,sand)
            lantern(79,53)
        elif kind in ['barrow','den','arch','mine']:
            for x in range(19,106,9):
                y=ri(79,82);h=int(52-abs(x-60)*.6)
                rock(x,y,13,h,u)
                if kind!='mine':leaf_mass(x-1,y-h+5,11,p,ri(2,4))
                else:moss(x-9,y-h,16)
            if kind=='den':
                for x in [27,34,85,98]:
                    leaf_mass(x,64,14,p,ri(1,3))
                    mushroom(x,76,4,8,trees[1])
                hollow(16,11)
                for i in range(11):
                    q=i*pi/10
                    rock(60+round(cos(q)*20),77-round(sin(q)*23),6,10,u)
                for x in [35,43,78,83]:vine(x,42,ri(8,26),g)
            else:
                hollow(17,25)
                if kind=='barrow':
                    for x in [38,82]:tile_block(x-6,40,12,42,u)
                    tile_block(28,29,64,12,u);moss(26,28,65)
                    for x in [36,44,71,83]:vine(x,31,ri(8,16),g)
                    for x in [31,90]:lantern(x,58)
                elif kind=='mine':
                    for x in [36,84]:
                        brace(x,33,x,81,9);brace(x,57,60,33,6)
                        for y in [46,73]:tile_block(x-5,y,11,6,stone)
                        lantern(x,57)
                    brace(28,34,92,34,10);moss(25,28,68)
                    for x in [51,69]:line(x,66,x,87,u[1],4);line(x,66,x,86,u[5])
                else:
                    for x in [36,83]:
                        tile_block(x-5,43,11,37,u);tile_block(x-8,73,17,9,u)
                        vine(x+3,39,22,g)
                    for i in range(13):
                        q=i*pi/12
                        tile_block(54+round(cos(q)*24),43-round(sin(q)*26),12,11,u)
                    for x in [24,39,74,90]:leaf_mass(x,28,11,p,4)
                    for x in [36,83]:lantern(x,55)
        else:
            for x in range(28,96,6):
                y=ri(21,32);xx=x+int((x-60)*.44)
                line(x,y,xx,81,wood[1],9);line(x,y,xx,81,wood[3],6)
                line(x-2,y,xx-2,79,wood[4],2)
                if x%4==0:vine(x,y,ri(11,32),g)
            for x in [35,83]:
                brace(x,52,x+(x-60)*.7,27,8)
                mushroom(x-2,51,11,9,p)
            oval(60,26,34,8,wood[4]);oval(60,26,28,6,wood[1]);oval(60,26,23,4,wood[3])
            hollow(15,20)
            for x in [28,35,82,88]:
                mushroom(x,74,8,ri(11,16),p)
                leaf_mass(x,79,7,g+[white],2)
        garden(kind)
# Inhabited only by wildflowers. These landmarks never lead below.
for k in range(3):
    begin(138,96)
    u=pal('262338 3c3441 564552 76606a 968185 b59b8d d5c090')
    if k==0:
        # Broken half-timbered inn. The window is boarded shut.
        for x in [16,58,100]:
            h=ri(42,71)
            tile_block(x,85-h,7,h,wood)
            line(x+2,85-h,x+2,79-h,wood[4])
        line(58,36,103,80,wood[1],7);line(58,35,103,79,wood[4],4)
        line(58,34,103,78,wood[5])
        line(17,32,66,13,wood[1],8);line(17,30,66,11,wood[3],5)
        line(17,28,66,9,wood[5],2)
        for x,h in [(16,39),(31,21),(46,31),(61,46),(76,24),(91,31)]:
            for y in range(78,78-h,-8): tile_block(x,y,15,8,u)
        for x,y in [(13,31),(33,24),(53,17)]:
            tile_block(x,y,16,6,roof)
        for x in [22,49]:
            tile_block(x,34,5,35,wood)
        for y in [31,62]:tile_block(20,y,37,5,wood)
        for y in [42,53]:
            line(18,y+4,57,y-2,wood[1],6);line(18,y+3,57,y-3,wood[4],4)
            line(18,y+1,57,y-5,wood[5]);pt(23,y+2,ink);pt(50,y-2,ink)
        for y in range(74,13,-8):
            tile_block(97,y,18,8,u)
        tile_block(96,11,13,7,u)
        for x,y in [(14,28),(26,30),(59,15),(102,15),(109,21)]:
            vine(x,y,ri(20,41),grass[0])
    elif k==1:
        # A fallen clock face tangled in ivy, beside two snapped columns.
        for x,h in [(20,63),(101,26)]:
            for y in range(81,81-h,-9): tile_block(x,y,18,9,u)
            tile_block(x-6,81-h,28,7,u);tile_block(x-4,81-h-5,20,5,u)
            for n in range(4):vine(x+n*5,81-h,ri(8,27),grass[0])
        for w,col in [(32,u[0]),(31,u[3]),(27,u[2]),(24,wood[4]),(23,wood[2]),(21,u[0])]:
            oval(67,58,w,w,col)
        for n in range(12):
            x=cos(pi*n/6);y=sin(pi*n/6)
            line(67+19*x,58+19*y,67+16*x,58+16*y,sand,1)
            if n%3==0:gem(67+round(x*27),58+round(y*27),wood)
        line(67,58,64,44,wood[5],2);line(67,58,79,63,sand,2)
        oval(67,58,2,2,wood[6])
        for x in [40,44,51,55,61,87,93]:
            vine(x,56-round((28*28-min(27,abs(x-67))**2)**.5),ri(14,34),grass[0])
        for x in range(44,83,11):leaf_mass(x,33+ri(-6,3),7,trees[0],2)
        d.line([(61,44),(69,63),(59,70),(66,74),(68,83)],u[1],3)
    else:
        # The last stone courses of an abandoned garden with a broken urn.
        for x in range(19,110,13):
            for y in range(82,ri(32,66),-8):tile_block(x,y,14,8,u)
        for x in [19,108]:
            for y in range(27,81,10):tile_block(x-6,y,15,11,u)
            tile_block(x-9,23,21,8,u);tile_block(x-6,18,15,7,u)
            leaf_mass(x,18,9,trees[0],3)
            for j in [-4,1,7]:vine(x+j,24,ri(16,37),grass[0])
        for x in range(34,98,9):
            y=ri(29,49);leaf_mass(x,y,10,trees[0],2);vine(x,y,ri(13,24),grass[0])
        for y in [76,82]:tile_block(45,y,48,7,u)
        oval(68,51,21,22,u[1]);oval(67,52,20,19,u[3]);oval(64,50,13,16,u[4])
        for y,w in [(33,19),(41,18),(67,14),(72,17)]:tile_block(68-w,y,2*w,5,u)
        d.line([(71,34),(66,54),(73,59),(70,69)],u[0],2)
        for x in [54,67,75,83]:
            leaf_mass(x,31,7,trees[0],4);vine(x,31,ri(12,27),grass[0])
    for x in [16,30,44,83,97,110,121]:
        if ri(0,1): leaf_mass(x,83,ri(5,11),trees[0],3)
        else: rock(x,89,ri(5,10),ri(6,13),u)
    for j in range(27):
        x=ri(10,126);y=ri(84,92)
        box(x,y,ri(1,4),1,pick(grass[0][1:5]))
        if j%3==0:
            line(x,y,x-1,y-5,grass[0][4],2);box(x-2,y-7,3,3,pick(flowers[0]));pt(x-1,y-6,white)
    outline()
    for biome in range(5):
        layer=im.copy()
        # Match the leaves and weathering to the surrounding land.
        if biome:
            lookup=dict(zip(trees[0],trees[biome]))
            lookup.update(dict(zip(grass[0],grass[biome])))
            pixels=layer.get_flattened_data() if hasattr(layer,"get_flattened_data") else layer.getdata()
            layer.putdata([lookup.get(px,px) for px in pixels])
        sprites[f'ruin{biome}_{k}']=layer
for i,(w,h) in enumerate([(24,4),(36,7),(46,9),(37,5)]):
    begin(w*2,h*2)
    oval(w,h,w,h,rgba(ink,48));oval(w,h,int(w*.78),int(h*.8),rgba(ink,75))
    oval(w,h,int(w*.49),int(h*.62),rgba(ink,88))
    done(f'shadow{i}')
# Floor details, luminous chamber seal and environmental decals.
for b in range(5):
    m=magic[b]
    begin(200,158)
    for w in [64,69,87,90,96]:
        h=int(w*.76)
        d.ellipse((100-w,79-h,100+w,79+h),outline=rgba(m[2],120))
    for k in range(12):
        a=k*pi/6
        x=100+round(cos(a)*77);y=79+round(sin(a)*59)
        gem(x,y,m)
        for k2 in [-2,-1,1,2]:
            a2=a+pi*k2/32
            line(100+cos(a2)*74,79+sin(a2)*56,100+cos(a2)*81,79+sin(a2)*62,rgba(m[2],132))
    for k in range(5):
        a=k*2*pi/5-pi/2
        pts=[]
        for sign,dist in [(0,58),(1,32),(0,12),(-1,32)]:
            j=a+sign*.42
            pts.append((100+round(cos(j)*dist),79+round(sin(j)*dist*.76)))
        d.line(pts+[pts[0]],fill=rgba(m[3],103),width=2)
    done(f'seal{b}')
for k in range(3):
    begin(22,18)
    for i in range(4):
        x=ri(4,16);y=ri(3,13)
        line(x,y,x+ri(-6,6),y+ri(-4,4),sand,1)
    if k!=2:
        oval(11,8,5,4,ink);oval(11,7,4,3,sand);box(9,9,5,3,sand)
        for x in [9,12]:box(x,7,2,2,ink);pt(x+1,11,ink)
        box(9,5,4,1,white)
    done(f'bones{k}')
begin(32,48)
box(12,1,5,45,wood[0]);box(13,2,3,43,wood[3]);box(13,3,1,43,wood[5])
for y,s in [(8,1),(20,-1)]:
    poly([(4,y),(25,y),(25+s*5,y+5),(25,y+10),(4,y+10)],wood[0])
    box(5,y+1,20,8,wood[3]);box(5,y+1,20,1,wood[5])
    line(15,y+5,15+s*6,y+5,sand);line(15+s*6,y+5,15+s*3,y+3,sand);line(15+s*6,y+5,15+s*3,y+7,sand)
    pt(12,y+3,ink);pt(12,y+7,ink)
outline();done('sign')
begin(31,47)
box(9,2,5,41,wood[0]);box(10,3,3,39,wood[3]);box(10,4,1,38,wood[5])
box(7,4,20,5,wood[0]);box(8,5,18,2,wood[4])
line(13,16,19,9,wood[1],2)
line(22,9,22,13,ink)
lantern(22,18)
outline();done('post')
# Detailed shoreline transitions, distant caverns and landmark flourishes.
for b in range(5):
    g=grass[b];p=trees[b];a=water[b];u=walls[b];m=magic[b]
    q=dirt[b];v=floors[b]
    for side in range(4):
        begin(24,24)
        depth=2
        for i in range(24):
            if i%4==0:depth=max(2,min(5,depth+ri(-1,1)))
            h=depth+ri(0,1)
            box(i,0,1,h+9,rgba(a[3],117))
            box(i,0,1,h+6,rgba(a[4],131))
            box(i,0,1,h+3,a[4])
            if i%7<5:pt(i,h+2,a[5])
            box(i,0,1,h+1,g[0]);box(i,0,1,h-1,g[2]);box(i,0,1,max(1,h-2),g[4])
        im.paste(im.rotate(-side*90))
        done(f'bank{b}_{side}')
        begin(24,24)
        for x in range(19):
            for y in range(19):
                dist=hypot(x-20,y-20)+sin(x*1.8)*.4+cos(y)*.4
                if dist>22:pt(x,y,g[4])
                elif dist>21:pt(x,y,g[2])
                elif dist>20:pt(x,y,g[0])
                elif dist>19:pt(x,y,a[5])
                elif dist>18:pt(x,y,a[4])
                elif dist>16:pt(x,y,rgba(a[4],140))
        im.paste(im.rotate(-side*90))
        done(f'curve{b}_{side}')
        # Upper walls, floor lip and illuminated seams.
        begin(24,24)
        for i in range(2):
            if b in [0,1,4]:
                tile_block(i*12,0,12,8,u)
                box(i*12+1,1,9,2,u[4]);pt(i*12+1,1,u[5])
                box(i*12+1,5,10,1,u[1]);box(i*12+1,6,10,1,u[2])
            else:
                rock(i*12+5,7,8,ri(9,11),u)
                if b==3:
                    x=i*12+ri(1,8)
                    box(x,4,ri(2,5),1,m[2])
                    pt(x,5,m[3])
        im.paste(im.rotate(-side*90))
        done(f'rim{b}_{side}')
    for k in range(3):
        begin(36,26)
        if b==3:
            for i in range(4):
                x=ri(5,29);y=ri(5,21)
                poly([(x-4,y),(x-1,y-3),(x+4,y-1),(x+3,y+1),(x-2,y+2)],a[3])
                line(x-4,y,x-1,y-3,a[5])
                line(x-1,y-3,x+4,y-1,g[6])
        elif k<2:
            for i in range(4):
                x=ri(6,28);y=ri(6,20)
                oval(x,y,5,3,a[1]);oval(x,y-1,4,2,g[1 if i%2 else 2])
                line(x-3,y-2,x+1,y-3,g[5]);line(x,y-1,x+4,y,a[2])
            if k==1:
                for s in [-1,1]:
                    line(x,y-2,x+s*3,y-4,flowers[4][1],2)
                    pt(x+s,y-4,flowers[4][3])
                box(x-1,y-4,2,2,white)
        else:
            for x in range(9,27,3):
                h=ri(7,16);y=ri(18,24)
                line(x,y,x+2,y-h,g[1],2)
                line(x,y,x-3,y-h+3,g[5])
                if x%2:
                    box(x+1,y-h-3,2,4,wood[1]);box(x+1,y-h-4,1,4,wood[4])
                box(x-2,y,5,1,a[4])
        done(f'pond{b}_{k}')
        begin(96,80)
        # Crag shadows and isolated structures receding into the distance.
        col=[mix(ink,c,.65) for c in u]
        if b==0:
            for x in [18,76]:
                box(x,5,7,69,u[0]);box(x+1,6,3,64,u[2]);box(x+2,5,1,64,u[4])
                for y in (13,31,59):
                    box(x-1,y,9,4,u[0]);box(x-1,y,9,1,u[3]);pt(x+3,y+1,u[5])
            for y in [12,56]:
                box(6,y,82,6,u[0]);box(6,y+1,82,3,u[2]);box(6,y,82,1,u[4])
            line(25,17,41,53,u[1],4);line(24,17,40,53,u[3])
            for i in range(15):pt(ri(12,85),ri(15,58),u[3])
            # cobweb
            for i in range(6):line(76,17,76-i*4,38-i*4,u[3])
            for i in [4,8,13]:
                line(76,17+i,76-i//2,16+i//2,u[4]);line(76-i//2,16+i//2,76-i,17,u[4])
        elif b==1:
            for x in [26,67]:
                for y in range(28,66,9):tile_block(x-7,y,14,9,col)
                tile_block(x-9,63,19,7,col)
                tile_block(x-10,24,20,7,col)
            for i in range(9):
                z=i*pi/8
                x=47+round(cos(z)*21);y=27-round(sin(z)*17)
                tile_block(x-4,y-4,9,9,col)
            for x in [38,44,50,56]:
                box(x,18,2,49,u[0]);box(x,19,1,46,u[2])
            for i in range(3):rock(ri(31,65),ri(66,73),ri(7,13),ri(5,12),col)
        else:
            for i in range(6):
                x=ri(18,75)
                rock(x,ri(52,65),ri(8,18),ri(9,27),col)
            for i in range(4):
                x=ri(24,70);y=ri(43,58)
                if b==2:mushroom(x,y,ri(7,18),ri(18,31),m if i==2 else u)
                elif b==3:
                    h=ri(16,41)
                    rock(x,y,ri(7,14),h,u)
                    line(x-4,y-h//2,x-2,y-h+3,m[2])
                    pt(x-1,y-h+3,m[4])
                else:crystal(x,y,ri(5,11),ri(19,39),ri(-14,14),m if i==1 else u)
            for i in range(17):
                x=ri(11,77);y=ri(59,68)
                box(x,y,ri(2,12),1,u[1])
        done(f'depth{b}_{k}')
    # Distinct lower trunks, foliage and debris at the foot of each tree.
    for z in range(3):
        begin(56,56)
        im.paste(sprites[f'trunk{z}'])
        if b==2 and z==2:
            begin(56,56)
            poly([(23,7),(32,7),(34,39),(42,50),(35,51),(25,49),(13,51),(21,40)],p[2])
            poly([(24,9),(29,9),(28,37),(24,47),(17,50),(22,40)],p[5])
            line(26,17,23,43,p[7],2)
            line(30,17,32,41,p[4],1)
            mushroom(39,49,6,8,magic[2])
            outline()
        if z==0:
            leaf_mass(42,45,6,p,2)
            for x in [11,16,20]:
                line(x,49,x-3,ri(42,46),g[2],2);line(x,49,x+1,43,g[5])
            mushroom(15,48,3,4,m if b==2 else trees[1])
        elif z==1:
            vine(24,28,19,g)
            leaf_mass(15,46,5,p,3)
            for x in [31,38,43]:
                line(x,49,x+2,ri(44,49),g[1],2);pt(x+1,46,g[5])
        else:
            rock(17,51,5,5,stone)
            rock(10,51,3,4,stone)
        if b==3:
            for x in [16,35,42]:
                oval(x,48,5,2,g[5]);oval(x-1,47,4,1,g[7])
        done(f'base{b}_{z}')
    # Ancient role-specific monuments for dungeon rooms.
    begin(64,74)
    if b==0:
        tile_block(5,63,54,8,u)
        box(7,17,50,48,u[0])
        for x in [8,52]:
            box(x,16,4,50,u[2]);box(x,17,1,45,u[5])
        for y in [28,44,60]:
            tile_block(11,y,42,5,u)
            for x in range(13,50,4):
                h=ri(6,11)
                col=pick([trees[1][2],stone[2],u[4],grass[0][0],dirt[4][1]])
                box(x,y-h,3,h,col);pt(x+1,y-h+2,sand);box(x,y-3,3,1,u[5])
        tile_block(5,11,54,7,u)
        tile_block(9,7,46,5,u)
        for x in (14,26,44):box(x,5,4,2,wood[3])
        line(10,49,39,58,wood[1],3);line(10,48,39,57,wood[4])
        vine(51,11,23,grass[0])
    if b==1:
        for y in range(22,63,8):
            tile_block(13,y,38,8,u)
        oval(32,21,19,15,u[0]);oval(32,21,17,14,u[3])
        oval(32,24,12,12,u[0]);box(20,24,25,36,u[0])
        for y in [29,43,57]:
            box(19,y,27,2,u[4])
            for x in [23,32,41]:
                oval(x,y-6,4,4,u[5]);box(x-2,y-4,5,3,u[5])
                pt(x+1,y-2,u[2]);pt(x-1,y-2,u[2])
                box(x-2,y-6,2,2,u[0]);box(x+1,y-6,2,2,u[0])
        tile_block(10,60,44,5,u);tile_block(8,65,48,6,u)
        gem(32,10,m)
        for x in [13,47]:vine(x,21,29,grass[0])
    if b==2:
        for x,h,r in [(33,40,24),(15,28,11),(48,19,13),(28,11,8)]:
            mushroom(x,66,r,h,m)
            for i in range(r//2):
                x1=x+ri(-r//2,r//2);y1=64-h-ri(0,max(1,r//3))
                oval(x1,y1,1,1,m[4]);pt(x1,y1-1,m[5])
            line(x-1,66-h//2,x-2,65,m[2],2)
            if r>12:
                vine(x-r+2,69-h,ri(6,19),trees[2])
                vine(x+r-2,69-h,ri(6,19),trees[2])
        for x in [18,26,45]:rock(x,69,7,7,u)
    if b==3:
        tile_block(11,63,42,7,u)
        for y in range(36,60,8):tile_block(19,y,26,8,u)
        for x in [18,42]:tile_block(x,37,5,25,u)
        tile_block(15,57,34,7,u);tile_block(15,38,34,5,u)
        oval(32,33,21,8,u[0]);oval(32,30,22,7,u[4]);oval(32,29,18,5,u[1])
        for i in range(18):
            x=ri(17,45);h=ri(9,22)
            poly([(x-2,29),(x+ri(-4,4),29-h),(x+3,29)],pick(m[1:4]))
        for x in range(20,46,4):line(x,ri(17,26),x+1,30,pick(m[3:]),3)
        gem(32,49,m)
        for _ in range(14):pt(ri(15,45),ri(5,20),pick(m[2:]))
    if b==4:
        for x in range(12,55,8):rock(x,66,9,13,u)
        for x,h,w,a0 in [(37,41,8,14),(26,37,8,-13),(32,58,10,3),(38,25,7,8),(21,20,6,-7)]:
            crystal(x,64,w,h,a0,m)
            line(x-w+1,56,x-w+1,53,m[4]);pt(x-w+1,52,m[5])
        for x in [23,38,48]:crystal(x,69,3,10,ri(-4,4),m)
    outline();done(f'monument{b}')
    begin(64,52)
    # Faded tapestries, fragmented flags and discarded bones.
    if b in [0,1]:
        cloth=pal('411f31 68303a 883647 a94446 d07f53 e0ac6e') if b==0 else pal('2b2432 403245 57425a 724c66 8c6978 bb957b')
        box(5,3,54,46,cloth[0]);box(6,4,52,44,cloth[2])
        for x in [8,54]:
            box(x,4,2,44,cloth[4]);box(x+1,4,1,44,cloth[5])
        for y in [6,44]:box(8,y,48,2,cloth[4])
        for i in range(7):
            for y in (3,46):
                x=i*8+8;box(x,y,4,3,cloth[1]);pt(x+2,y+1,cloth[4])
        for h in [11,14]:
            d.line([(32,26-h),(32+h,26),(32,26+h),(32-h,26),(32,26-h)],fill=cloth[4])
        for i in range(64):
            x=ri(4,61);y=ri(4,47)
            box(x,y,ri(1,5),1,cloth[1])
        for i in range(12):
            x=ri(6,56);y=pick([4,46])
            line(x,y,x+ri(-7,7),y+ri(-4,4),(0,0,0,0),ri(1,3))
    else:
        for i in range(12):
            x=ri(6,58);y=ri(6,48)
            oval(x,y,ri(3,9),ri(1,4),v[1])
            for _ in range(3):
                x1=x+ri(-4,4);y1=y+ri(-3,3)
                box(x1,y1,ri(1,4),1,pick(v[2:4]))
        for _ in range(2):
            x=ri(9,25);y=ri(9,24)
            for i in range(7):
                x1=x+ri(0,6);y1=y+ri(-3,4)
                line(x,y,x1,y1,v[0],2)
                line(x,y,x1,y1,m[2 if i%3 else 3])
                x=x1;y=y1
    done(f'floor_mark{b}')
# Two floor-specific sets complement the middle-floor monuments.
for b in range(5):
    u=walls[b];m=magic[b]
    begin(64,74)
    if b==0:
        # Larder stacked with jars, bulbs and baskets.
        tile_block(9,60,44,9,wood)
        for x in [10,48]:tile_block(x,18,5,44,wood)
        for y in [15,37,56]:
            tile_block(6,y,52,6,wood)
        for y in [35,55]:
            for x in [19,32,45]:
                p=pick([trees[1],magic[0],grass[0],stone])
                oval(x,y-6,5,6,p[1]);oval(x-1,y-6,4,6,p[3])
                box(x-2,y-13,5,3,wood[4]);box(x-4,y-10,8,2,sand)
                box(x-3,y-7,2,3,p[5])
        for x in [10,24,39,53]:
            vine(x,16,ri(5,21),grass[0])
        for x in [19,27,43]:
            oval(x,12,5,3,pick(roof[3:6]));pt(x-1,11,white);pt(x,8,wood[2])
    if b==1:
        # Last lights of a vigil.
        tile_block(7,63,50,8,u);tile_block(15,47,34,16,u)
        tile_block(10,42,44,6,u);tile_block(18,34,28,8,u)
        for x,y in [(19,37),(43,37),(15,41),(50,41),(27,36),(36,35),(31,37)]:
            h=ri(7,21);box(x-2,y-h,5,h,u[4]);box(x-1,y-h,3,h,sand)
            box(x-2,y-h,4,2,white);box(x-2,y-h,1,5,white)
            line(x,y-h-3,x+1,y-h-8,m[2],3);line(x,y-h-3,x,y-h-6,m[5])
        skull(32,53,8,u);vine(49,42,16,grass[0])
    if b==2:
        # Spore-filled fallen logs.
        for x,y,r in [(28,53,18),(36,34,14),(47,56,11),(15,60,10)]:
            rock(x,y,r,r,wood)
            leaf_mass(x,y-r+3,r-3,trees[0],1)
            for j in range(3):
                mushroom(x+ri(-9,9),y,ri(4,7),ri(8,13),m)
        for x in [24,30,40]:vine(x,37,ri(10,22),grass[0])
    if b==3:
        # Iron cauldron lifted on a fire grate.
        for x in [19,45]:
            line(x,42,x-3,65,u[1],6);line(x,43,x-3,65,u[5],2)
        flame(31,65,18,m)
        for j in range(5):tile_block(7+10*j,64,10,6,u)
        oval(32,37,20,17,u[0]);oval(32,36,18,16,u[3])
        oval(35,36,15,14,u[2]);oval(32,33,23,9,u[0])
        oval(32,31,23,8,u[5]);oval(32,31,21,6,u[0])
        oval(32,32,18,5,m[1])
        for i in range(18):box(ri(18,46),ri(28,34),ri(2,4),1,pick(m[2:5]))
        for x in [12,52]:
            chain(x,12,u,29);tile_block(x-3,10,8,6,u)
    if b==4:
        # Fractured columns holding a prism.
        for x in [19,45]:
            tile_block(x-7,56,14,9,u);tile_block(x-5,25,10,33,u);tile_block(x-7,19,14,9,u)
            crystal(x,19,4,14,0,m)
        tile_block(10,64,44,6,u)
        crystal(32,60,9,34,0,m)
        for x in [11,53]:crystal(x,67,5,21,-3 if x<32 else 3,m)
    outline();done(f'upper{b}')
    # Five heraldic standards hung in each final ward.
    begin(64,74)
    cloth=[pal('291d36 412957 663f70 b57089 d9957e ffca82'),
           pal('222135 343349 496666 659a7a a9c384 f1e7a2'),
           pal('142239 14384e 23576a 399b9e 58d8b3 e0ffbf'),
           pal('28172d 471b2e 792332 c23a34 ff8540 ffe57a'),
           pal('191632 29204c 403577 7b55ba 98acfa e0ceff')][b]
    tile_block(8,65,48,6,u);tile_block(13,59,38,7,u)
    for x in [14,46]:
        tile_block(x-2,10,7,54,u)
        tile_block(x-4,55,11,6,u)
        tile_block(x-4,7,11,7,u)
        gem(x+1,6,m)
    tile_block(7,12,50,5,wood)
    for x in range(20,45):
        length=27+int(10*sin((x-20)/24*pi))+ri(0,4)
        col=cloth[2+int(cos(x*0.63)>0)]
        if x in [20,21,43,44]:col=cloth[4]
        box(x,16,1,length,col)
        if x%3:pt(x,16+length,cloth[5])
    ring(32,32,8,8,cloth[4]);gem(32,32,cloth)
    for i in range(b+1):box(32-b*2+i*4,43,2,3,cloth[5])
    for x in [11,51]:
        if b==2:mushroom(x,66,7,12,m)
        elif b==4:crystal(x,66,5,17,-2 if x<30 else 2,m)
        else:
            tile_block(x-4,63,9,6,u);flame(x,62,16,m)
    outline();done(f'lower{b}')
# The wading spot is the same water colour as the Violet Fen, with just
# three little strands of silver waterweed and a lip of flat stones.
begin(52,38)
for x in [7,44]:
    for off in [-4,0,3]:
        line(x,26,x+off,14+ri(-5,5),grass[2][1],2);line(x,25,x+off,15,grass[2][5])
        box(x+off-1,13,3,2,mint[3])
for x,y,w in [(15,26,6),(27,29,5),(37,27,6),(22,18,6),(30,9,4)]:
    oval(x,y,w,2,water[2][1]);oval(x,y-1,w-1,2,water[2][4])
    box(x-w+2,y-2,w,1,water[2][5])
done('wade')
for opened in [0,1]:
    begin(34,36)
    gold=pal('441f27 7c3d29 bd662a f1a32e ffda57 fffec2')
    y=10 if opened else 19
    oval(17,y,13,7,wood[0]);oval(17,y,12,6,wood[3])
    box(4,y,26,7,wood[2]);box(5,y,24,6,wood[4])
    for j in [y-3,y+1,y+4]:
        box(7,j,20,2,wood[1]);box(7,j,20,1,wood[5])
    for x in [7,23]:
        box(x,y-5,4,11,gold[1]);box(x,y-4,3,9,gold[3]);box(x,y-2,2,3,gold[5])
    if opened:
        oval(17,y,11,5,wood[1]);box(6,y,23,8,wood[1])
        box(7,y+2,20,5,ink);oval(17,19,13,4,wood[5]);oval(17,20,13,3,black)
    box(4,23,26,10,wood[1]);box(5,24,24,8,wood[3]);box(5,26,24,3,wood[2])
    for x in [5,10,23,28]:
        box(x-1,22,3,11,gold[2]);box(x-1,22,2,10,gold[3]);pt(x-1,26,gold[5])
    for j in [22,31]:
        box(3,j,28,3,gold[1]);box(3,j,28,2,gold[3]);box(6,j,21,1,gold[4])
    if not opened:
        oval(17,24,5,5,gold[0]);oval(17,23,4,4,gold[4])
        gem(17,23,mint)
        pt(14,21,white)
    outline();done('chest_open' if opened else 'chest')
# Hand-shaped tree silhouettes. Branches and foliage sway separately from
# the rooted trunk. Each canopy is lit with its own regional palette.
for b in range(5):
    g=grass[b];p=trees[b]
    for z in range(3,8):
        begin(56,56)
        birch=pal('242338 474151 646074 a8a2a2 c9c09e e9d5b2 fff9e3')
        bark=birch if z==3 else wood if z!=7 else [mix(c,stone[i],.55) for i,c in enumerate(wood)]
        leaves=[mix(c,g[min(7,i)],.32) for i,c in enumerate(p)]
        if z==3:leaves=[mix(c,trees[0][i] if b!=3 else white,.12) for i,c in enumerate(p)]
        if z==4:leaves=[mix(c,trees[1][i] if b in [0,1] else trees[4][i],.21) for i,c in enumerate(p)]
        if z==5:leaves=[mix(c,g[min(i,7)],.5) for i,c in enumerate(p)]
        if z==6:leaves=p
        def branch(pts,w):
            d.line(pts,fill=bark[0],width=w+2,joint='curve')
            d.line(pts,fill=bark[3],width=w,joint='curve')
            d.line([(x-1,y-1) for x,y in pts],fill=bark[5],width=max(w//3,1))
        drift=[-2,7,3,0,-6][z-3]
        for s in [-1,1]:
            branch([(28,40),(28+s*10,48),(28+s*ri(13,22),50)],3)
        branch([(28,51),(28+drift,32),(28,18),(28,9)],[7,14,11,6,9][z-3])
        for j in range(11):
            y=ri(12,48);x=28+round(drift*(1-abs(y-32)/24))
            if z==3:box(x-ri(0,4),y,ri(2,5),1,bark[1])
            else:line(x+2,y,x+ri(-1,3),y+ri(2,6),pick(bark[1:3]))
        for x in [12,17,39,44]:
            if b==3:oval(x,50,5,2,g[6]);oval(x-1,49,3,1,white)
            else:
                for j in range(5):line(x,51,x+ri(-4,4),46-ri(0,6),pick(g[2:6]))
        if z==7:
            oval(25,31,4,5,bark[1]);oval(25,32,3,4,ink)
            mushroom(18,50,4,4,trees[1])
        outline();done(f'base{b}_{z}')
        begin(116,116)
        if z==3:
            # Split birch with light bark and a tall narrow crown.
            branch([(56,87),(53,71),(58,29)],5)
            for s in [-1,1]:branch([(54,75),(58+s*14,62),(58+s*17,37)],3)
            for x,y,r,tone in [(56,44,20,2),(43,64,16,1),(68,64,18,2),(72,46,15,3),
                                (42,42,13,3),(54,28,16,4),(45,51,11,4),(58,20,10,5)]:
                leaf_mass(x,y,r,leaves,tone)
        if z==4:
            # Old gnarled oak or flowering plum.
            for pts in [[(61,91),(50,78),(26,74),(21,52)],
                        [(61,87),(83,67),(90,42)],[(60,79),(65,59),(53,33)]]:
                branch(pts,8)
            for x,y,r,tone in [(36,55,18,1),(78,62,16,1),(56,44,23,2),(22,62,15,2),
                            (90,47,18,3),(41,42,19,3),(73,32,18,4),(23,50,11,4),(49,29,17,5)]:
                leaf_mass(x,y,r,leaves,tone)
            for x,y in [(26,69),(81,63),(41,51),(86,51)]:
                vine(x,y,ri(11,24),g)
        if z==5:
            # A willow's arcs reach down to the ground.
            for s in [-1,1]:branch([(60,85),(60+s*22,62),(60+s*38,48)],6)
            for x,y,r,tone in [(57,49,21,2),(29,60,17,1),(89,53,16,1),(37,46,19,3),
                              (77,44,19,3),(56,34,21,4)]:
                leaf_mass(x,y,r,leaves,tone)
            for i in range(39):
                x=ri(18,98);y=ri(34,48)+abs(x-58)//3
                n=ri(13,32)+abs(x-58)//2
                q=leaves[ri(0,2):]
                vine(x,y,n,q)
                if i%4==0:box(x,y+n,2,3,pick(flowers[b]))
        if z==6:
            # Young tree and berries.
            branch([(58,87),(49,78),(52,66)],4)
            for x,y,r,tone in [(58,72,15,1),(45,73,12,2),(68,69,14,2),(50,61,14,4),(58,53,11,5)]:
                leaf_mass(x,y,r,leaves,tone)
            for i in range(15):
                x=ri(41,74);y=ri(62,76)
                oval(x,y,2,2,leaves[1]);oval(x,y-1,1,1,pick(flowers[b]));pt(x,y-2,white)
        if z==7:
            branch([(54,92),(46,71),(61,56),(56,37),(65,18)],6)
            for pts in [[(48,76),(26,64),(20,48),(23,35)],[(19,50),(11,44),(10,32)],
                        [(27,64),(34,52),(32,44)],[(57,50),(42,36),(45,16)],
                        [(43,27),(33,23),(32,18)],[(61,30),(79,19),(77,10)],
                        [(56,64),(84,55),(90,36),(104,28)],[(87,45),(78,38),(77,32)],
                        [(81,57),(98,58),(106,45)]]:
                branch(pts,2)
            for x,y in [(18,48),(58,38),(92,53),(47,71)]:
                if b==3:
                    oval(x,y,6,2,g[6]);oval(x-2,y-1,4,1,white)
                else:vine(x,y,ri(6,18),g)
            # A raven on the high branch.
            oval(75,47,5,4,ink);oval(78,43,3,3,ink)
            line(72,48,67,54,ink,3);box(81,43,3,1,wood[4]);pt(79,42,white)
            box(71,46,6,2,stone[1]);line(74,48,74,54,ink);line(77,47,77,54,ink)
        if b==4 and z!=7:
            for i in range(72):
                x=ri(16,99);y=ri(18,88)
                if im.getpixel((x,y)) in leaves[2:]:
                    box(x-1,y,3,1,p[7]);box(x,y-1,1,3,p[8]);pt(x,y,white)
        outline();done(f'crown{b}_{z}')
    for k in range(4):
        begin(50,34)
        for i in range(8):
            x=ri(7,43);y=ri(18,30)
            if b==0:
                # Ferns, daisies and red-capped toadstools.
                if k==2:mushroom(x,y,ri(3,6),ri(5,11),trees[1])
                else:
                    s=ri(-8,8);line(x,y,x+s,y-12,g[2],2)
                    for j in [4,7,10]:
                        xx=x+s*j//12
                        line(xx,y-j,xx-3,y-j-3,g[4],2);line(xx,y-j,xx+3,y-j-2,g[6])
                    if k==1:oval(x+s,y-12,2,2,white);pt(x+s,y-12,wood[5])
            if b==1:
                # Bent wheat and scattered leaf litter.
                if k<2:
                    line(x,y,x-2,y-12,g[0],2);line(x,y,x-2,y-12,g[5])
                    for j in range(4):
                        box(x-j%2*2-2,y-10-j*2,3,2,g[2]);box(x-j%2*2-2,y-11-j*2,2,2,g[7])
                else:oval(x,y,4,2,p[2]);line(x-2,y-2,x+3,y,p[5]);pt(x,y-1,p[7])
            if b==2:
                if k<2:mushroom(x,y,ri(2,4),ri(4,9),magic[2] if k else p)
                else:
                    line(x,y,x-2,y-13,g[0],2);line(x,y,x-2,y-14,g[4]);oval(x-2,y-13,2,3,p[5]);pt(x-2,y-15,mint[4])
            if b==3:
                oval(x,y,6,3,g[3]);oval(x-1,y-1,6,3,g[6])
                if k%2:
                    line(x,y,x-2,y-10,wood[1]);line(x-1,y-5,x+4,y-9,wood[1]);oval(x-3,y-10,2,2,trees[1][4])
            if b==4:
                if k%2:
                    line(x,y,x-1,y-10,g[2],2);oval(x-2,y-11,4,3,p[3]);oval(x,y-12,4,3,p[6]);oval(x-1,y-14,2,2,p[8])
                else:
                    oval(x,y,3,1,p[4]);line(x-2,y,x+2,y-1,p[7])
        done(f'flora{b}_{k}')
    # Details on walls, above the walking plane.
    for k in range(3):
        begin(36,42)
        u=walls[b];m=magic[b]
        if b==0:
            for x in [5,27]:tile_block(x,12,5,28,u)
            tile_block(4,10,30,5,u)
            for x in [10,17,24]:
                y=ri(19,31);line(x,13,x,y,wood[4])
                oval(x,y,3,5,wood[2]);oval(x-1,y-1,2,4,sand)
        if b==1:
            for x in [11,24]:
                oval(x,24,6,8,u[1]);oval(x,25,5,7,u[0]);skull(x,28,4,u)
                box(x-6,32,12,1,u[4])
            for x in [4,28]:chain(x,8,u,30)
        if b==2:
            for x in range(6,30,6):vine(x,11,ri(8,24),g)
            for x in [7,17,28]:mushroom(x,17,ri(4,7),ri(6,10),m)
        if b==3:
            for x in range(2,34,6):rock(x,19,5,ri(8,16),u)
            for x in [6,22]:chain(x,14,u,37)
            box(15,18,3,21,m[2]);box(15,20,1,18,m[3]);pt(15,36,m[5])
        if b==4:
            for x in [6,17,28]:crystal(x,22,5,ri(9,20),ri(-4,3),m)
            for x in [11,22]:vine(x,16,ri(6,18),u)
        done(f'wall_detail{b}_{k}')
begin(37,33)
for i in range(8):
    a=pi*i/4
    line(18,16,18+cos(a)*17,16+sin(a)*15,rgba(steel,118))
for r in [6,9,13]:
    pts=[(18+round(cos(q*pi/4)*r),16+round(sin(q*pi/4)*r)) for q in range(9)]
    d.line(pts,fill=rgba(white,86))
done('web')
# Layered fog texture, precomputed to avoid noise sampling on the GPU.
begin(254,126)
for y in range(126):
    for x in range(254):
        v=1-hypot((x-127)/127,(y-63)/63)
        if v<=0:continue
        wisps=sin(x*.05+y*.11)+sin(y*.32+sin(x*.032)*2)+cos(x*.17-y*.05)
        a0=v**1.55*(159+28*wisps)
        pt(x,y,rgba(ink,min(255,round(a0/6)*6)))
done('gloom')
# Local stone and its inhabitants. A cluster uses one palette while the
# size, weathering and growth on its surface change from rock to rock.
for b in range(5):
    for underground in [False,True]:
        g=grass[b];m=magic[b]
        colors=[mix(c,walls[b][i],.7) for i,c in enumerate(stone)] if underground else [
            mix(c,grass[b][min(7,i+1)],.26) for i,c in enumerate(stone)]
        for z in range(3):
            begin(50,42)
            if z==0:
                rock(23,35,17,21,colors);rock(34,37,9,10,colors);rock(10,37,6,7,colors)
                crown_x,crown_y=22,18
            elif z==1:
                rock(31,34,12,18,colors);rock(16,36,12,14,colors)
                rock(25,38,7,8,colors);rock(40,36,6,7,colors)
                crown_x,crown_y=29,20
            else:
                rock(21,36,13,29,colors);rock(33,37,8,14,colors);rock(11,38,6,9,colors)
                crown_x,crown_y=19,12
            for j in range(13):
                x=crown_x+ri(-7,8);y=crown_y+ri(0,6)
                box(x,y,ri(1,3),1,pick(colors[2:6]))
            if underground:
                if b==0:
                    for j in range(3):
                        line(16+j*4,31,20+j*5,22,wood[3],2);pt(16+j*4,31,sand)
                elif b==1:skull(21,32,6,colors)
                elif b==2:
                    for j in range(3):
                        mushroom(crown_x+j*5-4,crown_y+6,ri(3,6),ri(5,9),m)
                    vine(crown_x+2,crown_y+4,11,grass[0])
                elif b==3:
                    for j in range(3):
                        x=crown_x+j*3-4;y=crown_y+3
                        d.line([(x,y),(x+3,y+3),(x+2,y+8),(x+3,y+11)],fill=m[2],width=2)
                        box(x+2,y+2,1,4,m[4])
                else:
                    for j in range(3):crystal(22+j*5,34,4,ri(13,21),j*6-4,m)
            else:
                if b==3:
                    for j in range(8):
                        x=crown_x+ri(-6,6);y=crown_y+ri(-1,4)
                        oval(x,y,5,3,g[5]);oval(x-1,y-1,4,2,g[7])
                else:
                    for j in range(12):
                        x=crown_x+ri(-8,8);y=crown_y+ri(0,5)
                        oval(x,y,ri(1,4),2,g[1]);box(x-1,y-2,3,2,pick(g[3:6]))
                    for j in [-5,2,5]:vine(crown_x+j,crown_y+4,ri(5,12),g)
                    if b==2 or (b==0 and z==1):mushroom(crown_x+1,crown_y+3,4,7,trees[b or 1])
                for j in range(4):
                    x=ri(9,38);line(x,38,x-2,32,g[1],2);line(x+1,38,x+2,32,g[6])
                    if b in [1,4] or z==2:box(x-2,31,3,2,pick(flowers[b]))
            outline();done(f'{"strata" if underground else "outcrop"}{b}_{z}')
# Fallen splinters or stones at the foot of heavily damaged scenery.
for kind,colors in [('timber',wood),('rubble',stone)]:
    for k in [1,2,3]:
        begin(88,22)
        for j in range(4*k):
            x=ri(4,81);y=ri(8,17)
            oval(x,y,4,2,rgba(ink,90))
            if kind=='rubble':
                rock(x,y,ri(2,4),ri(3,7),colors)
            else:
                pts=[(x-3,y-2),(x+5,y-4),(x+2,y),(x-4,y)]
                poly(pts,wood[1]);line(x-3,y-2,x+4,y-4,wood[4],2)
                pt(x+1,y-4,wood[6])
        done(f'chips_{kind}_hit{k}')
def clear_detached(image):
    # Erosion can isolate a leaf or brick from the rest of a sprite. Flood
    # filled connected ink prevents tiny disconnected fragments hovering.
    w,h=image.size
    data=image.load()
    marked=set()
    groups=[]
    for x in range(w):
        for y in range(h):
            if not data[x,y][3] or (x,y) in marked:continue
            group=[(x,y)]
            marked.add((x,y))
            for i,j in group:
                for dx,dy in [(1,0),(0,1),(-1,0),(0,-1)]:
                    a=i+dx;b=j+dy
                    if 0<=a<w and 0<=b<h and data[a,b][3] and (a,b) not in marked:
                        marked.add((a,b))
                        group.append((a,b))
            groups.append(group)
    groups.sort(key=len,reverse=True)
    for piece in groups[1:]:
        if len(piece)>12 and max(y for x,y in piece)>h*.85:continue
        for x,y in piece:data[x,y]=(0,0,0,0)
# Progressive destruction is baked into the same sheet as intact scenery.
# Remove contiguous pieces from exposed edges rather than painting a mark
# on top. Each subsequent frame carries the previous damage forward.
for key,original in list(sprites.items()):
    kind=key.rstrip('0123456789_')
    if kind not in ['crate','barrel','sign','post','outcrop','strata','pot','bush','relic','base',
                    'crown','ruin','upper','monument','lower','pillar','column']:continue
    w,h=original.size
    x1,y1,x2,y2=original.getbbox()
    is_wood=kind in ['base','crate','barrel','sign','post']
    is_leaf=kind in ['crown','bush']
    is_wall=kind=='ruin'
    palette=wood if is_wood or is_wall else stone
    mask=original.getchannel('A')
    begin(w,h)
    im.paste(original)
    clear=(0,0,0,0)
    for k in range(1,4):
        if kind=='base':
            # A wedge through the bark, light sapwood around the cut.
            x=w//2;y=h-14
            n=2+k*2
            poly([(x-10,y-3),(x-4,y-5),(x+n,y+1),(x-9,y+5)],wood[0])
            poly([(x-10,y-2),(x-5,y-3),(x+n,y+1),(x-6,y+3)],wood[5])
            line(x-9,y+3,x+n,y+1,wood[6])
            poly([(x-9,y),(x-4,y-1),(x+n-3,y+1),(x-9,y+2)],wood[1])
            if k>1:poly([(x-10,y-1),(x-6+k*2,y+1),(x-10,y+2)],clear)
            if k==3:
                poly([(x+9,y-6),(x+1,y+2),(x+9,y+3)],ink)
                line(x+1,y+2,x+9,y+3,wood[5])
        else:
            for j in range((5 if is_leaf else 3 if is_wall else 1)+k):
                x=ri(x1+1,x2-1)
                ys=[y for y in range(y1,y2) if im.getpixel((x,y))[3]]
                if not ys:continue
                y=(max(ys) if is_leaf and j%2 else min(ys))
                r=max(2,(x2-x1)*(k+2)//(46 if is_leaf else 62))
                if is_wall:r+=2
                poly([(x+round(cos(i*.628)*ri(r//2,r+3)),y+round(sin(i*.628)*ri(r//2,r+3))) for i in range(10)],clear)
            if not is_leaf:
                for j in range(2 if is_wall else 1):
                    x=ri(x1+(x2-x1)//5,x2-(x2-x1)//5)
                    y=ri(y1+(y2-y1)//2,y2-(y2-y1)//5)
                    r=max(1,(x2-x1)//19)
                    # Torn material with a dark inset and lit lower bevel.
                    poly([(x-r,y-2),(x-r//2,y-r),(x+r,y-r),(x+r//2,y+2),(x,y+r),(x-r,y+2)],ink)
                    line(x-r,y+2,x,y+r,palette[4]);line(x,y+r,x+r//2,y+2,palette[5])
                    if k>1:poly([(x-r+1,y-2),(x+r-1,y-r+1),(x,y+r-2)],clear)
        # Keep all chips inside the original silhouette, including holes.
        al=im.getchannel('A')
        al.paste(0,mask=mask.point(lambda v:255-v))
        im.putalpha(al)
        edge=al.filter(ImageFilter.MinFilter(3))
        rim=Image.new('RGBA',(w,h),ink);rim.putalpha(al)
        rim.paste(im,mask=edge)
        if k==3 and is_wall:
            # Use only the surviving low wall and its fallen stones.
            rim=im.copy()
            draw=ImageDraw.Draw(rim)
            for x in range(x1,x2):
                height=int(h*.48+sin(x*.12)*11+ri(-3,3))
                draw.line((x,0,x,height),fill=clear)
                if rim.getpixel((x,height+1))[3]:draw.line((x,height+1,x,height+2),fill=stone[5])
        if not kind=='base':clear_detached(rim)
        sprites[f'{key}_hit{k}']=rim
# Pack with a 1px gutter for nearest filtering.
width=2048
atlas=Image.new('RGBA',(width,4096))
x=1;y=1;h=0;index={}
for k,tile in sorted(sprites.items(),key=lambda item:-item[1].height):
    if x+tile.width+1>width:
        y+=h+2;x=1;h=0
    atlas.paste(tile,(x,y))
    index[k]=(x,y,tile.width,tile.height)
    x+=tile.width+2;h=max(h,tile.height)
assert y+h<4096
atlas=atlas.crop((0,0,width,y+h+1))
atlas.save(HERE/'land.png',optimize=True)
(HERE/'atlas.gd').write_text('# Generated by make_atlas.py.\nextends RefCounted\n\nconst SPRITES = {\n'+''.join(f'\t"{k}": Rect2{r},\n' for k,r in sorted(index.items()))+'}\n')
print(f'{len(index)} pieces on {width} x {y+h+1} sheet.')
