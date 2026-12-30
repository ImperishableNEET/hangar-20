MAX=1
.segment "BOOT"
.word $1201,$120b,10
.byte $9e,"8192",0,0,0
.segment "GAME"
jmp start
.include "music.inc"
.segment "GAME"
.include "player.s"
.export start,frame,done
px=$02
py=$03
ang=$04
hp=$05
kills=$06
cool=$07
tick=$08
target=$09
danger=$0a
keys=$0b
walk=$0c
rx=$10
ry=$11
fx=$12
fy=$13
vx=$14
vy=$16
ptr=$18
dist=$1a
col=$1b
bearing=$1c
sprite=$1d
shade=$1e
prev=$1f
tmp=$20
weapon=$21
world=$7000
screen=$6c00
color=$6e00
ray=$22
material=$23
half=$24
ground=$25
strafe=$26
turning=$27
itemcol=$28
itemtype=$29
owned=$2a
shells=$2b
cachedX=$2c
cachedY=$2d
cachedAngle=$2e
cachedTurn=$2f
cachedTarget=$4e
cachedDanger=$4f
leftStrip=$02d1
rightStrip=$02e7
floorData=$80
floorPage=$7c00
rowhi=$7f00
rowlo=$7d00
cell=$7e00

.macro swap source
 ldx #0
:
 lda source,x
 sta $1800+mapbase*8,x
 lda source+256,x
 sta $1900+mapbase*8,x
 inx
 bne :-
.endmacro
start:
 sei
 cld
 lda #$ff
 sta $9122
 lda #0
 sta $9123
 lda #$ce
 sta $9005
 lda #8
 sta $900f
 lda #14
 sta $900e
 lda #<level
 sta ptr
 lda #>level
 sta ptr+1
 lda #0
 sta $30
 lda #>world
 sta $31
 ldy #0
unpack:
 lda (ptr),y
 beq unpacked
 tax
 iny
 lda (ptr),y
 dey
writecell:
 sta ($30),y
 inc $30
 bne :+
 inc $31
:
 dex
 bne writecell
 clc
 lda ptr
 adc #2
 sta ptr
 bcc unpack
 inc ptr+1
 jmp unpack
unpacked:
 ldx #0
copy:
 lda #0
 sta screen,x
 sta screen+256,x
 sta $0200,x
 lda #1
 sta color,x
 sta color+256,x
 inx
 beq :+
 jmp copy
:
 stx kills
 stx cool
 stx tick
 stx owned
 stx shells
 stx weapon
 stx strafe
 stx turning
 stx cachedX
 stx pain
 stx latest
 ldx #223
initTables:
 lda mapColumn,x
 sta cell,x
 cpx #192
 bcs :+
 lda mapPage,x
 sta rowhi,x
 sta floorPage,x
 lda mapOffset,x
 sta rowlo,x
:
 dex
 cpx #255
 bne initTables
 jsr resetballs
 jsr makefloor
 lda #38
 sta px
 lda #102
 sta py
 lda #96
 sta ang
 lda #99
 sta hp
 ldx #0
:
 lda titlegfx,x
 sta $1800+mapbase*8,x
 inx
 bne :-
 ldx #127
:
 lda titlegfx+256,x
 sta $1900+mapbase*8,x
 dex
 bpl :-
 ldx #11
:
 .repeat 4,I
 lda .ident(.sprintf("logo%d",I)),x
 sta screen+22*(5+I)+5,x
 lda #7
 sta color+22*(5+I)+5,x
 .endrepeat
 lda titleline,x
 sta screen+22*12+5,x
 lda fireline,x
 sta screen+22*16+5,x
 dex
 bpl :-
 jsr present
 jsr music_start
 lda #$ef
 sta $9120
:
 lda $9121
 and #1
 bne :-
 swap restore
frame:
 inc tick
 lda #8
 sta $900f
 lda #0
 sta $900d
 sta danger
 sta target
 sta col
 sta ray
 jsr clearballview
 ldx #26
ageBodies:
 lda $0200,x
 cmp #2
 bcc :+
 dec $0200,x
