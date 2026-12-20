from math import *
from PIL import Image, ImageDraw, ImageFont
import subprocess,sys,pathlib
def emit(name,a):
 a=list(a)
 for i in range(0,len(a),32): print((name+':' if not i else ''),'.byte',','.join(str(int(x)&255) for x in a[i:i+32]),file=f)
from itertools import groupby
packed=bytearray()
for val,g in groupby(pathlib.Path('map.bin').read_bytes()):
 n=len(list(g))
 while n:
  length=min(n,255)
  packed.extend((length,val));n-=length
packed.append(0)
pathlib.Path('packed.bin').write_bytes(packed)
with open('tables.inc','w') as f:
 for name,fn in [('dx',cos),('dy',sin)]:
  emit(name,[round(2*fn(i*pi/64)) for i in range(128)])
  for part in range(2):emit(name+str(part),[round(440*fn(i*pi/128))>>(part*8) for i in range(256)])
  for part in range(2):emit(name+'edge'+str(part),[round(496*fn(i*pi/128))>>(part*8) for i in range(256)])
 emit('fan',[round(atan((i-21.5)/32)*128/pi) for i in range(44)])
 emit('phase',[round(atan2(i//4-1.5,i%4-1.5)*64/pi) if hypot(i//4-1.5,i%4-1.5)<1.9 else 255 for i in range(16)])
 heights=[2,3,4,5,6,7,8,9,10,12,14,16,18,21,26,34]
 for band in range(4):
  emit('scale'+str(band),[4*min(range(16),key=lambda k:abs(heights[k]-63*sqrt(1+((band*6+3)/32)**2)/max(1,i))) for i in range(64)])
 emit('band',[min(3,int(abs(i-21.5)/6))*64 for i in range(44)])
 emit('rowhi',[112+i//16 for i in range(192)])
 emit('rowlo',[(i//4%4)*64 for i in range(192)])
 emit('cell',[i//4 for i in range(224)])
 glyph=[]
 def tile(*rows):
  t=tuple(rows)
  if t not in glyph:glyph.append(t)
  return glyph.index(t)
 tile(*([0]*8))
 for c in '0123456789DOOM HP KILLSCLEARWNTFGVBC':
  im=Image.new('1',(8,8));ImageDraw.Draw(im).text((0,-2),c,font=ImageFont.truetype('consolab.ttf',10),fill=1)
  if c!=' ':print('g'+c+' = '+str(tile(*im.tobytes())),file=f) if c not in globals().setdefault('seen',set()) else None
  seen.add(c)
 base=len(glyph)
 print('mapbase =',base,file=f)
 parts=[[0]*8,[0,0,0,0,0,0,0,2],[15,0,10,5,10,5,10,5],[10,5,10,5,10,5,0,15],[8]*8,[15,9,9,9,9,9,9,15],[10,5]*4,[15,5]*4,[0,15,0,6,6,0,15,0],[0,1,2,4,8,1,2,4]]
 for l in parts:
  for r in parts:glyph.append(tuple(a*16+b for a,b in zip(l,r)))
 emit('left',[base+10*i for i in range(10)])
 emit('restore',sum(map(list,glyph[base:base+64]),[]))
 maps=[]
 for k in range(64):
  rows=[sum([0xe0,0x1c,3][i] for i in range(3) if k&(1<<(i+j*3))) for j in range(2)]
  maps+=([rows[0]]*4+[rows[1]]*4)
 emit('maps',maps)
 tex=[Image.open(n+'.png').convert('L').resize((4,16)) for n in ('panel','plates','circuit','gate')]
 for row in range(18):
  walls=[]
  for m,im in enumerate(tex):
   avg=sum(im.tobytes())/64
   for h in heights:
    y=row-(18-h)//2
    for u in range(4):
     if y<0:t=1 if row==4 else 0
     elif y>=h:t=1 if row%2 else 0
     elif y==0:t=2
     elif y==h-1:t=3
     elif m==3:t=9 if y%3 else 8
     elif m==2 and y in (h//3,h//3+1):t=8
     elif u==0:t=4 if m!=1 else 5
     else:
      v=im.getpixel((u,int((y+.5)*16/h)))/max(1,avg)
      t=4 if v<.65 else 6 if v<1.05 else 7 if v<1.38 else 5
     walls.append(t)
  emit('wall'+str(row),walls)
 for size in (4,6):
  a=Image.open('guard.png').resize((size*8,(size+1)*8))
  im=Image.new('L',a.size);im.paste(a.convert('L').point(lambda x:min(255,60+x*2)),(0,0),a.getchannel('A'))
  im=im.convert('1')
  for j in range(size+1):
   emit('actor%d%d'%(size,j),[tile(*im.crop((i*8,j*8,i*8+8,j*8+8)).tobytes()) for i in range(size)])
 a=Image.open('imp.png').resize((32,40))
 im=Image.new('L',a.size);im.paste(a.convert('L').point(lambda x:min(255,50+x*2)),(0,0),a.getchannel('A'))
 im=im.convert('1')
 for j in range(5):emit('imp'+str(j),[tile(*im.crop((i*8,j*8,i*8+8,j*8+8)).tobytes()) for i in range(4)])
 im=Image.open('title.png').convert('L').resize((96,32)).point(lambda x:min(255,x*1.65)).convert('1')
 emit('titlegfx',sum([list(im.crop((x,y,x+8,y+8)).tobytes()) for y in range(0,32,8) for x in range(0,96,8)],[])+[0]*128)
 for j in range(4):emit('logo'+str(j),range(base+12*j,base+12*j+12))
 assert len(glyph)<=193
 glyph.extend([(0,)*8]*(193-len(glyph)))
 for n in ('visor','supply','launcher'):
  im=Image.open(n+'.png').resize((16,24 if n=='visor' else 16))
  a=Image.new('L',im.size);a.paste(im.convert('L').point(lambda x:min(255,x*2)),(0,0),im.getchannel('A'))
  a=a.convert('1')
  emit(n,[tile(*a.crop((x,y,x+8,y+8)).tobytes()) for y in range(0,a.height,8) for x in (0,8)])
 grid=pathlib.Path('map.txt').read_text().splitlines()
 emit('chart',[sum((grid[y+j][x+i] in '#PC')<<(i+j*3) for j in range(2) for i in range(3)) for y in range(0,46,2) for x in range(0,54,3)])
 emit('chartcolor',[5 if '~' in ''.join(r[x:x+3] for r in grid[y:y+2]) else 7 if 'E' in ''.join(r[x:x+3] for r in grid[y:y+2]) else 6 for y in range(0,46,2) for x in range(0,54,3)])
 emit('mapx',[2+i//12 for i in range(256)])
 emit('maplo',[(i//8)*22 for i in range(184)])
 emit('maphi',[16+(i//8)*22//256 for i in range(184)])
 im=Image.open('pistol_art.png').resize((32,32))
 a=Image.new('L',im.size);a.paste(im.convert('L').point(lambda x:min(255,x*2)),(0,0),im.getchannel('A'))
 a=a.convert('1')
 for y in range(4):emit('pistol'+str(y),[tile(*a.crop((x,8*y,x+8,8*y+8)).tobytes()) for x in range(0,32,8)])
 for fire in range(2):
  im=Image.new('1',(48,32));d=ImageDraw.Draw(im)
  if fire:d.polygon([(24,0),(27,9),(40,3),(32,14),(46,18),(6,18),(16,12),(9,3),(21,9)],1)
  gun=Image.open('shotgun.png').resize((44,26))
  a=gun.getchannel('A').point(lambda x:255 if x>90 else 0)
  im.paste(gun.convert('L').point(lambda x:min(255,x*2)).convert('1'),(2,6),a)
  for j in range(4):emit('gun%d%d'%(fire,j),[tile(*im.crop((i,j*8,i+8,j*8+8)).tobytes()) for i in range(0,48,8)])
 def bitmap(n,w,h):
  im=Image.open(n+'.png').resize((w,h))
  a=Image.new('L',im.size);a.paste(im.convert('L').point(lambda x:min(255,x*2)),(0,0),im.getchannel('A'))
  a=a.convert('1')
  return sum([list(a.crop((x,y,x+8,y+8)).tobytes()) for y in range(0,h,8) for x in range(0,w,8)],[])
 emit('faces',sum([bitmap(n,16,24) for n in 'visor left_face right_face damage_face flash_face worn_face low_face blank_face'.split()],[]))
 emit('falls',sum([bitmap(n,16,16) for n in 'body fold fall rest body2 fold2 fall2 rest2'.split()],[]))
 body=bitmap('rest',16,8)
 glyph[24]=tuple(body[:8]);glyph[25]=tuple(body[8:])
 assert len(glyph)<=248, len(glyph)
 glyph.extend([(0,)*8]*(248-len(glyph)))
 glyph.extend([(0,0,0,0,0,0,0,0)]*4)
 glyph.extend([tuple(bitmap('orb',8,8)),(0,0,0,0,24,0,0,0),(0,0,0,128,0,0,0,238),(0,36,90,0,0,146,45,0)])
 print(len(glyph),'glyphs');assert len(glyph)<=256
 print('.segment "FONT"',file=f)
 emit('font',sum(map(list,glyph),[])+[0]*(2048-len(glyph)*8))
 print('.segment "GAME"',file=f)
b=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else '.')
def tool(n):return str(b/(n+'.exe')) if len(sys.argv)>1 else n
subprocess.run([tool('ca65'),'game.s','-o','game.o'],check=True)
subprocess.run([tool('ld65'),'-C','vic.cfg','game.o','-o','Hangar20.prg','-Ln','labels'],check=True)
