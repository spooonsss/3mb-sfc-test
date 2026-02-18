; third megabyte should be mapped to fourth megabyte

; assemble using asar
; loosely based on Vitor Vilela's sa1 speed test

LOROM

org $8000
fillbyte $00 : fill $008000

org $208000
db "megabyte second"
org $408000
db "megabyte third"
; 0x20 banks in a megabyte
!read_addr #= $800000|$608000
; !read_addr #= $608000


; org $1FFFF8
; db "asdfasdf"
; org $3FFFFF
org $5FFFF8
db "rom__end" ; writing this ensures 3MB rom output, instead of ending early


org $ffb0
dw $0000
dd $00000000
db $00,$00,$00,$00,$00,$00,$00
db $00
db $00
db $00
;   123456789012345678901
db "read past rom bounds "
db $30 ; lorom fastrom
db $00 ; no sram
db $0C ; rom 4MB -- there is no option for 3MB -- Super Metroid has 0x0C here
db $00 ; sram size

db $00
db $33
db $01

dw $0000
checksum:
dw $ffff

dd $00000000
dw break
dw break
dw break
dw NMI
dw break
dw break
dd $00000000
dw break
dw break
dw break
dw break
dw Reset
dw break

org $008000
Reset:
    sei						;\ irq disabled
    clc						;|
    xce						;| disable 6506 emulation
    stz $4200				;|
    stz $420b				;|
    stz $420c				;|
    stz $2140				;|
    stz $2141				;|
    stz $2142				;|
    stz $2143				;| disable dma, h-dma, nmi, auto-joy, "spc700"
    rep #$38				;| disable decimal, a/x/y
    lda #$01ff				;|
    tcs						;| stack pointer = 1fff
    lda #$0000				;|
    tcd						;| zero direct page
    pha						;|
    plb						;|
    plb						;| program bank = 00
    sep #$30				;/

    lda #$00				;\ fastrom off
    sta $420d				;/

    lda #$80				;\ f-blank on
    sta $2100				;/

    lda #$80
    sta $2115
    stz $2116
    stz $2117

    ; init ppu
    stz $2101
    stz $2102
    stz $2103
    stz $2105 ; mode 0, 256x256 tilemap
    stz $2106

    lda #$40
    sta $2107 ; layer 1 = tilemap $8000, 256x256 tilemap
    lda #$44
    sta $2108

    stz $210b ; l1 character data = $0000

    ; setup palette
    ; color 0 = $0000
    ; color 1 = $7bde
    ; color 2 = $0000
    ; color 3 = $39ce

    ldy #$20
-	sty $2121
    stz $2122
    stz $2122
    lda #$de
    sta $2122
    lda #$7b
    sta $2122
    stz $2122
    stz $2122
    lda #$ce
    sta $2122
    lda #$39
    sta $2122

    cpy #$00
    beq +
    ldy #$00
    bra -
+

    lda #$20
    sta $2132 ; COLDATA

    lda #$40
    sta $2132

    lda #$8d
    sta $2132

    ; dma graphics
    rep #$20
    stz $2116
    lda #$1801
    sta $4300
    lda #Graphics
    sta $4302
    stz $4304
    lda #$1000
    sta $4305
    ldy #$01
    sty $420b

    ; dma tilemap
    lda #$4000
    sta $2116
    lda #$1809
    sta $4300
    lda #tilemap
    sta $4302
    lda #$1000
    sta $4305
    sty $420b

    sep #$20
    stz $212c ; TM
	stz $212e ; TMW
    lda #$01
    sta $212d ; TS
	stz $212f ; TSW

    lda #$02
    sta $2130
    lda #$20
    sta $2131 ; CGADSUB

    lda #$fd
    sta $210e ; BG1HOFS
    stz $210e
    stz $210d
    stz $210d

    stz $212a
    stz $212b

    stz $2123
    stz $2125
    stz $2133

    ; display "V", 5A22 version, ppu1 version, ppu2 version
    lda #$38
    sta $2116
    lda #$43
    sta $2117

    lda #$55
    sta $2118
    stz $2119

    lda $4210
    and #$0F
    sta $2118
    stz $2119

    lda $213E
    and #$0F
    sta $2118
    stz $2119

    lda $213F
    and #$0F
    sta $2118
    stz $2119

; display checksum
    lda #$18
    sta $2116
    lda #$43
    sta $2117

    lda.l checksum+1
    lsr #4
    sta $2118
    stz $2119

    lda.l checksum+1
    and #$0F
    sta $2118
    stz $2119

    lda.l checksum
    lsr #4
    sta $2118
    stz $2119

    lda.l checksum
    and #$0F
    sta $2118
    stz $2119


; display !read_addr text
    lda #$84
    sta $2116
    lda #$41
    sta $2117

    ldx #$00
-
    lda.l !read_addr,x
    nop
    clc
    adc.b #10-'a'
    sta $2118
    stz $2119
    inx
    cpx #21
    bne -


; display !read_addr hex
    lda #$64
    sta $2116
    lda #$42
    sta $2117

    ldx #$00
-
    lda.l !read_addr,x
    nop
    and #$F0
    lsr #4
    sta $2118
    stz $2119
    lda.l !read_addr,x
    nop
    and #$0F
    sta $2118
    stz $2119
    inx
    cpx #21
    bne -



    lda #$0f
    sta $2100 ; INIDISP

    lda $4210
    lda #$80
    sta $4200
break:
    -
    bra -

NMI:
    rti

Graphics:
    incbin gfx.bin

tilemap:
    db $78
