import os
from pathlib import Path
import struct as s,sys
from PIL import Image,ImageDraw,ImageOps
import numpy as np
b=Path('input.wad').read_bytes()
n,o=s.unpack_from('<ii',b,4)
w=[(k.rstrip(b'\0').decode('latin1'),b[i:i+l]) for i,l,k in s.iter_unpack('<ii8s',b[o:o+n*16])]
d=dict(w)
m=dict(w[[k for k,v in w].index('E1M1'):][:11])
def rec(f,k):return list(s.iter_unpack('<'+f,m[k]))
v=rec('hh','VERTEXES')
l=rec('7H','LINEDEFS')
sec=rec('hh8s8shhh','SECTORS')
sd=rec('hh8s8s8sH','SIDEDEFS')
things=rec('hhhhh','THINGS')
def sector(i):return sec[sd[i][-1]]
def pos(x,y):return (x-448)//64,(-y-1984)//64
def cell(x,y):
 p=complex(480+64*x,-2016-64*y)
 best=1e10
 for a,c,f,t,tag,r,h in l:
  u=complex(*v[a]); z=complex(*v[c])-u
  if not z:continue
  q=(p-u)/z
  dist=abs(q-min(1,max(0,q.real)))*abs(z)
  if dist<best:
   best=dist;i=r if q.imag<0 else h
 if i==65535:return '#'
 fl,ce,tex,*_=sector(i)
 if ce-fl<48:return '#'
 return '~' if tex.startswith(b'NUK') else '.'
grid=[[cell(x,y) for x in range(54)] for y in range(46)]
for x,y,a,t,f in things:
 i,j=pos(x,y)
 if t in (1,3004,3001,2001) and f&4 and i>=0:grid[j][i]={1:'@',3004:'Z',3001:'I',2001:'S'}[t]
# Restore blocking windows, shallow pillars and doorways lost at 64 unit sampling.
for y,row in enumerate(grid):
 for x in range(54):
  if x<3 or x==53 or (14<=x<36 and y>=14) or (x>=46 and y>=25) or (x>=48 and y>=14) or (x in (37,38) and 26<=y<=32): row[x]='#'
for x,y in [(7,17),(11,17),(7,21),(11,21)]:grid[y][x]='P'
for y in range(41,45):
 for x in (39,40):grid[y][x]='.'
for y in (7,8):grid[y][17]='D'
for x in (39,40):grid[32][x]=grid[41][x]='D'
grid[43][38]='E'
grid[44][40]='I'
# Resolve an equidistant sector boundary consistently with the desktop build.
grid[26][36]='.'
grid[23][45]='.'
grid[36][35]=grid[36][44]='.'
grid[25][40]='.'
grid[35][36]='Z'
grid[17][9]='Z'
grid[15][5]='S'
grid[18][11]='.'
grid[24][39]='Z'
grid[15][4]='M'
grid[11][21]='M'
grid[31][39]='M'
grid[35][40]='S'
grid[19][4]='P'
for y in range(14,24):grid[y][14]='#'
for y in range(17,22):
 for x in range(8,11):grid[y][x]='B' if grid[y][x]=='.' else grid[y][x]
for y,row in enumerate(grid):
 for x,ch in enumerate(row):
  if ch=='#':
   if 17<=x<=33 and y<=13:row[x]='C'
   elif 35<=x<=47 and y<32:row[x]='P'
Path('map.txt').write_text('\n'.join(''.join(r) for r in grid))
world=bytearray([1]*3072)
foes=[]
for y,row in enumerate(grid):
 for x,ch in enumerate(row):
  if ch in 'ZI':
   world[y*64+x]=16+len(foes);foes.append((x,y,int(ch=='I')))
  else:world[y*64+x]={'#':1,'P':2,'C':3,'D':7,'E':8,'~':9,'M':10,'S':11,'B':12}.get(ch,0)
print(foes)
Path('map.bin').write_bytes(world)
pal=np.frombuffer(d['PLAYPAL'][:768],np.uint8).reshape(-1,3)
def patch(k):
 a=d[k];w,h=s.unpack_from('<HH',a)
 rgb=np.zeros((h,w,4),np.uint8)
 for x in range(w):
  i=s.unpack_from('<I',a,8+4*x)[0]
  while a[i]!=255:
   y,n=a[i:i+2];rgb[y:y+n,x,:3]=pal[list(a[i+3:i+3+n])];rgb[y:y+n,x,3]=255;i+=n+4
 return Image.fromarray(rgb)
patch('SHTGA0').save('shotgun.png')
patch('POSSA1').save('guard.png')
patch('TROOA1').save('imp.png')
patch('TITLEPIC').crop((40,0,280,85)).save('title.png')
# Convert MUS note events to two monophonic PAL SID lines
mus=d['D_E1M1'];i=s.unpack_from('<H',mus,6)[0];events=[];t=0
while i<len(mus):
 v=mus[i];i+=1;ch=v&15;typ=(v>>4)&7
 if typ==6:break
 q=mus[i];i+=1
 if typ==4 or (typ==1 and q&128):i+=1
 if typ in (0,1) and ch!=15:events.append((t,ch,typ,q&127))
 if v&128:
  dt=0
  while True:
   n=mus[i];i+=1;dt=dt*128+(n&127)
   if n<128:break
  t+=dt
from collections import Counter
print(Counter(c for t,c,k,q in events if k),events[:12])
# Compact the three pitched MUS lines at 70 Hz. Each token gives a
# VIC pitch, a time to the following event and a gate duration.
assert mus[:4]==b'MUS\x1a' and t==13440
with open('music.inc','w') as out:
 def table(name,a):
  print(name+':',file=out)
  for i in range(0,len(a),32):print('.byte '+','.join(map(str,a[i:i+32])),file=out)
 for voice,ch in enumerate((2,1,0)):
  on=[((x+1)//2,n) for x,c,k,n in events if k and c==ch]
  off=[((x+1)//2,n) for x,c,k,n in events if not k and c==ch]
  seq=[];book=[(0,0,0)]
  def add(note):
   if note not in book:book.append(note)
   seq.append(book.index(note))
  rest=on[0][0]
  while rest:
   span=min(255,rest);add((0,span,0));rest-=span
  for (x,n),(y,_) in zip(on,on[1:]+[(t//2,0)]):
   gate=min(y-x-1,max(1,next(z for z,h in off if h==n and z>x)-x))
   freq=440*2**((n-69)/12)
   if voice==2 and freq<137:freq*=2
   pitch=255-max(1,min(127,round(4329.5*2**voice/freq)))
   assert 0<gate<y-x<=255
   add((pitch,y-x,gate))
  assert sum(book[j][1] for j in seq)==6720 and len(book)<256
  print(voice,len(seq),len(book))
  print('.segment "'+('BOOT' if voice!=1 else 'GAME')+'"',file=out)
  table('song%d'%voice,seq+[0])
  print('.segment "GAME"',file=out)
  for i,k in enumerate(('pitch','span','gate')):table(k+str(voice),[a[i] for a in book])
for name in ['WALL01_1','COMP01_1','WALL57_1','SW11_1','STFST00','MEDIA0','PISGA0','SHOTA0']:
 patch(name).save(name+'.png')


for name in 'STFST01 STFST02 STFOUCH0 STFKILL0 STFST20 STFST40 STFDEAD0 POSSH0 POSSI0 POSSJ0 POSSL0 TROOI0 TROOJ0 TROOK0 TROOL0 BAL1A0'.split():
 patch(name).save(name+'.png')
