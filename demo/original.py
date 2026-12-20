from PIL import Image,ImageDraw
from pathlib import Path
from random import Random
rng=Random(20)
def art(name,size,draw):
 im=Image.new('RGBA',size)
 draw(ImageDraw.Draw(im),*size)
 im.save(name+'.png')
def wall(d,w,h):
 d.rectangle((0,0,w,h),fill='#343434')
 for y in range(0,h,8):
  for x in range(0,w,8):
   n=rng.randrange(40,230)
   d.rectangle((x,y,x+6,y+6),fill=(n,n,n))
def drone(d,w,h):
 d.polygon([(1,h//2),(w//4,h//4),(3*w//4,h//4),(w-2,h//2),(3*w//4,3*h//4),(w//4,3*h//4)],fill='#eeeeee')
 d.rectangle((w//5,2*h//5,4*w//5,3*h//5),fill='#222222')
 d.ellipse((w//2-4,h//2-4,w//2+4,h//2+4),fill='#eeeeee')
 for x in (3,w-8):
  d.rectangle((x,h//2,x+4,h-5),fill='#dddddd')
def tool(d,w,h):
 d.polygon([(3,h-1),(w-4,h-1),(w-8,h//3),(w//2+4,h//4),(w//2-3,h//3)],fill='#bbbbbb')
 d.rectangle((w//2-3,3,w//2+3,h-8),fill='#eeeeee')
 d.rectangle((w//2-2,5,w//2+2,8),fill='#000000')
def helmet(d,w,h):
 d.rounded_rectangle((1,1,w-2,h-2),radius=5,fill='#cccccc')
 d.rectangle((2,h//3,w-3,h//2),fill='#000000')
 d.line((5,h//3+1,w-5,h//3+1),fill='#eeeeee',width=2)
def title(d,w,h):
 from PIL import ImageFont
 d.rectangle((1,1,w-2,h-2),outline='#ffffff',width=2)
 d.text((w//2,h//2),'HANGAR 20',anchor='mm',font=ImageFont.truetype('consolab.ttf',36),fill='#ffffff')
for name in ('panel','plates','circuit','gate'):art(name,(48,48),wall)
for name in ('guard','imp','orb','body','fold','fall','rest','body2','fold2','fall2','rest2'):art(name,(40,28),drone)
for name in ('shotgun','pistol_art','supply','launcher'):art(name,(36,32),tool)
for name in ('visor','left_face','right_face','damage_face','flash_face','worn_face','low_face','blank_face'):art(name,(18,24),helmet)
art('title',(240,85),title)
grid=[['#']*54 for _ in range(46)]
def fill(x0,y0,x1,y1,ch):
 for y in range(y0,y1+1):
  for x in range(x0,x1+1):grid[y][x]=ch
fill(4,15,14,26,'.')
fill(6,9,18,14,'.')
fill(15,16,27,24,'~')
fill(13,19,28,21,'.')
fill(28,17,37,24,'.')
fill(8,17,11,18,'B')
for x,y,ch in [(5,20,'P'),(13,23,'P'),(7,15,'C'),(12,13,'C'),(14,20,'D'),(17,13,'E'),(7,22,'M'),(16,20,'S'),(9,18,'I'),(11,19,'I'),(29,20,'I')]:
 grid[y][x]=ch
Path('map.txt').write_text('\n'.join(map(''.join,grid)))
values={'#':1,'P':2,'C':3,'D':7,'E':8,'~':9,'M':10,'S':11,'B':12}
world=bytearray([1]*3072)
enemies=iter([21,25,26])
for y,row in enumerate(grid):
 for x,ch in enumerate(row):world[y*64+x]=next(enemies) if ch=='I' else values.get(ch,0)
Path('map.bin').write_bytes(world)
with open('music.inc','w') as f:
 for i in range(3):
  print(f'song{i}: .byte 1,2,3,4,0\npitch{i}: .byte 0,{180+i*12},{187+i*12},{193+i*12},{176+i*12}\nspan{i}: .byte 0,17,17,17,35\ngate{i}: .byte 0,12,12,12,20',file=f)
