"""Original vector assets. To regenerate, install resvg-py and run from root."""
from pathlib import Path
from resvg_py import svg_to_bytes
import json, random, struct, sys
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
    rng=random.Random(i)
    # Rim height, half-width, foot of bowl, bowl silhouette.
    y,r,base,d={
      'tall':(78,74,0,'M126 78H274L265 331Q200 355 135 331Z'),
      'low':(129,105,0,'M95 129H305L294 322Q200 355 106 322Z'),
      'mug':(111,95,0,'M105 111H295L287 325Q200 347 113 325Z'),
      'coupe':(107,141,206,'M59 107H341C321 209 233 193 200 213C167 193 79 209 59 107Z'),
      'v':(89,148,225,'M52 89H348L212 222Q200 234 188 222Z'),
      'bowl':(80,100,239,'M100 80H300C350 188 300 226 200 244C100 226 50 188 100 80Z'),
      'hurricane':(80,79,282,'M121 80H279C219 187 342 249 200 286C58 249 181 187 121 80Z'),
      'flute':(57,52,239,'M148 57H252C271 258 206 220 200 252C194 220 129 258 148 57Z')
    }[kind]
    x=200-r
    end=base or 316
    fill=y+21
    a=f'''<defs>
    <clipPath id="b"><path d="{d}"/></clipPath>
    <linearGradient id="wine" x1=".45" x2=".58" y2="1">
    <stop stop-color="#{top}"/><stop offset="{.32 if i in [64,82] else .96}" stop-color="#{btm}"/></linearGradient>
    <linearGradient id="edge"><stop stop-color="#87a0a7" stop-opacity=".6"/><stop offset=".1" stop-color="#fff" stop-opacity=".88"/><stop offset=".27" stop-color="#c4d9e3" stop-opacity=".25"/><stop offset=".6" stop-color="#e3f0f3" stop-opacity=".12"/><stop offset=".88" stop-color="#fff" stop-opacity=".85"/><stop offset="1" stop-color="#87969a" stop-opacity=".6"/></linearGradient>
    <linearGradient id="shine"><stop stop-color="#421104" stop-opacity=".25"/><stop offset=".12" stop-color="white" stop-opacity=".32"/><stop offset=".29" stop-color="white" stop-opacity="0"/><stop offset=".65" stop-color="#fff9b5" stop-opacity=".18"/><stop offset=".92" stop-color="#583025" stop-opacity=".17"/><stop offset="1" stop-color="white" stop-opacity=".62"/></linearGradient>
    <radialGradient id="shadow"><stop stop-color="#1c1311" stop-opacity=".33"/><stop offset="1" stop-color="#443529" stop-opacity="0"/></radialGradient>
    </defs><ellipse cx="205" cy="346" rx="129" ry="19" fill="url(#shadow)"/>'''
    if base:
        a+=f'''<ellipse cx="200" cy="344" rx="74" ry="12" fill="url(#edge)" stroke="#b6c2ca" stroke-width="1.8"/>
        <ellipse cx="200" cy="342" rx="68" ry="10" stroke="white" stroke-opacity=".7" stroke-width="3" fill="none"/>
        <path d="M174 {base-4}Q195 {base+8} 195 {base+31}V319Q195 339 148 342Q199 352 252 342Q205 339 205 319V{base+31}Q205 {base+8} 226 {base-4}Z" stroke="#bac7d3" stroke-width="1.3" fill="url(#edge)"/>'''
    if kind=='mug':
        a+='<path d="M294 146C389 105 367 286 287 277" fill="none" stroke="#ccd5d9" stroke-width="19"/><path d="M294 142C389 101 367 282 287 273" fill="none" stroke="white" stroke-width="5"/>'
    if garnish in ('mint','pine'):
        a+=mint(218,max(82,y+11))
        if garnish=='pine':
            a+=f'<path d="M{x-15} {y+9}l12 -54 74 46Z" fill="#ffcc50" stroke="#cd8b24" stroke-width="4"/>'
    a+=f'''<path d="{d}" fill="url(#edge)" fill-opacity=".57" stroke="#abc0c9" stroke-opacity=".7" stroke-width="2.5"/>
    <g clip-path="url(#b)">
    <path d="M30 {fill}H370V{end}Q200 {end+24} 30 {end}Z" fill="url(#wine)"/>
    <ellipse cx="200" cy="{fill}" rx="{r+8}" ry="{r*.13}" fill="#{top}" stroke="#fff8ec" stroke-width="2" stroke-opacity=".5"/>'''
    if i==13:
        a+='<path d="M89 141H310V235Q298 214 272 258T207 222T151 246T89 222Z" fill="#fff7db" opacity=".88"/>'
    if (not base or kind in ('bowl','hurricane')) and kind!='mug' and i not in (47,81):
        for j in range(5):
            xx=200+(-1 if j%2==0 else 1)*rng.uniform(.23,.53)*r
            yy=fill+9+j*(end-fill-37)/5
            a+=f'''<g transform="translate({xx},{yy}) rotate({rng.randrange(-38,38)}) scale({min(.012*r,1.19)})">
            <path d="M-35 -19L-19 -34L26 -31Q34 -31 34 -20L29 21L14 35H-26Q-35 33 -35 23Z" fill="#fff" fill-opacity=".22" stroke="white" stroke-width="2" stroke-opacity=".62"/>
            <path d="M-32 -15L22 -13L31 -27L-15 -32Z M20 -10L30 -19L28 18L14 32Z" fill="white" opacity=".32"/>
            <path d="M-29 12L-28 -12L2 -11M-22 -26L8 -25" stroke="white" stroke-width="3.6" stroke-linecap="round" fill="none" opacity=".66"/></g>'''
    if garnish in ['foam','cream','coffee']:
        a+=f'<path d="M40 {y}H360V{fill+11}Q200 {fill+33} 40 {fill+11}Z" fill="#f8e5c2"/><ellipse cx="200" cy="{fill}" rx="{r}" ry="16" fill="#fff4dd"/>'
        if i==3:
            for px,angle in [(180,30),(201,-20),(222,60)]:
                a+=f'<g transform="translate({px},{fill}) rotate({angle})"><ellipse rx="8" ry="13" fill="#492219"/><path d="M-1 -10Q4 -1 -1 10" stroke="#a25e2b" stroke-width="2"/></g>'
        if i==100:
            for px in (175,200,225):a+=f'<ellipse cx="{px}" cy="{fill}" rx="6" ry="4" fill="#a95024"/>'
    if i in (1,2,4,5,11,14,19,22,43,48,61,62,94):
        a+=f'<g transform="translate(216 {fill+76}) rotate(29) scale(.95 .85)">'+fruit(0,0,57,*({'pink':('ff8166','f58038'),'lime':('c1d956','5c8834'),'mint':('c1d956','5c8834')}.get(garnish,('ffb538','ed8c1a'))))+'</g>'
    for j in range(92 if profiles[i-1]['fizz'] else 27):
        a+=f'<circle cx="{rng.uniform(x,400-x)}" cy="{rng.uniform(fill,end)}" r="{rng.uniform(.5,3.3)}" fill="white" opacity="{rng.uniform(.16,.64)}"/>'
    if garnish=='mint':a+=mint(193,296)
    a+=f'''<rect x="{x}" y="{y}" width="{2*r}" height="{end-y+10}" fill="url(#shine)"/>
    <path d="{d}" fill="none" stroke="#ffffff" stroke-opacity=".39" stroke-width="14"/>
    <path d="M{x+15} {y+17}q-2 24 {37 if kind in ('coupe','v') else 2} {38 if base else 97}" stroke="#fff" stroke-linecap="round" opacity=".72" stroke-width="6" fill="none"/></g>
    <ellipse cx="200" cy="{y}" rx="{r}" ry="{r*.13}" fill="none" stroke="#92a6a8" stroke-opacity=".8" stroke-width="3"/>
    <ellipse cx="200" cy="{y-1}" rx="{r-1}" ry="{r*.13}" fill="none" stroke="#fff" stroke-width="2.4"/>'''
    if not base:
        a+=f'<ellipse cx="200" cy="329" rx="{r-12}" ry="11" fill="url(#edge)" opacity=".65"/><path d="M{x+17} 328Q196 348 {383-x} 328" stroke="white" stroke-width="4" fill="none" opacity=".7"/>'
    if garnish in ('lime','lemon','pink','orange'):
        colors={'lime':('b3d854','599531'),'pink':('fa7a6c','ffad42'),'lemon':('ffdc43','e9ad1c'),'orange':('ffa333','eb7012')}
        a+=f'<g transform="translate({x+14},{y+2}) rotate(-24) scale(.67 .92)">'+fruit(0,0,55,*colors[garnish])+'</g>'
    if garnish in ('olive','cherry','berry'):
        if garnish=='olive':
            a+=f'<path d="M165 {y+72}l118 -110" stroke="#a57c42" stroke-width="4"/>'
        if garnish=='cherry':
            a+=f'<path d="M161 {y+24}q-13 -48 39 -68" stroke="#613523" stroke-width="4" fill="none"/>'
        for n in range(2 if i==27 or garnish=='berry' else 1):
            a+=f'<g transform="translate({189+32*n if garnish=="olive" else 161+n*34},{y+(50-30*n if garnish=="olive" else 19)}) rotate(-40)"><ellipse rx="23" ry="19" fill="#{dict(olive="85902f",berry="562140",cherry="b81838")[garnish]}"/><ellipse cx="-3" cy="-11" rx="8" ry="3" fill="white" opacity=".56"/>'
            if garnish=='olive':a+='<circle cx="-13" cy="1" r="6" fill="#bf4025"/>'
            a+='</g>'
    if garnish=='twist':
        a+=f'<path d="M220 {y+24}c61 -39 97 -6 48 10s-2 -55 44 -49" stroke="#eba831" stroke-width="11" fill="none"/>'
    return a

