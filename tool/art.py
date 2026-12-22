"""Original vector assets. To regenerate, install resvg-py and run from root."""
from pathlib import Path
from resvg_py import svg_to_bytes
import math, random,struct
def paint(body,size=600,box='0 0 400 400'):
    return svg_to_bytes(svg_string=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}" width="{size}" height="{size}">{body}</svg>')
def fruit(x,y,r,c,outline):
    parts=f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fffae0" stroke="#{outline}" stroke-width="7"/>'
    for deg in range(0,360,45):
        parts+=f'<path transform="translate({x},{y}) rotate({deg}) scale({(r-7)/40})" d="M5 2L40 2 Q40 16 30 26 Z" fill="#{c}"/>'
    return parts
def mint(x,y):
    s=''
    for a in [-65,-22,28,75]:
        s+=f'<g transform="translate({x},{y}) rotate({a})"><path d="M0 0 Q-39 -22 2 -69 Q34 -19 0 0" fill="#{("146749" if a<0 else "3f9255")}"/><path d="M0 0L2 -53 M1 -20L-12 -37 M1 -30L12 -46" fill="none" stroke="#b6d666" stroke-width="2"/></g>'
    return s
def star(x,y,scale,c):
    return f'<path transform="translate({x},{y}) scale({scale})" d="M0 -28Q2 0 22 0 Q2 2 0 28 Q-2 2 -22 0 Q-2 0 0 -28" fill="#{c}"/>'
def drink(i,kind,top,btm,garnish):
    random.seed(i)
    d,y,x,w,stem={
    'tall':('M129 102H271L257 337Q200 352 143 337Z',102,129,142,0),
    'low':('M97 149H303L285 332Q200 351 115 332Z',149,97,206,0),
    'bowl':('M100 85H300C343 225 264 242 200 242C136 242 57 225 100 85Z',85,100,200,242),
    'coupe':('M62 102H338Q321 214 200 214Q79 214 62 102Z',102,62,276,214),
    'v':('M56 91H344L200 232Z',91,56,288,232),
    'flute':('M147 61H253L242 201Q239 248 200 248Q161 248 158 201Z',61,147,106,248)
    }[kind]
    s=f'''<defs><clipPath id="cup"><path d="{d}"/></clipPath>
    <linearGradient id="drink" x2="0.23" y2="1"><stop stop-color="#{top}"/><stop offset="0.95" stop-color="#{btm}"/></linearGradient>
    <linearGradient id="glass"><stop stop-color="#c9e2df"/><stop offset=".24" stop-color="#ffffff"/><stop offset=".9" stop-color="#b7d2ca"/><stop offset="1" stop-color="#ffffff"/></linearGradient></defs>
    <ellipse cx="217" cy="349" rx="129" ry="15" fill="#253518" opacity=".12"/>'''
    if stem:s+=f'<ellipse cx="200" cy="344" rx="85" ry="12" fill="url(#glass)" stroke="#fffdf2" stroke-width="4"/><path d="M186 {stem-9}Q200 {stem+7} 191 326Q189 339 153 343H247Q211 339 209 326Q200 {stem+7} 214 {stem-9}" fill="url(#glass)" stroke="#fffdf2" stroke-width="3"/>'
    if i in [1,2,4,9,11,14]:
        s+=f'<path d="M210 220L258 41L314 28" stroke="#194638" stroke-width="9" fill="none"/>'
    if garnish=='mint':s+=mint(211,y+4)
    elif garnish=='cherry':s+=f'<path d="M111 {y+13} Q116 {y-61} 175 {y-79}" stroke="#294d3b" stroke-width="5" fill="none"/><circle cx="111" cy="{y+6}" r="29" fill="#b41634"/><circle cx="101" cy="{y-4}" r="6" fill="#ff9694"/>'
    elif garnish=='pine':s+=mint(160,y+6)+f'<path d="M105 {y+9}L106 {y-76} L196 {y-14}Z" fill="#f9af32"/>'
    elif garnish=='pink':s+=fruit(x+20,y-2,56,'ff7258','ff9a43')
    elif garnish=='orange':s+=fruit(x+21,y,55,'ff9928','ef5d22')
    elif garnish=='lemon':s+=fruit(x+20,y,51,'ffdd57','ecb424')
    elif garnish=='lime':s+=fruit(x+24,y+1,49,'c5e45d','56913c')
    s+=f'''<path d="{d}" fill="url(#glass)" fill-opacity=".46" stroke="#fffff5" stroke-width="6" stroke-linejoin="round"/>
    <g clip-path="url(#cup)"><rect x="0" y="{y+20}" width="400" height="{(stem or 328)-y-20}" fill="url(#drink)"/>
    <ellipse cx="200" cy="{y+21}" rx="{w/2}" ry="12" fill="#{top}"/>'''
    if not stem or kind=='bowl':
        for j in range(5):
            xx=x+w*.31+(j%2)*w*.39
            yy=y+41+j*32
            s+=f'<g transform="translate({xx},{yy}) rotate({random.randint(-58,60)})"><rect x="-30" y="-30" width="60" height="60" rx="10" fill="white" fill-opacity=".25" stroke="#fffae0" stroke-opacity=".6" stroke-width="3"/><path d="M-23 0V-20H6" stroke="white" stroke-opacity=".75" stroke-width="4" fill="none"/></g>'
    if garnish=='mint':
        s+=fruit(208,213,48,'c1d956','5c8834')+mint(183,299)
    if i in [1,4,11]:s+=fruit(228,y+105,54,'ff8353' if i==1 else 'ffb331','f47634')
    if i==13:s+=f'<path d="M70 140H310V276Q290 214 251 265T159 230T70 276Z" fill="#fff1cf"/>'
    if i in [1,2,4,5,11,14,15]:
        for _ in range(45):
            s+=f'<circle cx="{random.randrange(x,400-x)}" cy="{random.randrange(y+22,stem or 325)}" r="{random.randint(1,4)}" fill="#fffce4" opacity=".7"/>'
    if i==3:
        s+='<ellipse cx="200" cy="121" rx="139" ry="24" fill="#f3cb94"/>'
        for x1,a in [(188,40),(212,0),(227,68)]:s+=f'<ellipse cx="{x1}" cy="119" rx="7" ry="12" transform="rotate({a} {x1} 119)" fill="#593225"/>'
    s+=f'''<path d="{d}" fill="none" stroke="#ffffff" stroke-opacity=".44" stroke-width="22"/>
    <path d="M{x+22} {y+28}l{10 if not stem else 4} {100 if not stem else 43}" stroke="white" stroke-opacity=".8" stroke-linecap="round" stroke-width="9"/>
    </g><ellipse cx="200" cy="{y}" rx="{w/2}" ry="11" fill="none" stroke="#ffffee" stroke-width="5"/>'''
    return s