:
 dex
 cpx #15
 bne ageBodies
 lda px
 cmp cachedX
 bne fresh
 lda py
 cmp cachedY
 bne fresh
 lda ang
 cmp cachedAngle
 bne fresh
 lda turning
 cmp cachedTurn
 bne fresh
 lda ballprobe
 cmp #$b9
 bne fresh
 inc ray
 lda cachedTarget
 sta target
 lda cachedDanger
 sta danger
 jmp updateCooldown
fresh:
 lda px
 sta cachedX
 lda py
 sta cachedY
 lda ang
 sta cachedAngle
 lda turning
 sta cachedTurn
 lda #0
 sta itemtype
 ldx #26
:
 sta $280,x
 dex
 cpx #15
 bne :-
updateCooldown:
 lda cool
 beq ready
 dec cool
 lda cool
 cmp #4
 bcc ready
 ora #$d0
 sta $900d
ready:
 lda ray
 beq :+
 jmp replay
:
cast:
 ldx ray
 txa
 lsr
 sta col
 lda ang
 asl
 clc
 adc fan,x
 sta bearing
 tax
 lda dx0,x
 sta stepXlo+1
 lda dx1,x
 sta stepXhi+1
 lda dy0,x
 sta stepYlo+1
 lda dy1,x
 sta stepYhi+1
 ldx px
 lda py
 sta ry
 lda #128
 sta fx
 sta fy
 lda #0
 sta sprite
 sta ground
 sta dist
step:
 clc
 lda fx
stepXlo:
 adc #0
 sta fx
 txa
stepXhi:
 adc #0
 tax
 clc
 lda fy
stepYlo:
 adc #0
 sta fy
 lda ry
stepYhi:
 adc #0
 sta ry
 tay
 inc dist
ballprobe:
 lda rowhi,y
raylookup:
 sta ptr+1
 lda rowlo,y
 sta ptr
 ldy cell,x
 lda (ptr),y
 beq step
 stx rx
 cmp #9
 bcc hit
 cmp #16
 bcs enemy
 ldy dist
 cpy #9
 bcs step
 sta ground
 jmp step
enemy:
 ldx sprite
 beq :+
 ldx rx
 jmp step
:
 tax
 lda rx
 and #3
 sta tmp
 lda ry
 and #3
 asl
 asl
 ora tmp
 tay
 lda phase,y
 bpl :+
 ldx rx
 jmp step
:
 lda $0200,x
 bne :+
 stx sprite
:
 lda $280,x
 bne :+
 lda col
 sta $320,x
 lda rx
 sta $380,x
 lda ry
 sta $3a0,x
 lda dist
 sta $280,x
:
 lda col
 sta $340,x
 lda $0200,x
 bne onward
 ldy dist
 cpy #21
 bcs far
 stx danger
far:
 lda col
 cmp #9
 bcc onward
 cmp #13
 bcs onward
 stx target
onward:
 ldx rx
 jmp step
hit:
 tax
 lda palette,x
 sta shade
 lda materials,x
 sta material
 lda fy
 cmp stepYlo+1
 lda ry
 sbc stepYhi+1
 eor ry
 and #$fc
 beq side
 lda rx
 jmp stripe
side:
 lda ry
stripe:
 and #3
 ora material
 sta material
 ldx ray
 lda dist
 cmp #64
 bcc :+
 lda #63
:
 ora band,x
 tay
 lda scale0,y
 ora material
 tay
 txa
 and #1
 bne right
 sty half
 lda turning
 beq advanceLeft
 lda col
 cmp #6
 bcc double
 cmp #16
 bcc advanceLeft
double:
 inc ray
 jmp right
advanceLeft:
 jmp advanceRay
right:
 ldx col
 lda shade
 sta color,x
 tya
 sta rightStrip,x
 lda half
 sta leftStrip,x
 lda dist
 sta $360,x
 lda bearing
 sta floorData,x
 lda ground
 cmp #10
 beq :+
 cmp #11
 bne advanceRay
:
 sta itemtype
 stx itemcol
advanceRay:
 inc ray
 lda ray
 cmp #44
 beq :+
 jmp cast
:
 lda target
 sta cachedTarget
 lda danger
 sta cachedDanger
replay:
 ldx #0
drawWalls:
 lda color,x
 cmp color+22,x
 beq sameShade
 sta $9400,x
 .repeat 5,I
 sta color+22*(I+1),x
 sta $9400+22*(I+1),x
 .endrepeat
