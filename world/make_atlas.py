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
# Entrance illustrations. Doors face south, dark opening aligned to the threshold.
begin(128,116)
for i in range(4):
    for j in range(4):
        tile_block(17+i*23,79+j*8,23,8,stone)
for i in range(12):
    x=20+i*7
    box(x,50,7,46,wood[1]);box(x,51,6,44,wood[pick([2,3,3,4])])
    box(x,54,1,36,wood[5])
    for k in range(3):box(x+ri(1,5),ri(56,90),1,ri(2,6),wood[2])
for x in [16,42,80,102]:
    box(x,49,8,55,wood[0]);box(x,50,6,52,wood[3]);box(x+1,52,1,47,wood[5])
    for y in [63,94]:box(x,y,7,3,stone[2]);pt(x+2,y,stone[6])
for x in [30,91]:
    box(x-6,67,13,17,ink);box(x-5,68,10,13,black)
    box(x-1,68,2,15,wood[3]);box(x-5,74,11,2,wood[3])
    line(x-8,81,x+8,73,wood[4],4);line(x-8,79,x+8,71,wood[6])
    box(x-8,84,17,3,wood[1]);box(x-8,83,17,1,wood[5])
for i in range(5):tile_block(84,12+i*7,15,7,stone)
tile_block(81,7,21,7,stone)
roof=pal('241c32 452239 723449 9d4351 c05650 e97e5c ffa769')
for row in range(10):
    w=ri(1,3)+row*6
    for x in range(64-w,64+w,12):
        y=5+row*5
        col=pick(roof[2:5])
        box(x,y,11,8,roof[0]);box(x,y,10,6,col)
        box(x+1,y+4,8,2,roof[1]);box(x,y+4,9,1,roof[5])
        if random()<.15:box(x+1,y+4,ri(2,5),ri(2,5),roof[0])
line(63,7,6,55,wood[1],6);line(64,7,121,55,wood[1],6)
line(63,6,6,54,wood[5],2);line(64,6,121,54,wood[4],2)
box(9,55,112,6,wood[0]);box(9,55,112,3,wood[3]);box(9,55,112,1,wood[5])
# Gabled porch
poly([(39,64),(64,34),(90,64),(81,65),(81,105),(47,105),(47,65)],wood[1])
poly([(47,62),(64,41),(81,62)],wood[3])
line(39,65,63,35,wood[0],8);line(63,35,89,65,wood[0],8)
line(39,63,63,33,roof[4],5);line(63,33,89,63,roof[4],5)
line(39,61,63,31,roof[6],2);line(63,31,89,61,roof[5],2)
for x in [45,77]:
    box(x,63,6,44,wood[3]);box(x,63,2,43,wood[5])
    for y in [63,95]:box(x-1,y,8,3,stone[1]);pt(x+1,y+1,white)
oval(64,76,13,14,wood[0]);box(51,75,27,33,black);oval(64,76,12,12,black)
for y in range(4):
    box(52,96+y*4,25,3,stone[1+y]);box(52,96+y*4,25,1,stone[2+y])
gem(64,53,magic[0]);lantern(44,76);lantern(84,76)
for x,y in [(16,52),(21,54),(24,55),(89,55),(95,51),(100,47),(107,55),(40,43),(37,49)]:
    vine(x,y,ri(10,32),grass[0])
for x in [21,30,98,105]:
    leaf_mass(x,101,ri(6,9),trees[0],3)
outline();done('house')
for b in range(1,5):
    begin(124,100)
    u=walls[b];m=magic[b]
    if b==1:
        for j in range(7):
            for i in range(4):
                tile_block(14+24*i,35+j*8,24,8,u)
        for x in [25,98]:
            for j in range(8):tile_block(x-8,20+j*9,16,9,u)
            tile_block(x-11,17,22,6,u)
            tile_block(x-12,85,24,8,u)
            box(x-2,28,4,46,u[0]);box(x-7,39,14,4,u[0])
            lantern(x,57)
        for j in range(6):tile_block(26+j*12,28,12,9,u)
        poly([(16,30),(62,7),(108,30)],u[0]);poly([(23,28),(62,10),(101,28)],u[3])
        line(15,28,62,5,u[4],5);line(62,5,109,28,u[4],5)
        line(15,26,62,3,u[6],2);line(62,3,109,26,u[6],2)
        # Skull relief
        oval(62,20,7,6,u[5]);box(58,21,9,6,u[5])
        for x in [59,65]:oval(x,20,2,2,u[0])
        for x in [60,63]:box(x,25,1,2,u[0])
        for x in [19,23,32,94,101,107]:vine(x,24,ri(19,47),grass[0])
    else:
        for j in range(5):
            half=24+j*6
            for x in range(62-half,63+half,15):
                rock(x,39+j*13,ri(12,18),ri(17,27),u)
        if b==2:
            for x in [30,40,74,89,97]:vine(x,22,ri(19,43),grass[0])
            mushroom(33,41,15,18,m)
            mushroom(87,46,21,23,trees[2])
            mushroom(65,28,11,10,m)
        elif b==3:
            for x in [21,39,88,97]:
                for y in range(30,90):
                    x+=ri(-1,1)
                    box(x,y,2,1,pick(m[1:4]))
            for x in [32,92]:
                rock(x,72,12,60,u)
                crystal(x,58,5,38,2,m)
        elif b==4:
            crystal(38,39,10,29,-9,m);crystal(72,32,8,29,10,m)
    oval(62,66,26,28,u[0]);box(36,64,53,25,u[0])
    oval(62,68,19,22,black);box(43,66,39,27,black)
    for i in range(9):
        a=i*pi/8;x=62+round(cos(a)*24);y=66-round(sin(a)*24)
        poly([(x-6,y-4),(x+5,y-5),(x+6,y+4),(x-4,y+6)],u[0])
        poly([(x-5,y-3),(x+4,y-4),(x+5,y+3),(x-3,y+4)],u[3])
        box(x-4,y-3,8,1,u[5]);pt(x-4,y-2,u[6])
    for x in [33,81]:
        for j in range(3):tile_block(x,70+j*8,11,8,u)
    gem(62,41,m)
    for j in range(4):
        box(44-j,81+j*4,37+2*j,4,u[0]);box(44-j,81+j*4,37+2*j,2,u[j+1])
        box(45-j,81+j*4,34+j,1,u[j+2])
    for x in [18,27,97,108]:
        if b==2:mushroom(x,89,ri(7,11),ri(10,23),m)
        elif b==4:crystal(x,90,ri(5,8),ri(16,36),ri(-7,7),m)
        else:rock(x,92,ri(7,13),ri(10,21),u)
    if b in [1,3]:
        for x in [29,94]:
            box(x-2,66,4,23,u[0]);box(x-1,66,2,22,u[4]);box(x-5,63,11,5,u[1])
            for i in range(5):
                y=ri(51,58)
                line(x+ri(-3,3),y,x,62,m[i],ri(2,5))
    outline();done(['','crypt','cave','vault','chasm'][b])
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
# Pack with a 1px gutter for nearest filtering.
width=1024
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