spec=['tall ffb383 f14c4c pink','tall e9f6a4 aac64d mint','coupe 885337 351c18 coffee','bowl ffb026 f14518 orange','tall f6ffd3 93cebe lime','low f4752c 9e1522 orange','coupe f6f6ad b8d86b lime','low f8ce60 d8791a cherry','tall fbf4bf ebbb56 pine','v fc879b c7194c lime','tall fdeba5 e58922 lemon','coupe f5fbd6 d2df8b lime','low d59d68 4e2b1f foam','tall fff5a0 d0d53f lemon','flute ffea71 fb8621 orange','low da7431 7d2913 cherry']
spec += ['tall fce2a6 b17124 lime','v c43b20 6e1720 cherry','tall a05023 482416 lime','coupe dbefbe 9ecf63 lime','flute f8f5b6 c8ad42 lemon','tall f8b738 df2537 orange','low d3e768 61ad54 lime','coupe fbb353 af470b lemon','flute ffda9c e48552 orange']
for i,item in enumerate(spec,1):
    glass=drink(i,*item.split())
    art=glass+star(67,209,.8,'fffefa')+star(320,256,.55,'fffefa')
    Path(f'assets/art/{i}.png').write_bytes(paint(art))
    if i==4:
        hero=star(45,131,.95,'fff2b4')+star(337,47,.55,'fff2b4')+star(342,208,.82,'fff2b4')+glass+fruit(278,320,50,'ffa52f','ff672a')+mint(321,345)+star(77,276,.45,'fff2b4')
        Path('assets/art/hero.png').write_bytes(paint(hero,840))
logo='<rect width="400" height="400" fill="#103f35"/><path d="M78 128H322L200 251Z" fill="#ff9063"/><path d="M78 120H322L200 248Z M200 249V318M140 318H260" stroke="#fffae8" stroke-width="14" stroke-linejoin="round" stroke-linecap="round" fill="none"/><circle cx="259" cy="103" r="42" fill="#ffa744"/>'+star(102,65,.9,'fff7db')
for p in [Path('web/favicon.png'),*Path('web/icons').glob('*.png'),*Path('android/app/src/main/res').glob('mipmap*/ic_launcher.png'),*Path('ios/Runner/Assets.xcassets/AppIcon.appiconset').glob('*.png')]:
    width=struct.unpack('>I',p.read_bytes()[16:20])[0]
    p.write_bytes(paint(logo,width))