sameShade:
 .repeat 12,I
 sta color+22*(I+6),x
 .endrepeat
 lda leftStrip,x
 sta half
 lda rightStrip,x
 sta material
 cpx #0
 bne :+
 jmp render
:
 cmp rightStrip-1,x
 beq :+
 jmp render
:
 lda half
 cmp leftStrip-1,x
 bne render
 lda $360,x
 cmp $35f,x
 bcc render
 .repeat 18,I
 lda screen+22*I-1,x
 sta screen+22*I,x
 .endrepeat
 jmp nextWall
render:
 lda half
 ora material
 and #$3f
 cmp #20
 bcs fullCeiling
 lda #31
 .repeat 4,I
 sta screen+22*I,x
 .endrepeat
 sta screen+22*5,x
 lda #42
 sta screen+22*4,x
 jmp lowerWall
fullCeiling:
 clc
 .repeat 6,I
 ldy half
 lda .ident(.sprintf("wall%d",I)),y
 tay
 lda left,y
 ldy material
 adc .ident(.sprintf("wall%d",I)),y
 sta screen+22*I,x
 .endrepeat
lowerWall:
 clc
 .repeat 4,I
 ldy half
 lda .ident(.sprintf("wall%d",I+6)),y
 tay
 lda left,y
 ldy material
 adc .ident(.sprintf("wall%d",I+6)),y
 sta screen+22*(I+6),x
 .endrepeat
 ; The floor pass replaces all eight rows at depth 22 and beyond.
 ; Keep the last four rows if the wall is close enough to expose them.
 lda $360,x
 cmp #22
 bcc :+
 jmp nextWall
:
 .repeat 4,I
 ldy half
 lda .ident(.sprintf("wall%d",I+10)),y
 tay
 lda left,y
 ldy material
 adc .ident(.sprintf("wall%d",I+10)),y
 sta screen+22*(I+10),x
 .endrepeat
 lda $360,x
 cmp #7
 bcs nextWall
 .repeat 4,I
 ldy half
 lda .ident(.sprintf("wall%d",I+14)),y
 tay
 lda left,y
 ldy material
 adc .ident(.sprintf("wall%d",I+14)),y
 sta screen+22*(I+14),x
 .endrepeat
nextWall:
 inx
 cpx #22
 beq :+
 jmp drawWalls
:
 ldx #0
overlays:
 jsr floor
 inx
 cpx #22
 bne overlays
 ldx #5
gun:
 jsr drawgun
 dex
 bpl gun
 lda itemtype
 beq :+
 ldx itemcol
 jsr item
:
 jsr actors
 jsr showball
 jsr face
 jsr pursue
 jsr hud
 jsr presentView
 jsr input
 lda keys
 and #16
 beq hurt
 lda cool
 bne hurt
 lda weapon
 beq pistolshot
 lda shells
 beq empty
 dec shells
 lda #5
 bne fired
empty:
 lda #0
 sta weapon
pistolshot:
 lda #7
fired:
 sta cool
 lda #$ff
 sta $900d
 ldx target
 beq hurt
 lda weapon
 bne lethal
 cpx #21
 beq tough
 cpx #25
 bcc lethal
tough:
 lda $240,x
 bne lethal
 inc $240,x
 jmp hurt
lethal:
 lda #0
 sta cachedX
 stx latest
 lda #17
 sta $0200,x
 lda #0
 sta $280,x
 inc kills
 cpx danger
 bne hurt
 lda #0
 sta danger
hurt:
 jsr missile
 lda tick
 and #15
 bne move
 lda danger
 beq move
 cmp #21
 beq move
 cmp #25
 bcs move
 lda #10
 jsr damage
move:
 lda strafe
 beq :+
 clc
 adc ang
 and #127
 tax
 jmp forward
:
 lda walk
 bne :+
 jmp next
:
 ldx ang
 cmp #1
 beq forward
 txa
 eor #64
 tax
forward:
 clc
 lda px
 adc dx,x
 sta rx
 lda py
 sta ry
 jsr pass
 bcs :+
 lda rx
 sta px
:
 lda px
 sta rx
 clc
 lda py
 adc dy,x
 sta ry
 jsr pass
 bcs next
 lda ry
 sta py
next:
 jmp frame
