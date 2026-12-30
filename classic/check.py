from py65.devices.mpu6502 import MPU
from pathlib import Path
from collections import deque
class Bus(list):
 keys={}
 def __getitem__(self,i):
  if i==0x9121 and self[0x9120]==239 and self.keys.get(239)==16:
   self.keys[239]=0
   return 239
  if i==0x9121:return 255^self.keys.get(self[0x9120],0)
  return super().__getitem__(i)
ram=Bus([0]*65536)
ram[4609:4609+len(Path('Hangar20.prg').read_bytes())-2]=Path('Hangar20.prg').read_bytes()[2:]
m=MPU(memory=ram,pc=8192)
labels={l.split()[2]:int(l.split()[1],16) for l in Path('labels').read_text().splitlines()}
# Model the KERNAL IRQ prologue and VIA timer in the CPU test.
def irq():
 m.stPushWord(m.pc)
 m.stPush(m.p)
 m.p |= m.INTERRUPT
 for r in (m.a,m.x,m.y):m.stPush(r)
 m.pc=ram[0x314]+256*ram[0x315]
 m.processorCycles+=30
cycles=[]
deadline=0
shots=0
def step(key=''):
 global deadline,shots
 ram.keys={239:16 if key=='m' else int(key in ('fire','')),191:{'q':1,'e':2}.get(key,0),254:int(key=='1'),127:int(key=='2'),253:2 if key=='w' else 0,251:{'a':2,'d':4}.get(key,0)}
 if not {'--features','--combat','--motion'}.intersection(__import__('sys').argv):ram.keys[239]=1
 t=m.processorCycles
 start_tick=ram[8]
 while True:
  if ram[0x912e]==0xc0 and not m.p&m.INTERRUPT and m.processorCycles>=deadline:
   deadline=m.processorCycles+15834
   irq()
  m.step()
  if m.pc==labels['.done']:
   print('result',m.x,'hp',ram[5],'kills',ram[6],len(cycles),min(cycles),sum(cycles)//len(cycles),max(cycles))
   assert m.x==5 and shots>0
   print('music and noise simultaneous frames',shots)
   raise SystemExit()
  if m.pc==labels['.frame'] and (not cycles or ram[8]!=start_tick):
   if ram[0x900d] and any(ram[0x900a:0x900d]):shots+=1
   cycles.append(m.processorCycles-t)
   return
  assert m.processorCycles-t<1200000
step()
if '--motion' in __import__('sys').argv:
 world=0x7000 if len(Path('Hangar20.prg').read_bytes())>16000 else 0x5400
 def frame_at(t):
  ram[8]=t-1
  step('idle')
  return bytes(ram[4096:4096+396])
 def visible(center):
  return bytes(ram[4096+22*r+center+c] for r in (8,) for c in range(-2,2))
 def actors():
  return [(ram[0x320+i]+ram[0x340+i])//2 for i in (25,26)]
 # A guard is close enough to attack but shouldn't deal damage until tick 16.
 first=frame_at(2)
 second=frame_at(6)
 assert first!=second
 attack=frame_at(13)
 assert attack!=first and attack!=second and ram[5]==99
 frame_at(16)
 assert ram[5]==89
 # One imp can wind up while another has a projectile in flight.
 ram[2:5]=[162,142,32]
 ram[world+38*64+40]=0
 ram[world+38*64+39]=25
 ram[world+38*64+41]=26
 ram[0x2c]=0
 frame_at(13)
 centers=actors()
 assert centers[0]!=centers[1]
 assert all(252 in visible(c) for c in centers)
 frame_at(16)
 assert ram[0x2b8]==60 and ram[0x2c8]==60
 ram[0x2c8]=0
 frame_at(13)
 centers=actors()
 assert 252 not in visible(centers[0]) and 252 in visible(centers[1])
 # Interrupting the view with the map must restore the movement glyphs.
 ram[0x2b8]=0
 ram[0x2c8]=0
 before=bytes(ram[0x1800:0x1800+193*8])
 step('m')
 assert before==bytes(ram[0x1800:0x1800+193*8])
 print('Independent poses, attack timing, live-projectile suppression and map restoration OK')
 raise SystemExit()
if '--combat' in __import__('sys').argv:
 world=0x7000 if len(Path('Hangar20.prg').read_bytes())>16000 else 0x5400
 if world==0x7000:
  import math
  for band,speed in enumerate((440,496)):
   for axis,fn in enumerate((math.cos,math.sin)):
    for row,z in enumerate((21,13,9,7,6,5,4,3)):
     addr=0xa000+band*4096+axis*2048+row*256
     assert ram[addr:addr+256]==[((128+round(speed*fn(i*math.pi/128))*z)//256)&255 for i in range(256)]
  print('All 8192 bytes of BLK5 projection verified')
 start=ram[:],m.pc,m.sp,m.p,m.a,m.x,m.y
 def reset():
  global deadline
  ram[:],m.pc,m.sp,m.p,m.a,m.x,m.y=start
  deadline=m.processorCycles+15834
 def faceart():return bytes(ram[0x1e08:0x1e38])
 initial=faceart()
 step('fire')
 assert ram[6]==1
 frames=set();looks=set()
 for _ in range(18):
  step('idle')
  frames.add(bytes(ram[0x1fc0:0x1fe0]))
  looks.add(faceart())
 assert len(frames)>=4 and len(looks)>=3
 assert 24 in ram[4096+242:4096+264]
 print('Death poses, resting body and face changes',len(frames),len(looks))
 for action in ['hit','dodge','block']:
  reset()
  ram[2:5]=[162,142,32]
  ram[8]=15
  step('idle')
  assert ram[0x2b8]==60,ram[0x2ab:0x2bb]
  if action=='block':ram[world+37*64+40]=1
  seen=0
  for i in range(15):
   step('e' if action=='dodge' and i<3 else 'idle')
   seen+=int(252 in ram[4096+198:4096+220])
  print(action,ram[5],ram[0x2b8],seen)
  if action=='hit':assert ram[5]==83 and seen>0 and not ram[0x2b8] and faceart()!=initial
  if action=='dodge':assert ram[5]==99 and seen>0
  if action=='block':assert ram[5]==99 and not ram[0x2b8]
 reset()
 ram[2:5]=[162,142,32]
 ram[8]=15
 # Spawn two visible enemies in the same room, one on either side.
 ram[world+38*64+40]=0
 ram[world+38*64+39]=25
 ram[world+38*64+41]=26
 step('idle')
 assert ram[0x2b8] and ram[0x2c8]
 peak=0
 for _ in range(8):
  step('idle')
  peak=max(peak,ram[4096+198:4096+220].count(252))
 assert peak==2,peak
 reset()
 ram[2:5]=[162,142,32]
 ram[8]=15
 ram[world+38*64+39:world+38*64+42]=[25,21,26]
 step('idle')
 assert all(ram[a] for a in (0x2a8,0x2b8,0x2c8))
 for _ in range(8):
  step('idle')
  if ram[4096+198:4096+220].count(252)==3:
   break
 else:
  raise AssertionError('three fireballs never shared a frame')
 print('Two and three independent fireballs rendered in the same frame')
 print('Projectile checks passed')
 raise SystemExit()
if '--features' in __import__('sys').argv:
 world=0x7000 if len(Path('Hangar20.prg').read_bytes())>16000 else 0x5400
 assert bytes(ram[world:world+3072])==Path('map.bin').read_bytes()
 font=ram[0x1800:0x2000]
 step('q');assert ram[2]==36
 step('e');assert ram[2]==38
 step('m');assert font[:193*8]==ram[0x1800:0x1800+193*8]
 for _ in range(5):step('idle')
 assert ram[world+17*64+9]!=19
 ram[2:5]=[22,66,96]
 step('w');step('w')
 assert ram[33]==1 and ram[43]==12
 step('1');assert not ram[33]
 step('2');assert ram[33]
 step('fire');assert ram[43]==11
 ram[2:6]=[22,62,64,47]
 step('w');step('w')
 assert ram[5]==99
 print('Map, font restoration, strafe, pursuit, shotgun pickup, weapon switching, shell use and medkit OK')
 raise SystemExit()
if '--loop'  in __import__('sys').argv:
 notes=[]
 for i in range(13440):
  irq()
  while m.pc!=labels['.frame']:m.step()
  notes.append(tuple(ram[0x900a:0x900d]))
 assert notes[:6720]==notes[6720:] and all(len(set(v))>3 for v in zip(*notes))
 print('Two identical 96-second loops verified')
 raise SystemExit()
step()
print('opening',cycles[-1],ram[6],flush=True)
assert ram[6]==1
grid=Path('map.txt').read_text().splitlines()
q=deque([(9,25,[])])
seen=set()
while q:
 x,y,path=q.popleft()
 if (x,y) in seen:continue
 seen.add((x,y))
 if grid[y][x]=='E':break
 for i,(dx,dy) in enumerate([(1,0),(0,1),(-1,0),(0,-1)]):
  if grid[y+dy][x+dx] not in '#CP~':q.append((x+dx,y+dy,path+[32*i]))
assert grid[y][x]=='E'
for a in path:
 while ram[4]!=a:step('d' if (a-ram[4])%128<=64 else 'a')
 step('w')
 step('w')
raise AssertionError(ram[2:9])
