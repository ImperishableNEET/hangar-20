from pathlib import Path
import re
def build(ed, source="tables.inc"):
 folder=Path.cwd()
 text=Path(source).read_text()
 maxed=ed=='Max'
 def get(name):
  first=text.index(name+':')
  return bytearray(int(v) for row in re.findall(r'\.byte (.*)',text[first:text.find('\n',first)] if name not in ('font','restore') else text[first:].split('\n\n')[0],re.M) for v in row.split(','))
 font=bytearray(int(v) for row in re.findall(r'\.byte (.*)',text[text.index('font:'):],re.M) for v in row.split(','))[:2048]
 def glyph(n):return font[n*8:n*8+8]
 def put(n,rows):
  assert len(rows)==8
  font[n*8:n*8+8]=bytes(rows)
 # These codes are never addressed by the wall lookups. The Max restore
 # table must also carry the replacements after the logo and automap.
 spares=[26,28,30,32,41,54,63] if maxed else [26,28,30,100,110,120,121,122,123,124,125,126,127,128,129,130]
 # Move and stagger the two feet, keeping the original silhouette above the knees.
 def shift(a,b,offset):
  return [(x<<8|y)<<offset & 65535 for x,y in zip(glyph(a),glyph(b))]
 def stride(a,b,slots):
  r=shift(a,b,3)
  put(slots[0],[x>>8 if i<5 else 0 for i,x in enumerate(r)])
  put(slots[1],[x&255 for x in r])
 stride(145,146,spares[:2])
 stride(191,192,spares[2:4])
 put(spares[4],[0,0,16,40,84,254,56,16])
 # Raise the imp's claw beside the head and draw the charge in its palm.
 put(spares[5],[0,0,30,38,66,78,230,124])
 put(spares[6],[0,0,48,24,12,54,106,222])
 if not maxed:
  stride(172,173,spares[7:9])

 def bytes_section(name,data):
  return '\n'.join((name+':' if i==0 else '')+' .byte '+','.join(map(str,data[i:i+32])) for i in range(0,len(data),32))
 def update(name,data):
  nonlocal text
  a=text.index(name+':')
  b=text.index('\n',a)
  while text[b+1:b+2] in (' ','\t') and text[b+1:].lstrip().startswith('.byte'):
   b=text.index('\n',b+1)
  text=text[:a]+bytes_section(name,data)+text[b:]
 update('font',font)
 if maxed:update('restore',font[31*8:95*8])
 def rows(prefix,size):
  return [list(get(prefix+str(i))) for i in range(size+1)]
 guard=rows('actor4',4)
 imp=rows('imp',4)
 big=rows('actor6',6)
 def variants(body,kind):
  walk=[a[:] for a in body]
  attack=[a[:] for a in body]
  if kind=='imp':
   walk[-1][1:3]=spares[2:4]
   walk[-2][0],walk[-2][3]=body[-2][0],body[-1][3]
   attack[0][0],attack[0][3]=spares[5:7]
   attack[1][0],attack[1][3]=body[2][0],252
   attack[2][3]=body[1][3]
   attack[3][3]=0
  elif kind=='guard':
   walk[-1][1:3]=spares[:2]
   walk[-2][0],walk[-2][3]=body[-2][0],0
   attack[0][3]=spares[4]
   attack[0][2]=body[1][2]
   attack[1][3]=body[0][3]
   attack[2][0]=body[1][0]
   attack[2][3]=body[1][3]
  else:
   walk[-1][1:4]=[body[-1][1],body[-1][2],0] if maxed else [spares[7],spares[8],body[-1][3]]
   walk[-2][1:4]=[body[-2][1],body[-2][2],body[-2][3]]
   attack[0][5]=spares[4]
   attack[0][4]=body[1][4]
   attack[1][5]=body[1][5]
   attack[2][4]=body[1][4]
   attack[2][5]=body[1][5]
  return [body,walk,attack]
 small=variants(guard,'guard')+variants(imp,'imp')
 large=variants(big,'large')
 atlas=''
 for size,poses in [(4,small),(6,large)]:
  for row in range(size+1):
   atlas+=bytes_section('pose'+str(size)+str(row),sum([pose[row] for pose in poses],[]))+'\n'
 a=text.index('actor40:')
 b=text.index('logo0:',a)
 # Keep the original title bitmap and logo table independent of the pose atlas.
 title=text[text.index('titlegfx:',a):b]
 text=text[:a]+atlas+title+text[b:]
 if maxed:
  text=text.replace('pose40:', '.segment "BOOT"\npose40:').replace('titlegfx:', '.segment "GAME"\ntitlegfx:')
 else:
  a=text.index('rowhi:')
  b=text.index('rowlo:',a)
  text=text[:a]+'rowhi = $0100\n'+text[b:]
 (folder/'tables.inc').write_text(text)