lookup:
 ldy ry
 lda floorPage,y
 sta ptr+1
 lda rowlo,y
 sta ptr
 ldy rx
 lda cell,y
 tay
 lda (ptr),y
 rts
item:
 cpx #21
 bcs :++
 cmp #10
 bne :+
 .repeat 4,I
 lda MEDIA0+I
 sta screen+22*(12+I/2)+I .mod 2,x
 lda #1
 sta color+22*(12+I/2)+I .mod 2,x
 .endrepeat
 rts
:
 .repeat 4,I
 lda SHOTA0+I
 sta screen+22*(12+I/2)+I .mod 2,x
 lda #7
 sta color+22*(12+I/2)+I .mod 2,x
 .endrepeat
:
 rts
pass:
 jsr lookup
 beq ok
 cmp #7
 bcc block
 beq pickup
 cmp #8
 beq won
 cmp #9
 bne :+
 lda tick
 and #3
 bne ok
 lda #2
 jsr damage
 jmp ok
:
 cmp #10
 bne :+
 lda #99
 sta hp
 bne pickup
:
 cmp #11
 bne ok
 lda #1
 sta owned
 sta weapon
 lda shells
 clc
 adc #12
 sta shells
pickup:
 lda #0
 sta cachedX
 lda #0
 sta (ptr),y
ok:
 clc
 rts
block:
 sec
 rts
damage:
 sta tmp
 lda #6
 sta pain
 lda #10
 sta $900f
 lda hp
 sec
 sbc tmp
 bcc dead
 beq dead
 sta hp
 rts
dead:
 lda #0
 sta hp
 jsr face
 jsr hud
 ldx #0
 beq done
won:
 ldx #5
done:
 ldy #0
 sty $900d
:
 lda result,x
 sta screen+22*8+9,y
 lda #7
 sta color+22*8+9,y
 inx
 iny
 cpy #5
 bne :-
wait:
 jsr present
 jsr input
 jmp wait
input:
 lda #$ef
 sta $9120
 nop
 lda $9121
 and #16
 bne :+
 jsr automap
:
 lda #0
 sta walk
 sta turning
 sta strafe
 lda #$fe
 sta $9120
 nop
 lda $9121
 and #1
 bne :+
 lda #0
 sta weapon
:
 lda #$7f
 sta $9120
 nop
 lda $9121
 and #1
 bne :+
 lda shells
 beq :+
 lda owned
 sta weapon
:
 lda #$bf
 sta $9120
 nop
 lda $9121
 and #1
 bne :+
 lda #96
 sta strafe
:
 lda $9121
 and #2
 bne :+
 lda #32
 sta strafe
:
 lda #$fd
 sta $9120
 nop
 lda $9121
 and #4
 bne :+
 jmp restart
:
 lda $9121
 and #2
 bne :+
 inc walk
:
 lda #$df
 sta $9120
 nop
 lda $9121
 and #2
 bne :+
 dec walk
:
 lda #$fb
 sta $9120
 nop
 lda $9121
 and #2
 bne :+
 dec ang
 dec ang
 dec ang
 dec ang
 inc turning
:
 lda $9121
 and #4
 bne :+
 inc ang
 inc ang
 inc ang
 inc ang
 inc turning
:
 lda ang
 and #127
 sta ang
 lda #$ef
 sta $9120
 nop
 lda $9121
 eor #255
 and #1
 asl
 asl
 asl
 asl
 sta keys
 rts
restart:
 sei
 ldx #$ff
 txs
 jmp start
drawgun:
 stx tmp
 lda weapon
 bne shotgun
 dex
 cpx #4
 bcs endpistol
 .repeat 4,I
 lda .ident(.sprintf("pistol%d",I)),x
 beq :+
 sta screen+22*(14+I)+9,x
 lda #1
 sta color+22*(14+I)+9,x
 :
 .endrepeat
 lda cool
 cmp #6
 bcc endpistol
 lda gun10+1,x
 sta screen+22*13+9,x
 lda #7
 sta color+22*13+9,x
endpistol:
 ldx tmp
 rts
shotgun:
 .repeat 4,I
 lda cool
 cmp #5
 bcc :+
 lda .ident(.sprintf("gun1%d",I)),x
 jmp :++
 :
 lda .ident(.sprintf("gun0%d",I)),x
 :
 beq :+
 sta screen+22*(14+I)+8,x
 lda #1
 sta color+22*(14+I)+8,x
 :
 .endrepeat
 rts
