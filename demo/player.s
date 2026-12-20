; Timer 1 drives the score independently of the renderer.
.export music_irq
cursor=$40
remain=$46
sustain=$49
music_start:
 sei
 lda #$7f
 sta $912e
 lda #<music_irq
 sta $314
 lda #>music_irq
 sta $315
 .repeat 3,I
 lda #<.ident(.sprintf("song%d",I))
 sta cursor+I*2
 lda #>.ident(.sprintf("song%d",I))
 sta cursor+I*2+1
 lda #1
 sta remain+I
 lda #0
 sta sustain+I
 sta $900a+I
 .endrepeat
 sta $900d
 lda #$40
 sta $912b
 lda #<15832
 sta $9124
 lda #>15832
 sta $9125
 lda #$c0
 sta $912e
 cli
 rts

; The VIC KERNAL IRQ entry already saved A,X,Y.
music_irq:
 bit $9124
 .repeat 3,I
 dec remain+I
 bne :+++
 ldy #0
 lda (cursor+2*I),y
 bne :+
 lda #<.ident(.sprintf("song%d",I))
 sta cursor+I*2
 lda #>.ident(.sprintf("song%d",I))
 sta cursor+I*2+1
 lda (cursor+2*I),y
:
 tax
 inc cursor+2*I
 bne :+
 inc cursor+2*I+1
:
 lda .ident(.sprintf("span%d",I)),x
 sta remain+I
 lda .ident(.sprintf("gate%d",I)),x
 sta sustain+I
 lda .ident(.sprintf("pitch%d",I)),x
 sta $900a+I
 jmp :++
:
 lda sustain+I
 beq :+
 dec sustain+I
 bne :+
 lda #0
 sta $900a+I
:
 .endrepeat
 pla
 tay
 pla
 tax
 pla
 rti