spec=['tall ffb383 f14c4c pink','tall e9f6a4 aac64d mint','coupe 885337 351c18 coffee','bowl ffb026 f14518 orange','tall f6ffd3 93cebe lime','low f4752c 9e1522 orange','coupe f6f6ad b8d86b lime','low f8ce60 d8791a cherry','tall fbf4bf ebbb56 pine','v fc879b c7194c lime','tall fdeba5 e58922 lemon','coupe f5fbd6 d2df8b lime','low d59d68 4e2b1f foam','tall fff5a0 d0d53f lemon','flute ffea71 fb8621 orange','low da7431 7d2913 cherry']
spec += ['tall fce2a6 b17124 lime','v c43b20 6e1720 cherry','tall a05023 482416 lime','coupe dbefbe 9ecf63 lime','flute f8f5b6 c8ad42 lemon','tall f8b738 df2537 orange','low d3e768 61ad54 lime','coupe fbb353 af470b lemon','flute ffda9c e48552 orange']
spec += '''v f5f6d8 b8c8a7 olive
v e2dfab a3ad78 olive
tall fffce2 eace60 lemon
tall f4ffec b8d66d lime
hurricane ffbc7d d62c4b cherry
coupe e3d9ff 8177bc cherry
coupe f596ab ce3a6b foam
low ffeaab 872957 berry
coupe fffff1 dcd68b twist
low fffdd6 e6ae41 cherry
v fff7c7 cbb467 cherry
coupe ffd777 ec842c orange
coupe ffe778 c59826 twist
coupe d89f44 814324 plain
coupe d9ee9d 85ad58 lime
v ffffea c4c7be twist
v ffb19c d65e6d cherry
low fdf4b8 9db54e mint
coupe ffda88 d8874d lime
v fff4db c7b485 cherry
low 995333 291418 plain
tall f47640 b42516 lemon
tall ffda6d f88a11 orange
tall ff9b7e c93952 pink
hurricane ffbb59 e52e4f orange
hurricane 90f2ff 1473d5 lemon
v f8ffc8 bcd286 lime
v fff6a6 e1c032 lemon
v f9fdff bbd3d9 olive
tall f7fff7 b5d7d5 twist
low ffd8b4 ee7d76 pink
tall ffcd5e ef7918 orange
low f9bd63 94391f plain
v fcae83 cf5069 foam
tall edaf4e 602511 lemon
tall e8ffc7 8acf57 lime
hurricane ffa84b e94832 pine
low ffd481 bb5423 mint
tall 803b25 f9d57b lime
hurricane f7bb68 b83724 pink
coupe fff2b1 edb954 lime
coupe ff94a0 cb1637 berry
coupe ffe5bf f2a48a pink
coupe fcb19d f05b60 cherry
v ffa5ac ec4767 lime
low ffe689 ed962b cherry
low c27936 391816 lime
v ffea6e e2ab19 lime
flute fff4aa e2b438 pine
v fff3be c68736 twist
low f4cb76 92521e mint
mug 9b5831 2c120c cream
low e69e40 782e16 plain
low e8ad42 953219 twist
v f5c260 9c451a twist
low ee692e 821926 orange
low 82153d f1ad3e plain
tall fff5bc da9538 cherry
low f2d371 c5752d lemon
low e18330 79231a twist
coupe ffe394 ba7125 plain
coupe e2883f 772a17 cherry
mug f9cb5f a65311 lemon
coupe ffe4c5 bc8662 cream
coupe f3d087 b2692b plain
low efb357 89271c plain
flute fff6bd d39243 twist
flute ef7291 861336 plain
tall ff8e40 a82715 orange
low fce283 c78a27 cherry
v 65ecf5 0871be lime
low fff6c0 c8bf62 lime
coupe ceffcf 56b890 cream
low ffd895 cf7628 cherry
coupe fffac4 dcc477 foam'''.splitlines()
profiles=json.loads(Path('server/db.seed.json').read_text())['flavorProfiles']
assert len(spec)==len(profiles)
for i,item in enumerate(spec,1):
    glass=drink(i,*item.split())
    art=glass
    Path(f'assets/art/{i}.png').write_bytes(paint(art))
    if i==4:
        hero=star(45,131,.95,'fff2b4')+star(337,47,.55,'fff2b4')+star(342,208,.82,'fff2b4')+glass+fruit(278,320,50,'ffa52f','ff672a')+mint(321,345)+star(77,276,.45,'fff2b4')
        Path('assets/art/hero.png').write_bytes(paint(hero,840))
if '--icons' not in sys.argv: sys.exit(0)
logo='<rect width="400" height="400" fill="#103f35"/><path d="M78 128H322L200 251Z" fill="#ff9063"/><path d="M78 120H322L200 248Z M200 249V318M140 318H260" stroke="#fffae8" stroke-width="14" stroke-linejoin="round" stroke-linecap="round" fill="none"/><circle cx="259" cy="103" r="42" fill="#ffa744"/>'+star(102,65,.9,'fff7db')
for p in [Path('web/favicon.png'),*Path('web/icons').glob('*.png'),*Path('android/app/src/main/res').glob('mipmap*/ic_launcher.png'),*Path('ios/Runner/Assets.xcassets/AppIcon.appiconset').glob('*.png')]:
    width=struct.unpack('>I',p.read_bytes()[16:20])[0]
    p.write_bytes(paint(logo,width))