hud:
 lda #0
 sta $0d
 lda screen+440
 cmp #gD
 beq keepBanner
 inc $0d
 ldx #21
:
 lda banner,x
 sta screen+440,x
 lda #3
 sta color+440,x
 dex
 bpl :-
keepBanner:
 .repeat 6,I
 lda STFST00+I
 sta screen+22*(19+I/2)+10+I .mod 2
 sta $1000+22*(19+I/2)+10+I .mod 2
 lda #7
 sta color+22*(19+I/2)+10+I .mod 2
 .endrepeat
 lda hp
 jsr digits
 sta screen+449
 sta $1000+449
 stx screen+448
 stx $1000+448
 lda weapon
 beq :+
 lda shells
 jsr digits
 sta screen+22*21+14
 sta $1000+22*21+14
 stx screen+22*21+13
 stx $1000+22*21+13
 lda #gS
 sta screen+22*21+12
 sta $1000+22*21+12
 jmp killcount
:
 lda #0
 sta screen+22*21+14
 sta $1000+22*21+14
 sta screen+22*21+13
 sta $1000+22*21+13
 lda #gP
 sta screen+22*21+12
 sta $1000+22*21+12
killcount:
 lda kills
 jsr digits
 sta screen+460
 sta $1000+460
 stx screen+459
 stx $1000+459
 rts
digits:
 ldx #g0
:
 cmp #10
 bcc :+
 inx
 sbc #10
 jmp :-
:
 clc
 adc #g0
 rts
.segment "BOOT"
present:
 ldx #0
:
 .repeat 2,I
 lda screen+256*I,x
 sta $1000+256*I,x
 lda color+256*I,x
 sta $9400+256*I,x
 .endrepeat
 inx
 bne :-
 rts
presentView:
 lda $0d
 bne present
 ldx #65
:
 .repeat 6,I
 lda screen+66*I,x
 sta $1000+66*I,x
 .endrepeat
 .repeat 4,I
 lda color+132+66*I,x
 sta $9400+132+66*I,x
 .endrepeat
 dex
 bpl :-
 rts
.segment "GAME"
automap:
 lda #0
 sta cachedX
 swap maps
 .if !MAX
 lda #<chart
 sta $30
 lda #>chart
 sta $31
 lda #<(screen+2)
 sta ptr
 lda #>(screen+2)
 sta ptr+1
 lda #23
 sta tmp
maprow:
 ldy #17
mapcell:
 lda ($30),y
 pha
 and #63
 clc
 adc #mapbase
 sta (ptr),y
 pla
 rol
 rol
 rol
 and #3
 eor #6
 ldx ptr+1
 pha
 txa
 clc
 adc #2
 sta ptr+1
 pla
 sta (ptr),y
 stx ptr+1
 dey
 bpl mapcell
 clc
 lda $30
 adc #18
 sta $30
 bcc :+
 inc $31
:
 clc
 lda ptr
 adc #22
 sta ptr
 bcc :+
 inc ptr+1
:
 dec tmp
 bne maprow
 .else
 ldx #17
maploop:
 .repeat 23,I
 lda chart+18*I,x
 clc
 adc #mapbase
 sta screen+2+22*I,x
 lda chartcolor+18*I,x
 sta color+2+22*I,x
 .endrepeat
 dex
 bmi :+
 jmp maploop
:
 .endif
 ldx py
 lda maplo,x
 sta ptr
 lda maphi,x
 clc
 adc #$5c
 sta ptr+1
 ldx px
 ldy mapx,x
 lda #gO
 sta (ptr),y
 lda ptr+1
 clc
 adc #2
 sta ptr+1
 lda #1
 sta (ptr),y
 lda #0
 sta $900d
 jsr present
:
 lda $9121
 and #16
 beq :-
 swap restore
 ldx #109
 lda #0
:
 sta screen+396,x
 sta color+22,x
 dex
 bpl :-
 rts
actors:
 ldx #26
actorloop:
 lda $280,x
 beq skipactor
 sta dist
 stx tmp
 lda $320,x
 clc
 adc $340,x
 lsr
 tay
 lda $0200,x
 beq :+
 jsr corpse
 jmp finishactor
