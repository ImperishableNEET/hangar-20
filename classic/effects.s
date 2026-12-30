latest=$4c
ballstate=$029b
ballfirst=$02cb
balllast=$02ce
slot=$4d
ballcount=3
life=$32
pain=$33
ballX=$34
ballY=$35
seenball=$36
first=$37
last=$38
stride=$39
delta=$3a
deltaY=$3b
sign=$3c
signY=$3d
errX=$3e
errY=$3f
.export missile,showball,face,corpse,floor
; Each imp owns one slot. Copy its state into the integrator scratch area.
resetballs:
 ldx #47
 lda #0
:
 sta ballstate,x
 dex
 bpl :-
 .if MAX
 ldx #191
:
 lda rowhi,x
 and #$7f
 sta rowhi,x
 dex
 bpl :-
 .endif
 ldx #0
 jmp probesOff
clearballview:
 ldx #2
 lda #255
:
 sta ballfirst,x
 dex
 bpl :-
 lda #0
 rts

missile:
 lda tick
 and #15
 beq activeShots
 lda ballstate+13
 ora ballstate+29
 ora ballstate+45
 bne activeShots
 rts
activeShots:
 ldy #32
 lda #0
unmark:
 lda ballstate+10,y
 tax
 beq :+
 .repeat 3,I
 lda rowhi-1+I,x
 and #$7f
 sta rowhi-1+I,x
 .endrepeat
:
 tya
 sec
 sbc #16
 tay
 lda #0
 cpy #240
 bne unmark
 sta slot
updateball:
 lda slot
 asl
 asl
 asl
 asl
 tay
 ldx #13
loadball:
 lda ballstate,y
 cpx #1
 beq :+
 sta life,x
:
 iny
 dex
 bpl loadball
 lda life
 beq trylaunch
 jsr fly
 jmp saveball
trylaunch:
 lda tick
 and #15
 bne saveball
 ldx slot
 lda owners,x
 tax
 jsr launch
saveball:
 lda slot
 asl
 asl
 asl
 asl
 tay
 ldx #13
:
 lda life,x
 sta ballstate,y
 iny
 dex
 bpl :-
 inc slot
 lda slot
 cmp #ballcount
 bne updateball
 jsr probesOff
 ldy #32
mark:
 lda ballstate+13,y
 beq :+
 lda ballstate+10,y
 tax
 jsr probesOn
 .repeat 3,I
 lda rowhi-1+I,x
 ora #$80
 sta rowhi-1+I,x
 .endrepeat
:
 tya
 sec
 sbc #16
 tay
 cpy #240
 bne mark
 rts
probesOff:
 lda #$b9
 sta ballprobe
 lda #<rowhi
 sta ballprobe+1
 lda #>rowhi
 sta ballprobe+2
 rts
probesOn:
 lda #$20
 sta ballprobe
 lda #<probeRow
 sta ballprobe+1
 lda #>probeRow
 sta ballprobe+2
 rts
probeRow:
 lda rowhi,y
 bpl :+
 stx rx
 jsr sight
 ldx rx
 ldy ry
 lda rowhi,y
 and #$7f
:
 rts
owners:.byte 21,25,26
launch:
 lda $0200,x
 bne reject
 lda $280,x
 beq reject
 cmp #27
 bcs reject
 lda $380,x
 ora #2
 and #$fe
 sta ballX
 lda $3a0,x
 ora #2
 and #$fe
 sta ballY
 ldx #1
aim:
 lda #1
 sta sign,x
 lda px,x
 sec
 sbc ballX,x
 bcs :+
 eor #255
 clc
 adc #1
 dec sign,x
 dec sign,x
:
 sta delta,x
 dex
 bpl aim
 lda delta
 cmp deltaY
 bcs :+
 lda deltaY
:
 sta stride
 lsr
 sta errX
 sta errY
 lda #60
 sta life
 sec
 rts
reject:
 clc
nofire:
 rts
fly:
 dec life
 ldx #1
axis:
 lda errX,x
 clc
 adc delta,x
 cmp stride
 bcc :+
 sbc stride
 sta errX,x
 lda ballX,x
 clc
 adc sign,x
 sta ballX,x
 jmp axisdone
:
 sta errX,x
axisdone:
 dex
 bpl axis
 lda ballX
 sta rx
 lda ballY
 sta ry
 jsr lookup
 beq proximity
 cmp #9
 bcs proximity
 lda #0
 sta life
 rts
proximity:
 ldx #1
:
 lda ballX,x
 sec
 sbc px,x
 clc
 adc #1
 cmp #3
 bcs nofire
 dex
 bpl :-
 lda #0
 sta life
 lda #16
 jmp damage
sight:
 ldy #32
 ldx #2
sightball:
 lda ballstate+13,y
 beq nextsight
 lda ry
 sec
 sbc ballstate+10,y
 clc
 adc #1
 cmp #3
 bcs nextsight
 lda rx
 sec
 sbc ballstate+11,y
 clc
 adc #1
 cmp #3
 bcs nextsight
 lda ballfirst,x
 bpl :+
 lda col
 sta ballfirst,x
:
 lda col
 sta balllast,x
nextsight:
 tya
 sec
 sbc #16
 tay
 dex
 bpl sightball
 rts
showball:
 ldy #2
nextdraw:
 lda ballfirst,y
 bmi :+++
 clc
 adc balllast,y
 lsr
 tax
 lda #252
 sta screen+22*9,x
 lda tick
 and #1
 beq :+
 lda #7
 bne :++
:
 lda #2
:
 sta color+22*9,x
:
 dey
 bpl nextdraw
 rts

face:
 lda hp
 beq deadface
 lda pain
 beq :+
 dec pain
 ldy #144
 bne copyface