:
 cpy #8
 bcc :+
 cpy #14
 bcs :+
 stx target
:
 jsr choosePose
finishactor:
 ldx tmp
skipactor:
 dex
 cpx #15
 bne actorloop
 rts
 ; Select a pose separately for each visible actor. A raised claw
 ; telegraphs a launch. Guards raise their weapon just before a hit.
.segment "BOOT"
choosePose:
 sty prev
 lda tick
 clc
 adc tmp
 and #4
 lsr
 lsr
 sta shade
 ldx tmp
 cpx #21
 beq impPose
 cpx #25
 bcs impPose
 lda tick
 and #15
 cmp #12
 bcs windup
 cmp #2
 bcs normalPose
windup:
 lda dist
 cmp #21
 bcs normalPose
 lda #2
 sta shade
normalPose:
 lda dist
 cmp #13
 bcs guardPose
 lda shade
 asl
 sta half
 asl
 clc
 adc half
 sta half
 ldy prev
 jmp big
impPose:
 lda tick
 and #15
 cmp #12
 bcc impIdle
 ldy #0
 cpx #21
 beq checkShot
 ldy #16
 cpx #25
 beq checkShot
 ldy #32
checkShot:
 lda ballstate+13,y
 bne impIdle
 lda dist
 cmp #27
 bcs impIdle
 lda #2
 sta shade
impIdle:
 lda shade
 clc
 adc #3
 bne smallPose
guardPose:
 lda shade
smallPose:
 asl
 asl
 sta half
 ldy prev
 jmp small
.segment "GAME"
.macro actor size
 tya
 sec
 sbc #size/2
 tax
 ldy half
 lda #size
 sta prev
loop:
 cpx #22
 bcs advance
 lda $360,x
 cmp dist
 bcc advance
 .repeat size+1,I
 lda .ident(.sprintf("pose%d%d",size,I)),y
 beq :+
 sta screen+22*(9-size/2+I),x
 .if I < 2
 lda #7
 .elseif I < 4
 lda #2
 .else
 lda #4
 .endif
 sta color+22*(9-size/2+I),x
 :
 .endrepeat
advance:
 inx
 iny
 dec prev
 beq :+
 jmp loop
:
 rts
.endmacro
.proc big
 actor 6
.endproc
.proc small
 actor 4
.endproc
; Once per staggered interval, move a visible enemy one free tile.
pursue:
 lda tick
 and #7
 beq :+
 rts
:
 ldx #26
hunt:
 lda $0200,x
 bne again
 lda $280,x
 cmp #6
 bcc again
 cmp #29
 bcs again
 lda $380,x
 sta rx
 lda $3a0,x
 sta ry
 lda tick
 and #8
 beq vertical
 lda px
 eor rx
 and #$fc
 beq vertical
 lda px
 cmp rx
 lda #4
 bcs :+
 lda #$fc
:
 clc
 adc rx
 sta rx
 jmp try
vertical:
 lda py
 eor ry
 and #$fc
 beq again
 lda py
 cmp ry
 lda #4
 bcs :+
 lda #$fc
:
 clc
 adc ry
 sta ry
try:
 jsr lookup
 beq freecell
 cmp #12
 bne again
freecell:
 sta tmp
 lda #0
 sta cachedX
 txa
 sta (ptr),y
 lda $380,x
 sta rx
 lda $3a0,x
 sta ry
 jsr lookup
 lda $260,x
 sta (ptr),y
 lda tmp
 sta $260,x
again:
 dex
 cpx #15
 bne hunt
idle:
 rts
.include "effects.s"
materials:.byte 0,0,64,128,0,0,0,192,192
palette:.byte 0,3,7,4,1,1,1,5,2
.include "tables.inc"
titleline:.byte gV,gI,gC,0,g2,g0,0,0,gE,g1,gM,g1
fireline:.byte 0,gS,gP,gA,gC,gE,0,gF,gI,gR,gE,0
banner:.byte gD,gO,gO,gM,0,gH,gP,0,0,0,0,0,0,gK,gI,gL,gL,gS,0,0,0,0
result:.byte gD,gE,gA,gD,0,gC,gL,gE,gA,gR
level:.incbin "packed.bin"