:
 lda cool
 cmp #4
 bcc :+
 ldy #192
 bne copyface
:
.if MAX
 lda hp
 cmp #30
 bcs :+
 ldy #32
 bne highface
:
 cmp #60
 bcs :+
 ldy #240
 bne copyface
:
.endif
 lda tick
 and #24
 lsr
 lsr
 lsr
 tax
 ldy gaze,x
copyface:
 cpy #240
 beq worn
 ldx #0
:
 lda faces,y
 sta $1800+193*8,x
 iny
 inx
 cpx #48
 bne :-
 rts
deadface:
 ldy #80
highface:
.if MAX
 ldx #0
:
 lda faces+256,y
 sta $1800+193*8,x
 iny
 inx
 cpx #48
 bne :-
 rts
worn:
 ldx #47
:
 lda faces+240,x
 sta $1800+193*8,x
 dex
 bpl :-
 rts
.else
worn:
 ldy #144
 jmp copyface
.endif
gaze:.byte 0,48,0,96

corpse:
 cpy #21
 bcc :+
 dey
:
 cpx latest
 bne settled
 lda $0200,x
 cmp #2
 bcs falling
settled:
 lda #24
 sta screen+22*11,y
 lda #25
 sta screen+22*11+1,y
 lda #2
 sta color+22*11,y
 sta color+22*11+1,y
 rts
falling:
 sty prev
 lda $0200,x
 sec
 sbc #1
 lsr
 lsr
 cmp #4
 bcc :+
 lda #3
:
 eor #3
 sta shade
.if MAX
 cpx #21
 beq :+
 cpx #25
 bcc :++
:
 lda shade
 ora #4
 sta shade
:
.endif
 lda shade
 asl
 asl
 asl
 asl
 asl
 tay
 ldx #0
:
 lda falls,y
 sta $1fc0,x
 iny
 inx
 cpx #32
 bne :-
 ldx prev
 .repeat 4,I
 lda #248+I
 sta screen+22*(10+I/2)+I .mod 2,x
 lda #2
 sta color+22*(10+I/2)+I .mod 2,x
 .endrepeat
 rts

.if MAX
; 16 depths x 256 headings x X/Y. Planes occupy $a000 through $bfff.
makefloor:
 ldx #0
nextdir:
 lda #$a0
 sta storeX+2
 lda #$b0
 sta storeY+2
 lda #128
 sta fx
 sta fy
 lda #0
 sta rx
 sta ry
depth:
 clc
 lda fx
 adc dx0,x
 sta fx
 lda rx
 adc dx1,x
 sta rx
storeX:
 sta $a000,x
 clc
 lda fy
 adc dy0,x
 sta fy
 lda ry
 adc dy1,x
 sta ry
storeY:
 sta $b000,x
 inc storeX+2
 inc storeY+2
 lda storeX+2
 cmp #$b0
 bne depth
 inx
 bne nextdir
 rts
floor:
 ldy bearing
 .repeat 8,I
 .scope
 D .set 63/(3+2*I)
 .if D>16
 D .set 16
 .endif
 lda dist
 cmp #D+1
 bcc skip
 lda $a000+(D-1)*256,y
 clc
 adc px
 sta rx
 lda $b000+(D-1)*256,y
 clc
 adc py
 sta ry
 jsr lookup
 jsr surface
 sta screen+22*(10+I),x
 tya
 sta color+22*(10+I),x
 ldy bearing
skip:
 .endscope
 .endrepeat
 rts
surface:
 cmp #9
 beq toxic
 cmp #12
 beq carpet
 ldy #3
 lda rx
 eor ry
 and #3
 beq seam
 lda #253
 rts
seam:
 lda #254
 rts
toxic:
 ldy #5
 lda tick
 lsr
 eor rx
 and #2
 beq seam
 lda #255
 rts
carpet:
 ldy #6
 lda #255
 rts
.endif
; Rebuild the first 64 wall pairs after displaying the map or logo.
restore:
 lda #0
 sta prev
 sta shade
 ldx #0
pair:
 ldy prev
 lda parts,y
 asl
 asl
 asl
 asl
 ldy shade
 ora parts,y
putbyte:
 sta $1800+31*8,x
 inx
 bne more
 inc putbyte+2
 lda putbyte+2
 cmp #$1a
 bne more
 lda #$18
 sta putbyte+2
 rts
more:
 inc prev
 inc shade
 lda shade
 and #7
 bne pair
 lda shade
 cmp #80
 beq newline
 lda prev
 sec
 sbc #8
 sta prev
 jmp pair
newline:
 lda #0
 sta shade
 jmp pair
.segment "BOOT"
maps:
 ldx #0
mapbyte:
 txa
 lsr
 lsr
 lsr
 and #7
 tay
 txa
 and #4
 beq :+
 txa
 lsr
 lsr
 lsr
 lsr
 lsr
 lsr
 tay
:
 lda mapbits,y
 sta $1800+31*8,x
 txa
 and #4
 beq low
 lda mapbits+4,y
 jmp storehi
low:
 lda mapbits,y
storehi:
 sta $1900+31*8,x
 inx
 bne mapbyte
 rts
.segment "GAME"
floor:
 .repeat 5,I
 .scope
 D=10-I*2
 lda dist
 cmp #D+1
 bcc skip
 .if I=4
 lda nearFloor,x
 .else
 lda floorData+22*I,x
 .endif
 cmp #9
 bne :+
 lda #5
 bne paint
:
 cmp #12
 bne dry
 lda #6
paint:
 sta color+22*(12+I),x
 lda #255
 bne draw
dry:
 lda #3
 sta color+22*(12+I),x
 lda #253
draw:
 sta screen+22*(12+I),x
skip:
 .endscope
 .endrepeat
 rts
