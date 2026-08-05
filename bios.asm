; z80dasm 1.1.6
; command line: z80dasm -atl --origin=0xe41e -o bios.asm test.bin

	org	0e41eh

BOOT_STACK: equ 00080h

CCP:		equ 0d000h

	; --- I/O Ports ---
PORT_VIDEO_ROW:     equ	000h            ; SAA5120 row address
PORT_VIDEO_CHAR:    equ	001h            ; SAA5120 character data (bit 6 = write strobe)
PORT_VIDEO_ATTR:    equ	002h            ; SAA5120 attribute data
PORT_SCROLL:        equ	003h            ; SAA5120 scroll register
PORT_SCROLL_ALT:    equ	004h            ; SAA5120 scroll register (alternate)
PORT_TIMER:         equ	007h            ; CTC timer reload
PORT_FDC_CMD:       equ	010h            ; FD1797 command (W) / status (R)
PORT_FDC_TRACK:     equ	011h            ; FD1797 track register
PORT_FDC_SECTOR:    equ	012h            ; FD1797 sector register
PORT_FDC_DATA:      equ	013h            ; FD1797 data register
PORT_SYS_CTRL:      equ	020h            ; System control (LED/drive/bank)
PORT_KBD_DATA:      equ	030h            ; KR3600 keyboard data (7-bit)
PORT_UART_DATA:     equ	050h            ; 2661 UART data
PORT_UART_STATUS:   equ	051h            ; 2661 UART status
PORT_UART_MODE:     equ	052h            ; 2661 UART mode
PORT_UART_CMD:      equ	053h            ; 2661 UART command
PORT_LUCY_REG:      equ	060h            ; SAA5070 LUCY register select
PORT_LUCY_DATA:     equ	070h            ; SAA5070 LUCY register data

	; --- 2661 UART Configuration ---
UART_MODE1_VAL:     equ	04eh            ; Mode register 1: 8N1
UART_MODE2_VAL:     equ	03eh            ; Mode register 2: 16x clock
UART_CMD_VAL:       equ	027h            ; Command: TX/RX enable, RTS, DTR, normal operation

	; --- FD1797 Commands ---
FDC_CMD_RESTOREFAST: equ 00ch            ; Restore to track 0, no verify, fast step, no update
FDC_CMD_RESTORE:    equ	00fh            ; Restore to track 0, verify, 6ms step
FDC_CMD_SEEK:       equ	01fh            ; Seek to track, verify, 6ms step
FDC_CMD_STEP_IN:    equ	05fh            ; Step in, update track reg, 6ms step
FDC_CMD_READ_SEC:   equ	088h            ; Read sector (side bit OR'd separately)
FDC_CMD_READ_ADDR:  equ	0c4h            ; Read address mark
FDC_CMD_FORCE_INT:  equ	0d0h            ; Force interrupt (terminate command)

	; --- FD1797 Status Masks ---
FDC_STAT_ERR_SEEK:  equ	018h            ; Bits 3-4: CRC error + seek error
FDC_STAT_ERR_READ:  equ	03ch            ; Bits 2-5: read error flags

; --- ASCII Control Characters ---
CR:                 equ	00dh            ; Carriage return
LF:                 equ	00ah            ; Line feed
ESC:                equ	01bh            ; Escape
EOT:                equ	003h            ; End of Text

; RAM addresses
NMI_BACKUP:	equ 0ed2eh
TRACK:		equ 0fadbh
SECTOR:		equ 0faddh
DPB0:		equ 0f54ah
DPB1:		equ 0f55eh
DRIVENB:	equ 0fadah
RAM_E670:	equ 0e670h
RAM_F547:	equ 0f547h
RAM_F55B:	equ 0f55bh
RAM_F6C5:	equ 0f6c5h
RAM_F6C6:	equ 0f6c6h
RAM_F6C8:	equ 0f6c8h
RAM_F6C9:	equ 0f6c9h
RAM_F6CA:	equ 0f6cah
RAM_F6CB:	equ 0f6cbh
RAM_F6CC:	equ 0f6cch
RAM_F6CD:	equ 0f6cdh
RAM_F6CE:	equ 0f6ceh
RAM_F6D0:	equ 0f6d0h
RAM_F6D2:	equ 0f6d2h
RAM_F6D3:	equ 0f6d3h
RAM_F6D4:	equ 0f6d4h
RAM_F6D5:	equ 0f6d5h
RAM_F6DA:	equ 0f6dah
RAM_F8DA:	equ 0f8dah
RAM_FADF:	equ 0fadfh ; Something to do with Floppy DMA?
RAM_FAE1:	equ 0fae1h
BIOS_STACK:	equ 0fbe3h
RAM_FBE9:	equ 0fbe9h
RAM_FFFB:	equ 0fffbh
RAM_FFFE:	equ 0fffeh ; Set to zero in boot, then nothing is done with it
RAM_FFFF:	equ 0ffffh ; Bits are used as flags

BOOT:
	jp _init
	db 226
	db 01
_init:
	di
	ld sp,BOOT_STACK	; Stack at 0x80 until we reach warm boot
	ld hl,RAM_FFFB
	ld (hl),000h
	ld hl,RAM_FFFE
	ld (hl),000h

	inc hl
	bit 3,(hl)
	jr z,le43dh		; Check bit 3 of 0xFFFF, if zero skip
	ld de,00001h		;e436	11 01 00 	. . .
	ld (RAM_E670),de	;e439	ed 53 70 e6 	. S p .
le43dh:
	ld (hl),050h		;0xFFFF <- bit 5 and 6

	; Row 25, column 0, print 0x01?
	; Attr=0x2E=46, maybe for initializing or clearing screen.
	ld a,019h
	ld (CURSOR_ROW),a
	xor a
	ld (CURSOR_COL),a
	ld a,(le981h)
	ld (CURSOR_CHAR),a
	ld a,02eh
	ld (CURSOR_ATTR),a
	call WRITE_VRAM

	; Probably same here
	ld a,080h
	ld (CURSOR_COL),a
	call WRITE_VRAM

	xor a
_clear_screen: ; Not sure since I don't have the SAA5120 datasheet
	ld (CURSOR_ROW),a	; Row = 0
	xor a
	ld (CURSOR_COL),a	; Col = 0
	ld a,020h
	ld (CURSOR_ATTR),a	; Attr = 0x20
	ld a,00eh
	ld (CURSOR_CHAR),a	; Char = 0xE (Shift out??)
	; Fill row?
	call sub_e514h
	ld a,(CURSOR_ROW)
	inc a
	cp 019h
	jr nz,_clear_screen		; Do that for ROW from zero to 25

	xor a
	ld (CURSOR_ROW),a	; Row = 0
	ld (CURSOR_COL),a	; Col = 0
	ld (le980h),a		; Something to do with scroll
	out (PORT_SCROLL),a
	call sub_e508h

	; Interrupt mode 1, all handlers immediately return (RET = C9)
	im 1
	ld a,0c9h
	ld (00008h),a
	ld (00010h),a
	ld (00018h),a
	ld (00020h),a
	ld (00028h),a
	ld (00030h),a
	ld (00038h),a
	ei

	; I/O byte default value = 0x81
	ld a,(IOBYTE)
	ld (00003h),a

	; Default user = 0
	xor a
	ld (00004h),a

	; Print "CP/M vers 2.24 Portable 2"
	ld hl,CPM_STRING	;e4ae	21 9c e5 	! . .
	call PRINT		;e4b1	cd 41 e9 	. A .

	; Compute available RAM
	ld hl,BIOS_FUNCTABLE	; 0xE600
	ld a,h			; 0xE6
	add a,006h              ; +6 for CCP/BDOS = 0xEC
	rrca                    ;
	rrca			; 0x3B = 59 kilobytes
	ld h,000h
	ld l,a			; HL = 0x003B
	xor a
	ld b,010h		;e4c0	06 10 	. .
	ld c,00ah		;e4c2	0e 0a 	. .

le4c4h:
	; HL = 0x00B9
	add hl,hl		;e4c4	29 	)
	rla			;e4c5	17 	.
	jr c,le4cbh		;e4c6	38 03 	8 .
	cp c			;e4c8	b9 	.
	jr c,le4cdh		;e4c9	38 02 	8 .
le4cbh:
	inc l			;e4cb	2c 	,
	sub c			;e4cc	91 	.
le4cdh:
	dec b			;e4cd	05 	.
	jr nz,le4c4h		;e4ce	20 f4 	  .

	; Print available RAM size, here 59
	push af
	ld a,l
	add a,030h		;0x30 = '0'
	ld c,a
	call CONOUT

	pop af
	add a,030h		;0x30 = '0'
	ld c,a
	call CONOUT

	; " k Bull Micral"
	ld hl,MICRAL_STR
	call PRINT

	; Configure UART
	; 8N1, 16x clock divider, ~DTR output low, ~RTS output low, RX/TX enable
	ld a,UART_MODE1_VAL
	out (PORT_UART_MODE),a
	ld a,UART_MODE2_VAL
	out (PORT_UART_MODE),a
	ld a,UART_CMD_VAL
	out (PORT_UART_CMD),a

	ld a,000h
	ld (RAM_F6CB),a		;e4f3	32 cb f6 	2 . .
	ld (RAM_F6C5),a		;e4f6	32 c5 f6 	2 . .
	ld hl,lf38ah		;e4f9	21 8a f3 	! . .
	ld (le67ah),hl		;e4fc	22 7a e6 	" z .
	ld hl,le70dh		;e4ff	21 0d e7 	! . .
	ld (0e6feh),hl		;e502	22 fe e6 	" . .
	jp WBOOT		;e505	c3 7c e6 	. | .

sub_e508h:
	ld a,020h		;e508	3e 20 	>
	ld (CURSOR_ATTR),a		;e50a	32 7e e9 	2 ~ .
	ld a,0ceh		;e50d	3e ce 	> .
	ld (CURSOR_CHAR),a		;e50f	32 7f e9 	2  .
	jr WRITE_VRAM		;e512	18 1e 	. .
sub_e514h:
	call WRITE_VRAM		;e514	cd 32 e5 	. 2 .
	ld a,(CURSOR_COL)		;e517	3a 7d e9 	: } .
	inc a			;e51a	3c 	<
	ld (CURSOR_COL),a		;e51b	32 7d e9 	2 } .
	bit 7,a		;e51e	cb 7f 	. 
	jr nz,le52dh		;e520	20 0b 	  .
	cp 028h		;e522	fe 28 	. (
	jr nz,sub_e514h		;e524	20 ee 	  .
	ld a,080h		;e526	3e 80 	> .
	ld (CURSOR_COL),a		;e528	32 7d e9 	2 } .
	jr sub_e514h		;e52b	18 e7 	. .
le52dh:
	cp 0a8h		;e52d	fe a8 	. .
	jr nz,sub_e514h		;e52f	20 e3 	  .
	ret			;e531	c9 	.

; Usage copied from boot ROM. Writes to screen character.
; Checks CURSOR_ROW, CURSOR_COL, CURSOR_ATTR, CURSOR_CHAR
WRITE_VRAM:
	ld hl,CURSOR_ROW
	ld a,(hl)
	out (PORT_VIDEO_ROW),a	; Set row number

	inc hl			; Cursor column
	ld d,(hl)			;e539	56 	V
	ld a,(hl)			;e53a	7e 	~
	or 040h		;e53b	f6 40 	. @
	ld b,a			;e53d	47 	G
	inc hl			;e53e	23 	#
	ld c,(hl)			;e53f	4e 	N
	inc hl			;e540	23 	#
	ld e,(hl)			;e541	5e 	^

	ld hl,RAM_FFFF		;e542	21 ff ff 	! . .
	set 5,(hl)		;e545	cb ee 	. .

	ld a,006h		;e547	3e 06 	> .
	out (PORT_LUCY_REG),a		;e549	d3 60 	. `
_wait_video_sync:
	in a,(PORT_LUCY_DATA)
	bit 0,a		;e54d	cb 47 	. G
	jr z,_wait_video_sync		;e54f	28 fa 	( .
	ld a,(hl)			;e551	7e 	~
	res 5,(hl)		;e552	cb ae 	. .
	ld h,(hl)			;e554	66 	f
	push hl			; Delay
	pop hl
	out (PORT_SYS_CTRL),a	; Enable video write mode
	ld a,b
	out (PORT_VIDEO_CHAR),a	; Write char (strobe)
	ld a,c
	out (PORT_VIDEO_ATTR),a	; Write attr
	ld a,d
	out (PORT_VIDEO_CHAR),a	; Write char
	ld a,e
	out (PORT_VIDEO_ATTR),a	; Write attr again (SAA51Z0 shenanigans probably)
	ld a,h
	out (PORT_SYS_CTRL),a	; Restore sys_flags
	ret

; Unused?
sub_le569h:
	ld hl,CURSOR_ROW		;e569	21 7c e9 	! | .
	ld a,(hl)			;e56c	7e 	~
	out (PORT_VIDEO_ROW),a		;e56d	d3 00 	. .
	inc hl			;e56f	23 	#
	ld d,(hl)			;e570	56 	V
	ld a,(hl)			;e571	7e 	~
	or 040h		;e572	f6 40 	. @
	ld b,a			;e574	47 	G
	ld hl,RAM_FFFF		;e575	21 ff ff 	! . .
	set 5,(hl)		;e578	cb ee 	. .
	ld a,006h		;e57a	3e 06 	> .
	out (060h),a		;e57c	d3 60 	. `
le57eh:
	in a,(070h)		;e57e	db 70 	. p
	bit 0,a		;e580	cb 47 	. G
	jr z,le57eh		;e582	28 fa 	( .
	ld a,(hl)			;e584	7e 	~
	res 5,(hl)		;e585	cb ae 	. .
	ld h,(hl)			;e587	66 	f
	push hl			;e588	e5 	.
	pop hl			;e589	e1 	.
	out (PORT_SYS_CTRL),a		;e58a	d3 20 	.
	ld a,b			;e58c	78 	x
	out (001h),a		;e58d	d3 01 	. .
	in a,(002h)		;e58f	db 02 	. .
	ld c,a			;e591	4f 	O
	ld a,d			;e592	7a 	z
	out (001h),a		;e593	d3 01 	. .
	in a,(002h)		;e595	db 02 	. .
	ld e,a			;e597	5f 	_
	ld a,h			;e598	7c 	|
	out (PORT_SYS_CTRL),a		;e599	d3 20 	.
	ret			;e59b	c9 	.

CPM_STRING:
	db CR,LF,LF
	db "CP/M vers 2.24 Portable 2              "
	db CR,LF
	db "Copyright Digital (c) Research Inc."
	db CR,LF,EOT
MICRAL_STR:
	db " k Bull Micral"
	db CR,LF,LF,EOT

; BIOS function table = 0xE600
BIOS_FUNCTABLE:
	jp BOOT
	jp WBOOT
	jp CONST
	jp CONIN
	jp CONOUT
	jp LIST
	jp PUNCH
	jp READER
	jp HOME
	jp SELDSK
	jp STRTRK
	jp SETSEC
	jp SETDMA
	jp READ
	jp WRITE
	jp LISTST
	jp SECTRAN

; Write C to screen
CONOUT:
	call sub_e729h		;e633	cd 29 e7 	. ) .
	ld bc,lf4e8h		;e636	01 e8 f4 	. . .
	sub l			;e639	95 	.
	pop af			;e63a	f1 	.
	ld l,b			;e63b	68 	h
	rst 20h			;e63c	e7 	.
	ld c,b			;e63d	48 	H
	rst 20h			;e63e	e7 	.

CONIN:
	call sub_e729h		;e63f	cd 29 e7 	. ) .
	ld bc,READER		;e642	01 57 e7 	. W .
	ld c,l			;e645	4d 	M
	ld a,i		;e646	ed 57 	. W
	rst 20h			;e648	e7 	.
	ld b,h			;e649	44 	D
	rst 20h			;e64a	e7 	.
LIST:
	call sub_e729h		;e64b	cd 29 e7 	. ) .
	ld (bc),a			;e64e	02 	.
	ret pe			;e64f	e8 	.
	call p,sub_f195h		;e650	f4 95 f1 	. . .
	sub a			;e653	97 	.
	call p,sub_e744h		;e654	f4 44 e7 	. D .
CONST:
	call sub_e729h		;e657	cd 29 e7 	. ) .
	ld bc,WAIT_UART_RX_READY		;e65a	01 4f e7 	. O .
	inc hl			;e65d	23 	#
	jp (hl)			;e65e	e9 	.
	ld c,a			;e65f	4f 	O
	rst 20h			;e660	e7 	.
	ld c,d			;e661	4a 	J
	rst 20h			;e662	e7 	.
LISTST:
	call sub_e729h		;e663	cd 29 e7 	. ) .
	ld (bc),a			;e666	02 	.
	ld h,0f5h		;e667	26 f5 	& .
	ld c,h			;e669	4c 	L
	rst 20h			;e66a	e7 	.
	ld l,0e9h		;e66b	2e e9 	. .
	ld c,d			;e66d	4a 	J
	rst 20h			;e66e	e7 	.
IOBYTE: ;RAM section?
	add a,c			;e66f	81 	.
	nop			; RAM_E670
	ld bc,0ffffh		;e671	01 ff ff 	. . .
	rst 38h			;e674	ff 	.
	rst 38h			;e675	ff 	.
	rst 38h			;e676	ff 	.
	rst 38h			;e677	ff 	.
	rst 38h			;e678	ff 	.
	rst 38h			;e679	ff 	.
le67ah:
	nop			;e67a	00 	.
	nop			;e67b	00 	.

WBOOT:
	ld sp,BIOS_STACK	;e67c	31 e3 fb 	1 . .
	xor a			;e67f	af 	.
	ld (RAM_F6CA),a		;e680	32 ca f6 	2 . .
	ld (RAM_F6CC),a		;e683	32 cc f6 	2 . .
	ld a,(RAM_F6CB)		;e686	3a cb f6 	: . .
	or a			;e689	b7 	.
	call nz,sub_ea79h	;e68a	c4 79 ea 	. y .
	ld a,000h		;e68d	3e 00 	> .
	ld (RAM_F6C5),a		;e68f	32 c5 f6 	2 . .
	; Probably reads CCP + BDOS to RAM at 0xD000
	ld hl,CCP		;CCP adress
	ld (RAM_FAE1),hl	;e695	22 e1 fa 	" . .
	ld a,008h		;e698	3e 08 	> .
	ld (RAM_F6C8),a		;e69a	32 c8 f6 	2 . .
	ld hl,00001h		;e69d	21 01 00 	! . .
	ld (RAM_F6C6),hl	;e6a0	22 c6 f6 	" . .
le6a3h:
	call sub_e99ch		;e6a3	cd 9c e9 	. . .
	ld de,(RAM_FAE1)	;e6a6	ed 5b e1 fa 	. [ . .
	ld a,(le981h+1)		;e6aa	3a 82 e9 	: . .
	or a			;e6ad	b7 	.
	jp nz,le700h		;e6ae	c2 00 e7 	. . .
	ld hl,RAM_F6DA		;e6b1	21 da f6 	! . .
	ld bc,00400h		;e6b4	01 00 04 	. . .
le6b7h:
	ldir			;e6b7	ed b0 	. .
	ld (RAM_FAE1),de	;e6b9	ed 53 e1 fa 	. S . .
	ld a,(RAM_F6C8)		;e6bd	3a c8 f6 	: . .
	add a,004h		;e6c0	c6 04 	. .
	ld (RAM_F6C8),a		;e6c2	32 c8 f6 	2 . .
	cp 010h			;e6c5	fe 10 	. .
	jr nz,le6a3h		;e6c7	20 da 	  .
	xor a			;e6c9	af 	.
	ld (RAM_F6C8),a		;e6ca	32 c8 f6 	2 . .
	ld hl,(RAM_F6C6)	;e6cd	2a c6 f6 	* . .
	inc hl			;e6d0	23 	#
	ld (RAM_F6C6),hl	;e6d1	22 c6 f6 	" . .
	ld a,003h		;e6d4	3e 03 	> .
	cp l			;e6d6	bd 	.
	jp nz,le6a3h		;e6d7	c2 a3 e6 	. . .
	ld a,001h		;e6da	3e 01 	> .
	ld (le981h+1),a		;e6dc	32 82 e9 	2 . .
	ld hl,BIOS_STACK		;e6df	21 e3 fb 	! . .
	ld (RAM_FADF),hl		;e6e2	22 df fa 	" . .

	; Exit program: jump to warm boot (C3 E6 03)
	ld a,0c3h
	ld (00000h),a
	ld hl,BIOS_FUNCTABLE+3	; WARM_BOOT
	ld (00001h),hl

	; Jump to BDOS routine: C3 D8 06
	ld (00005h),a		;e6f0	32 05 00 	2 . .
	ld hl,0d806h		;e6f3	21 06 d8 	! . .
	ld (00006h),hl		;e6f6	22 06 00 	" . .

	; User code in high 4 bits of 0x0004
	ld a,(00004h)
	ld c,a
	jp CCP

le700h:
	ld hl,RAM_F8DA		;e700	21 da f8 	! . .
	ld bc,00200h		;e703	01 00 02 	. . .
	xor a			;e706	af 	.
	ld (le981h+1),a		;e707	32 82 e9 	2 . .
	jp le6b7h		;e70a	c3 b7 e6 	. . .
le70dh:
	ld hl,0d007h		;e70d	21 07 d0 	! . .
	ld de,le724h		;e710	11 24 e7 	. $ .
	ld a,(de)			;e713	1a 	.
	ld b,a			;e714	47 	G
le715h:
	ld (hl),a			;e715	77 	w
	inc de			;e716	13 	.
	inc hl			;e717	23 	#
	ld a,(de)			;e718	1a 	.
	djnz le715h		;e719	10 fa 	. .
	ld hl,CCP		;e71b	21 00 d0 	! . .
	ld (0e6feh),hl		;e71e	22 fe e6 	" . .
	jp CCP		;e721	c3 00 d0 	. . .
le724h:
	dec b			;e724	05 	.
	db "AUTO"

sub_e729h:
	ex (sp),hl		;e729	e3 	.
	push bc			;e72a	c5 	.
	ld b,(hl)		;e72b	46 	F
	inc hl			;e72c	23 	#
	ld a,(00003h)		;e72d	3a 03 00 	: . .
	dec b			;e730	05 	.
	jp z,le738h		;e731	ca 38 e7 	. 8 .
le734h:
	rlca			;e734	07 	.
	rlca			;e735	07 	.
	djnz le734h		;e736	10 fc 	. .
le738h:
	and 003h		;e738	e6 03 	. .
	add a,a			;e73a	87 	.
	ld c,a			;e73b	4f 	O
	add hl,bc		;e73c	09 	.
	ld a,(hl)		;e73d	7e 	~
	inc hl			;e73e	23 	#
	ld h,(hl)		;e73f	66 	f
	ld l,a			;e740	6f 	o
	pop bc			;e741	c1 	.
	ex (sp),hl		;e742	e3 	.
	ret			;e743	c9 	.

sub_e744h:
	ld a,01ah		;e744	3e 1a 	> .
	scf			;e746	37 	7
	ret			;e747	c9 	.
	ld a,c			;e748	79 	y
	ret			;e749	c9 	.
	xor a			;e74a	af 	.
	ret			;e74b	c9 	.
	scf			;e74c	37 	7
	sbc a,a			;e74d	9f 	.
	ret			;e74e	c9 	.

WAIT_UART_RX_READY:
	; Wait until RxRDY is empty
	in a,(PORT_UART_STATUS)		;e74f	db 51 	. Q
	and 002h		;e751	e6 02 	. .
	ret z			;e753	c8 	.
	ld a,0ffh		;e754	3e ff 	> .
	ret			;e756	c9 	.

READER:
	call WAIT_UART_RX_READY		;e757	cd 4f e7 	. O .
	jp z,READER		;e75a	ca 57 e7 	. W .
	in a,(PORT_UART_DATA)		;e75d	db 50 	. P
	ret			;e75f	c9 	.

WAIT_UART_TX_READY:
	; Wait until TxRDY is empty
	in a,(PORT_UART_STATUS)		;e760	db 51 	. Q
	and 001h		;e762	e6 01 	. .
	ret z			;e764	c8 	.
	ld a,0ffh		;e765	3e ff 	> .
	ret			;e767	c9 	.

PUNCH:
	call WAIT_UART_TX_READY		;e768	cd 60 e7 	. ` .
	jp z,PUNCH		;e76b	ca 68 e7 	. h .
	ld a,c			;e76e	79 	y
	out (PORT_UART_DATA),a		;e76f	d3 50 	. P
	ret			;e771	c9 	.

HOME:
	ld bc,00000h		;e772	01 00 00 	. . .
	ret			;e775	c9 	.

STRTRK:
	ld (TRACK),bc		;e776	ed 43 db fa 	. C . .
	ret			;e77a	c9 	.

SETSEC:
	ld (SECTOR),bc		;e77b	ed 43 dd fa 	. C . .
	ret			;e77f	c9 	.

SETDMA:
	ld (RAM_FADF),bc		;e780	ed 43 df fa 	. C . .
	ret			;e784	c9 	.

;Select the disc drive in register C (0=A:, 1=B: ...). Called with E=0 or 0FFFFh.
;
;If bit 0 of E is 0, then the disc is logged in as if new; if the format has to
; be determined from the boot sector, for example, this will be done.
;
;If bit 0 if E is 1, then the disc has been logged in before. The disc is not
; accessed; the DPH address (or zero) is returned immediately.
;
;Under CP/M 2.0 and later, SELDSK returns the address of a Disc Parameter Header
;in HL. The exact format of a DPH varies between CP/M versions; note that under
; CP/M 3, the DPH is in memory bank 0 and probably not visible to programs.
; If the disc could not be selected it returns HL=0.

; C = drive number
; E = 0 or 0xFFFF
; Return address of DPH in HL
SELDSK:
	ld hl,0
	ld a,c
	cp 002h
	ret nc			; Stop if drive number >= 2

	ld (DRIVENB),a
	ld d,a
	ld a,e
	rra
	jr c,return_dph	; Bit 0 of E == 1, return DPH and don't read

	ld a,d			; Does nothing? Delay?

	ld a,(DRIVENB)		;e795	3a da fa 	: . .
	ld (RAM_F6C5),a		;e798	32 c5 f6 	2 . .
	ld hl,00000h		;e79b	21 00 00 	! . .
	ld (RAM_F6C6),hl		;e79e	22 c6 f6 	" . .
	ld (RAM_F6C8),hl		;e7a1	22 c8 f6 	" . .
	call READ_SECTOR		;e7a4	cd 1d ea 	. . .
	ld hl,RAM_F6DA		;e7a7	21 da f6 	! . .
	ld a,001h		;e7aa	3e 01 	> .
	cp (hl)			;e7ac	be 	.
	jp z,le7bah		;e7ad	ca ba e7 	. . .

	; Print error and exit
	ld hl,IOERR_ID
	call PRINT
	ld hl,00000h
	ret
le7bah:
	ld a,(DRIVENB)		;e7ba	3a da fa 	: . .
	or a			;e7bd	b7 	.
	ld de,RAM_F547		;e7be	11 47 f5 	. G .
	jp z,le7c7h		;e7c1	ca c7 e7 	. . .
	ld de,RAM_F55B		;e7c4	11 5b f5 	. [ .
le7c7h:
	ld bc,00015h		;e7c7	01 15 00 	. . .
	ldir		;e7ca	ed b0 	. .
return_dph:
	; Return HL = DPHBASE + ((DRIVENB) * 16)
	ld a,(DRIVENB)
	ld hl,DPHBASE
	rlca
	rlca
	rlca
	rlca
	ld e,a
	ld d,000h
	add hl,de
	ret

DPHBASE:
	; Drive 0 DPH
	dw 0 ; No translation table
	dw 0 ; Scratch pad
	dw 0 ; Scratch pad
	dw 0 ; Scratch pad
	dw 0f56fh ; DIRBUF
	dw DPB0 ; DPB address
	dw 0f61ah ; Checksum vector
	dw 0f5efh ; Allocation vector

	; Drive 1 DPH
	dw 0 ; No translation table
	dw 0 ; Scratch pad
	dw 0 ; Scratch pad
	dw 0 ; Scratch pad
	dw 0f56fh ; DIRBUF
	dw DPB1 ; DPB address
	dw 0f685h ; Checksum vector
	dw 0f65ah ; Allocation vector

; C=0 - Write can be deferred
; C=1 - Write must be immediate
; C=2 - Write can be deferred, no pre-read is necessary.
WRITE:
	xor a
	ld (RAM_F6D4),a		;e7fc	32 d4 f6 	2 . .
	ld a,c			;e7ff	79 	y
	ld (RAM_F6D5),a		;e800	32 d5 f6 	2 . .
	cp 002h			;e803	fe 02 	. .
	jr nz,le821h		;e805	20 1a 	  .
	ld a,(DRIVENB)		;e807	3a da fa 	: . .
	ld (RAM_F6CD),a		;e80a	32 cd f6 	2 . .
	ld (RAM_F6CC),a		;e80d	32 cc f6 	2 . .
	ld hl,(TRACK)		;e810	2a db fa 	* . .
	ld (RAM_F6CE),hl		;e813	22 ce f6 	" . .
	ld a,(SECTOR)		;e816	3a dd fa 	: . .
	ld (RAM_F6D0),a		;e819	32 d0 f6 	2 . .
	ld a,008h		;e81c	3e 08 	> .
	ld (RAM_F6CC),a		;e81e	32 cc f6 	2 . .
le821h:
	ld a,(RAM_F6CC)		;e821	3a cc f6 	: . .
	or a			;e824	b7 	.
	jr z,le864h		;e825	28 3d 	( =
	dec a			;e827	3d 	=
	ld (RAM_F6CC),a		;e828	32 cc f6 	2 . .
	ld a,(DRIVENB)		;e82b	3a da fa 	: . .
	ld hl,RAM_F6CD		;e82e	21 cd f6 	! . .
	cp (hl)			;e831	be 	.
	jr nz,le864h		;e832	20 30 	  0
	ld hl,RAM_F6CE		;e834	21 ce f6 	! . .
	call sub_e935h		;e837	cd 35 e9 	. 5 .
	jr nz,le864h		;e83a	20 28 	  (
	ld a,(SECTOR)		;e83c	3a dd fa 	: . .
	ld hl,RAM_F6D0		;e83f	21 d0 f6 	! . .
	cp (hl)			;e842	be 	.
	jr nz,le864h		;e843	20 1f 	  .
	inc (hl)			;e845	34 	4
	ld a,(DRIVENB)		;e846	3a da fa 	: . .
	or a			;e849	b7 	.
	ld a,(DPB0)		;e84a	3a 4a f5 	: J .
	jr z,le852h		;e84d	28 03 	( .
	ld a,(DPB1)		;e84f	3a 5e f5 	: ^ .
le852h:
	cp (hl)			;e852	be 	.
	jr c,le85eh		;e853	38 09 	8 .
	ld (hl),000h		;e855	36 00 	6 .
	ld hl,(RAM_F6CE)		;e857	2a ce f6 	* . .
	inc hl			;e85a	23 	#
	ld (RAM_F6CE),hl		;e85b	22 ce f6 	" . .
le85eh:
	xor a			;e85e	af 	.
	ld (RAM_F6D3),a		;e85f	32 d3 f6 	2 . .
	jr le87bh		;e862	18 17 	. .
le864h:
	xor a			;e864	af 	.
	ld (RAM_F6CC),a		;e865	32 cc f6 	2 . .
	inc a			;e868	3c 	<
	ld (RAM_F6D3),a		;e869	32 d3 f6 	2 . .
	jr le87bh		;e86c	18 0d 	. .

READ:
	ld a,001h		;e86e	3e 01 	> .
	ld (RAM_F6D4),a		;e870	32 d4 f6 	2 . .
	ld (RAM_F6D3),a		;e873	32 d3 f6 	2 . .
	ld a,002h		;e876	3e 02 	> .
	ld (RAM_F6D5),a		;e878	32 d5 f6 	2 . .
le87bh:
	xor a			;e87b	af 	.
	ld (RAM_F6D2),a		;e87c	32 d2 f6 	2 . .
	ld hl,RAM_F6DA		;e87f	21 da f6 	! . .
	ld (RAM_FAE1),hl		;e882	22 e1 fa 	" . .
	ld a,(DRIVENB)		;e885	3a da fa 	: . .
	or a			;e888	b7 	.
	ld a,(RAM_F547)		;e889	3a 47 f5 	: G .
	jr z,le891h		;e88c	28 03 	( .
	ld a,(RAM_F55B)		;e88e	3a 5b f5 	: [ .
le891h:
	ld b,a			;e891	47 	G
	ld a,(SECTOR)		;e892	3a dd fa 	: . .
	and 0f8h		;e895	e6 f8 	. .
le897h:
	or a			;e897	b7 	.
	rra			;e898	1f 	.
	djnz le897h		;e899	10 fc 	. .
	ld (RAM_F6C9),a		;e89b	32 c9 f6 	2 . .
	ld hl,RAM_F6CA		;e89e	21 ca f6 	! . .
	ld a,(hl)			;e8a1	7e 	~
	ld (hl),001h		;e8a2	36 01 	6 .
	or a			;e8a4	b7 	.
	jr z,le8c8h		;e8a5	28 21 	( !
	ld a,(DRIVENB)		;e8a7	3a da fa 	: . .
	ld hl,RAM_F6C5		;e8aa	21 c5 f6 	! . .
	cp (hl)			;e8ad	be 	.
	jr nz,le8c1h		;e8ae	20 11 	  .
	ld hl,RAM_F6C6		;e8b0	21 c6 f6 	! . .
	call sub_e935h		;e8b3	cd 35 e9 	. 5 .
	jr nz,le8c1h		;e8b6	20 09 	  .
	ld a,(RAM_F6C9)		;e8b8	3a c9 f6 	: . .
	ld hl,RAM_F6C8		;e8bb	21 c8 f6 	! . .
	cp (hl)			;e8be	be 	.
	jr z,le8e5h		;e8bf	28 24 	( $
le8c1h:
	ld a,(RAM_F6CB)		;e8c1	3a cb f6 	: . .
	or a			;e8c4	b7 	.
	call nz,sub_ea79h		;e8c5	c4 79 ea 	. y .
le8c8h:
	ld a,(DRIVENB)		;e8c8	3a da fa 	: . .
	ld (RAM_F6C5),a		;e8cb	32 c5 f6 	2 . .
	ld hl,(TRACK)		;e8ce	2a db fa 	* . .
	ld (RAM_F6C6),hl		;e8d1	22 c6 f6 	" . .
	ld a,(RAM_F6C9)		;e8d4	3a c9 f6 	: . .
	ld (RAM_F6C8),a		;e8d7	32 c8 f6 	2 . .
	ld a,(RAM_F6D3)		;e8da	3a d3 f6 	: . .
	or a			;e8dd	b7 	.
	call nz,sub_e99ch		;e8de	c4 9c e9 	. . .
	xor a			;e8e1	af 	.
	ld (RAM_F6CB),a		;e8e2	32 cb f6 	2 . .
le8e5h:
	ld a,(SECTOR)		;e8e5	3a dd fa 	: . .
	and 007h		;e8e8	e6 07 	. .
	ld l,a			;e8ea	6f 	o
	ld h,000h		;e8eb	26 00 	& .
	add hl,hl			;e8ed	29 	)
	add hl,hl			;e8ee	29 	)
	add hl,hl			;e8ef	29 	)
	add hl,hl			;e8f0	29 	)
	add hl,hl			;e8f1	29 	)
	add hl,hl			;e8f2	29 	)
	add hl,hl			;e8f3	29 	)
	ld de,RAM_F6DA		;e8f4	11 da f6 	. . .
	add hl,de			;e8f7	19 	.
	ld de,(RAM_FADF)		;e8f8	ed 5b df fa 	. [ . .
	ld bc,00080h		;e8fc	01 80 00 	. . .
	ld a,(RAM_F6D4)		;e8ff	3a d4 f6 	: . .
	or a			;e902	b7 	.
	jr nz,le90bh		;e903	20 06 	  .
	ld a,001h		;e905	3e 01 	> .
	ld (RAM_F6CB),a		;e907	32 cb f6 	2 . .
	ex de,hl			;e90a	eb 	.
le90bh:
	ldir		;e90b	ed b0 	. .
	ld a,(RAM_F6D5)		;e90d	3a d5 f6 	: . .
	cp 001h		;e910	fe 01 	. .
	ld a,(RAM_F6D2)		;e912	3a d2 f6 	: . .
	ret nz			;e915	c0 	.
	or a			;e916	b7 	.
	ret nz			;e917	c0 	.
	xor a			;e918	af 	.
	ld (RAM_F6CB),a		;e919	32 cb f6 	2 . .
	call sub_ea79h		;e91c	cd 79 ea 	. y .
	ld a,(RAM_F6D2)		;e91f	3a d2 f6 	: . .
	ret			;e922	c9 	.
	call sub_ed3eh		;e923	cd 3e ed 	. > .
	ld a,0ffh		;e926	3e ff 	> .
	jr z,le92ch		;e928	28 02 	( .
	ld a,000h		;e92a	3e 00 	> .
le92ch:
	or a			;e92c	b7 	.
	ret			;e92d	c9 	.
	call sub_f468h		;e92e	cd 68 f4 	. h .
	ret			;e931	c9 	.

; No sector translation
SECTRAN:
	ld h,b
	ld l,c
	ret

sub_e935h:
	ex de,hl		;e935	eb 	.
	ld hl,TRACK		;e936	21 db fa 	! . .
	ld a,(de)		;e939	1a 	.
	cp (hl)			;e93a	be 	.
	ret nz			;e93b	c0 	.
	inc de			;e93c	13 	.
	inc hl			;e93d	23 	#
	ld a,(de)		;e93e	1a 	.
	cp (hl)			;e93f	be 	.
	ret			;e940	c9 	.

; Display characters at (HL) on console until EOT is reached
PRINT:
	ld a,(hl)
	cp EOT
	ret z
	ld c,a
	call CONOUT
	inc hl
	jr PRINT

IOERR_ID:
	db CR,LF,LF,"I/O error in reading identifier",EOT
IOERR: ; Unused, e96f
	db CR,LF,LF,"I/O error",EOT
CURSOR_ROW:
	nop			;e97c	00 	.
CURSOR_COL:
	nop			;e97d	00 	.
CURSOR_ATTR:
	nop			;CURSOR_ATTR
CURSOR_CHAR:
	nop			;e97f	00 	.
le980h:
	nop			;e980	00 	.
le981h:
	ld bc,02101h		;e981	01 01 21 	. . !
	ld (hl),b			;e984	70 	p
	and 085h		;e985	e6 85 	. .
	ld l,a			;e987	6f 	o
	jr nc,le98bh		;e988	30 01 	0 .
	inc h			;e98a	24 	$
le98bh:
	ld a,(hl)			;e98b	7e 	~
	ld hl,RAM_FFFF		;e98c	21 ff ff 	! . .
	dec a			;e98f	3d 	=
	jr z,le997h		;e990	28 05 	( .
	set 2,(hl)		;e992	cb d6 	. .
	res 3,(hl)		;e994	cb 9e 	. .
	ret			;e996	c9 	.
le997h:
	set 3,(hl)		;e997	cb de 	. .
	res 2,(hl)		;e999	cb 96 	. .
	ret			;e99b	c9 	.

sub_e99ch:
	xor a			;e99c	af 	.
	ld (RAM_F6CC),a		;e99d	32 cc f6 	2 . .
	ld a,(led2ch)		;e9a0	3a 2c ed 	: , .
le9a3h:
	dec a			;e9a3	3d 	=
	ld (led2ch),a		;e9a4	32 2c ed 	2 , .
	ld a,(RAM_F6C8)		;e9a7	3a c8 f6 	: . .
	ld (led2bh),a		;e9aa	32 2b ed 	2 + .
	ld a,088h		;e9ad	3e 88 	> .
	ld (led2ah),a		;e9af	32 2a ed 	2 * .
	ld hl,0ed39h		;e9b2	21 39 ed 	! 9 .
	ld a,0a2h		;e9b5	3e a2 	> .
	ld (hl),a			;e9b7	77 	w
	call sub_le9dch		;e9b8	cd dc e9 	. . .
	cp 0ffh		;e9bb	fe ff 	. .
	jp z,lec52h		;e9bd	ca 52 ec 	. R .
	ld a,00ah		;e9c0	3e 0a 	> .
	ld (led2ch),a		;e9c2	32 2c ed 	2 , .
	ld a,(led2bh)		;e9c5	3a 2b ed 	: + .
	ld (RAM_F6C8),a		;e9c8	32 c8 f6 	2 . .
	ld a,(RAM_F6C5)		;e9cb	3a c5 f6 	: . .
le9ceh:
	ld (led29h),a		;e9ce	32 29 ed 	2 ) .
	ld a,004h		;e9d1	3e 04 	> .
	ld (led24h),a		;e9d3	32 24 ed 	2 $ .
	ld a,000h		;e9d6	3e 00 	> .
	ld (RAM_F6D2),a		;e9d8	32 d2 f6 	2 . .
	ret			;e9db	c9 	.

sub_le9dch:
	call sub_ec3fh		;e9dc	cd 3f ec 	. ? .
	ld a,(led29h)		;e9df	3a 29 ed 	: ) .
	ld c,a			;e9e2	4f 	O
	ld a,(RAM_F6C5)		;e9e3	3a c5 f6 	: . .
	cp c			;e9e6	b9 	.
	jr nz,le9f3h		;e9e7	20 0a 	  .
	ld a,(led28h)		;e9e9	3a 28 ed 	: ( .
	ld c,a			;e9ec	4f 	O
	ld a,(RAM_F6C6)		;e9ed	3a c6 f6 	: . .
	cp c			;e9f0	b9 	.
	jr z,le9f9h		;e9f1	28 06 	( .
le9f3h:
	call sub_eabfh		;e9f3	cd bf ea 	. . .
	cp 0ffh		;e9f6	fe ff 	. .
	ret z			;e9f8	c8 	.
le9f9h:
	call sub_ea57h		;e9f9	cd 57 ea 	. W .
	cp 0ffh		;e9fc	fe ff 	. .
	ret z			;e9fe	c8 	.
	ld a,(led25h)		;e9ff	3a 25 ed 	: % .
	dec a			;ea02	3d 	=
	ld (led25h),a		;ea03	32 25 ed 	2 % .
	jp z,lecc0h		;ea06	ca c0 ec 	. . .
	ld a,(RAM_F6C8)		;ea09	3a c8 f6 	: . .
	inc a			;ea0c	3c 	<
	ld (RAM_F6C8),a		;ea0d	32 c8 f6 	2 . .
	ld hl,(led26h)		;ea10	2a 26 ed 	* & .
	ld de,00100h		;ea13	11 00 01 	. . .
	add hl,de			;ea16	19 	.
	ld (led26h),hl		;ea17	22 26 ed 	" & .
	jp le9f9h		;ea1a	c3 f9 e9 	. . .

READ_SECTOR:
	ld a,088h		;ea1d	3e 88 	> .
	ld (led2ah),a		;ea1f	32 2a ed 	2 * .
	ld hl,0ed39h		;ea22	21 39 ed 	! 9 .
	ld a,0a2h		;ea25	3e a2 	> .
	ld (hl),a			;ea27	77 	w
	call sub_ec3fh		;ea28	cd 3f ec 	. ? .
	call sub_eabfh		;ea2b	cd bf ea 	. . .
	cp 0ffh		;ea2e	fe ff 	. .
	jp z,lec52h		;ea30	ca 52 ec 	. R .
	call sub_ea57h		;ea33	cd 57 ea 	. W .
	cp 0ffh		;ea36	fe ff 	. .
	jp z,lec52h		;ea38	ca 52 ec 	. R .
	ld a,00ah		;ea3b	3e 0a 	> .
	ld (led2ch),a		;ea3d	32 2c ed 	2 , .
	ld a,(led2bh)		;ea40	3a 2b ed 	: + .
	ld (RAM_F6C8),a		;ea43	32 c8 f6 	2 . .
	ld a,(RAM_F6C5)		;ea46	3a c5 f6 	: . .
	ld (led29h),a		;ea49	32 29 ed 	2 ) .
	ld a,004h		;ea4c	3e 04 	> .
	ld (led24h),a		;ea4e	32 24 ed 	2 $ .
	ld a,000h		;ea51	3e 00 	> .
	ld (RAM_F6D2),a		;ea53	32 d2 f6 	2 . .
	ret			;ea56	c9 	.

sub_ea57h:
	call sub_ec14h		;ea57	cd 14 ec 	. . .
	cp 0ffh		;ea5a	fe ff 	. .
	ret z			;ea5c	c8 	.
	ld a,(RAM_FBE9)		;ea5d	3a e9 fb 	: . .
	ld d,a			;ea60	57 	W
	ld a,(led2ah)		;ea61	3a 2a ed 	: * .
	or d			;ea64	b2 	.
	call FLOPPY_CMD		;ea65	cd c7 eb 	. . .
lea68h:
	in a,(010h)		;ea68	db 10 	. .
	bit 0,a			;ea6a	cb 47 	. G
	jr nz,lea68h		;ea6c	20 fa 	  .
	call RESTORE_NMI_HANDLER		;ea6e	cd f9 eb 	. . .
	and 03ch		;ea71	e6 3c 	. <
	ret z			;ea73	c8 	.
	ld a,004h		;ea74	3e 04 	> .
	jp lec4ch		;ea76	c3 4c ec 	. L .

sub_ea79h:
	ld a,(led2ch)		;ea79	3a 2c ed 	: , .
lea7ch:
	dec a			;ea7c	3d 	=
	ld (led2ch),a		;ea7d	32 2c ed 	2 , .
	ld a,(RAM_F6C8)		;ea80	3a c8 f6 	: . .
	ld (led2bh),a		;ea83	32 2b ed 	2 + .
	ld a,0a8h		;ea86	3e a8 	> .
	ld (led2ah),a		;ea88	32 2a ed 	2 * .
	ld hl,0ed39h		;ea8b	21 39 ed 	! 9 .
	ld a,0a3h		;ea8e	3e a3 	> .
	ld (hl),a		;ea90	77 	w
	call sub_le9dch		;ea91	cd dc e9 	. . .
	cp 0ffh			;ea94	fe ff 	. .
	jp z,lec52h		;ea96	ca 52 ec 	. R .
	ld a,(led2bh)		;ea99	3a 2b ed 	: + .
	ld (RAM_F6C8),a		;ea9c	32 c8 f6 	2 . .
	ld a,00ah		;ea9f	3e 0a 	> .
	ld (led2ch),a		;eaa1	32 2c ed 	2 , .
	ld a,(RAM_F6C5)		;eaa4	3a c5 f6 	: . .
	ld (led29h),a		;eaa7	32 29 ed 	2 ) .
	ld a,004h		;eaaa	3e 04 	> .
	ld (led24h),a		;eaac	32 24 ed 	2 $ .
	ld a,000h		;eaaf	3e 00 	> .
	ld (RAM_F6D2),a		;eab1	32 d2 f6 	2 . .
	ret			;eab4	c9 	.

sub_eab5h:
	di			;eab5	f3 	.
	exx			;eab6	d9 	.
	ld c,013h		;eab7	0e 13 	. .
	ld hl,BIOS_STACK		;eab9	21 e3 fb 	! . .
	exx			;eabc	d9 	.
	ei			;eabd	fb 	.
	ret			;eabe	c9 	.

sub_eabfh:
	ld a,(RAM_F6C6)		;eabf	3a c6 f6 	: . .
	ld (led28h),a		;eac2	32 28 ed 	2 ( .
	ld hl,0fffdh		;eac5	21 fd ff 	! . .
	bit 1,(hl)		;eac8	cb 4e 	. N
	jp z,lead6h		;eaca	ca d6 ea 	. . .
	or a			;eacd	b7 	.
	rra			;eace	1f 	.
	ld b,a			;eacf	47 	G
	ld hl,00002h		;ead0	21 02 00 	! . .
	jp c,lead9h		;ead3	da d9 ea 	. . .
lead6h:
	ld hl,00000h		;ead6	21 00 00 	! . .
lead9h:
	ld (RAM_FBE9),hl		;ead9	22 e9 fb 	" . .
	ld hl,0ffffh		;eadc	21 ff ff 	! . .
	push hl			;eadf	e5 	.
	ld hl,0fffdh		;eae0	21 fd ff 	! . .
	bit 2,(hl)		;eae3	cb 56 	. V
	pop hl			;eae5	e1 	.
	jr z,leaech		;eae6	28 04 	( .
	cp 02bh		;eae8	fe 2b 	. +
	jr leaeeh		;eaea	18 02 	. .
leaech:
	cp 016h		;eaec	fe 16 	. .
leaeeh:
	jp c,leaf6h		;eaee	da f6 ea 	. . .
	set 7,(hl)		;eaf1	cb fe 	. .
	jp leaf8h		;eaf3	c3 f8 ea 	. . .
leaf6h:
	res 7,(hl)		;eaf6	cb be 	. .
leaf8h:
	ld a,(hl)			;eaf8	7e 	~
	out (PORT_SYS_CTRL),a		;eaf9	d3 20 	.
	call sub_ebb1h		;eafb	cd b1 eb 	. . .
	ld a,0d0h		;eafe	3e d0 	> .
	call FLOPPY_CMD		;eb00	cd c7 eb 	. . .
	in a,(010h)		;eb03	db 10 	. .
	bit 7,a		;eb05	cb 7f 	. 
	ld a,002h		;eb07	3e 02 	> .
	jp nz,lec4ch		;eb09	c2 4c ec 	. L .
	in a,(010h)		;eb0c	db 10 	. .
	bit 0,a		;eb0e	cb 47 	. G
	ld a,002h		;eb10	3e 02 	> .
	jp nz,lec4ch		;eb12	c2 4c ec 	. L .
	ld c,003h		;eb15	0e 03 	. .
leb17h:
	ld hl,BIOS_STACK		;eb17	21 e3 fb 	! . .
	call sub_eab5h		;eb1a	cd b5 ea 	. . .
	call SET_NMI_HANDLER		;eb1d	cd cf eb 	. . .
	ld a,0c0h		;eb20	3e c0 	> .
	call FLOPPY_CMD		;eb22	cd c7 eb 	. . .
leb25h:
	in a,(010h)		;eb25	db 10 	. .
	bit 0,a		;eb27	cb 47 	. G
	jp nz,leb25h		;eb29	c2 25 eb 	. % .
	call RESTORE_NMI_HANDLER		;eb2c	cd f9 eb 	. . .
	and 018h		;eb2f	e6 18 	. .
	jr z,leb5fh		;eb31	28 2c 	( ,
	dec c			;eb33	0d 	.
	ld a,c			;eb34	79 	y
	cp 002h		;eb35	fe 02 	. .
	jp z,leb48h		;eb37	ca 48 eb 	. H .
	call sub_eb4eh		;eb3a	cd 4e eb 	. N .
	ld a,c			;eb3d	79 	y
	cp 000h		;eb3e	fe 00 	. .
	jp nz,leb17h		;eb40	c2 17 eb 	. . .
	ld a,001h		;eb43	3e 01 	> .
	jp lec4ch		;eb45	c3 4c ec 	. L .
leb48h:
	call sub_eb92h		;eb48	cd 92 eb 	. . .
	jp leb17h		;eb4b	c3 17 eb 	. . .
sub_eb4eh:
	ld a,0d0h		;eb4e	3e d0 	> .
	call FLOPPY_CMD		;eb50	cd c7 eb 	. . .
	ld a,05ch		;eb53	3e 5c 	> \
	call FLOPPY_CMD		;eb55	cd c7 eb 	. . .
leb58h:
	in a,(010h)		;eb58	db 10 	. .
	bit 0,a		;eb5a	cb 47 	. G
	jr nz,leb58h		;eb5c	20 fa 	  .
	ret			;eb5e	c9 	.
leb5fh:
	in a,(PORT_FDC_SECTOR)		;eb5f	db 12 	. .
	out (PORT_FDC_TRACK),a		;eb61	d3 11 	. .
leb63h:
	ld a,b			;eb63	78 	x
	out (013h),a		;eb64	d3 13 	. .
	ld a,01ch		;eb66	3e 1c 	> .
	call FLOPPY_CMD		;eb68	cd c7 eb 	. . .
leb6bh:
	in a,(010h)		;eb6b	db 10 	. .
	bit 0,a		;eb6d	cb 47 	. G
	jr nz,leb6bh		;eb6f	20 fa 	  .
	and 018h		;eb71	e6 18 	. .
	jp nz,leb7eh		;eb73	c2 7e eb 	. ~ .
	in a,(010h)		;eb76	db 10 	. .
	bit 2,a		;eb78	cb 57 	. W
	ret z			;eb7a	c8 	.
	ld a,b			;eb7b	78 	x
	or a			;eb7c	b7 	.
	ret z			;eb7d	c8 	.
leb7eh:
	call sub_eb92h		;eb7e	cd 92 eb 	. . .
	cp 0ffh		;eb81	fe ff 	. .
	ret z			;eb83	c8 	.
	ld a,(led24h)		;eb84	3a 24 ed 	: $ .
	dec a			;eb87	3d 	=
	ld (led24h),a		;eb88	32 24 ed 	2 $ .
	jr nz,leb63h		;eb8b	20 d6 	  .
	ld a,001h		;eb8d	3e 01 	> .
	jp lec4ch		;eb8f	c3 4c ec 	. L .
sub_eb92h:
	ld a,000h		;eb92	3e 00 	> .
	ld (led28h),a		;eb94	32 28 ed 	2 ( .
	ld a,FDC_CMD_FORCE_INT
	call FLOPPY_CMD
	ld a,FDC_CMD_RESTOREFAST
	call FLOPPY_CMD

;Wait until busy flag is cleared
_wait_busy_clear:
	in a,(PORT_FDC_CMD)
	bit 0,a
	jr nz,_wait_busy_clear

	bit 2,a		;eba7	cb 57 	. W
	ld a,001h		;eba9	3e 01 	> .
	jp z,lec4ch		;ebab	ca 4c ec 	. L .
	ld a,000h		;ebae	3e 00 	> .
	ret			;ebb0	c9 	.

sub_ebb1h:
	ld a,006h		;ebb1	3e 06 	> .
	out (060h),a		;ebb3	d3 60 	. `
	in a,(070h)		;ebb5	db 70 	. p
	and 002h		;ebb7	e6 02 	. .
	ret z			;ebb9	c8 	.
	in a,(010h)		;ebba	db 10 	. .
	ld de,00c00h		;ebbc	11 00 0c 	. . .

; delay, DE = delay time
_delay:
	ex (sp),hl			;ebbf	e3 	.
	ex (sp),hl			;ebc0	e3 	.
	dec de			;ebc1	1b 	.
	ld a,e			;ebc2	7b 	{
	or d			;ebc3	b2 	.
	jr nz,_delay		;ebc4	20 f9 	  .
	ret			;ebc6	c9 	.

FLOPPY_CMD:
	out (PORT_FDC_CMD),a
	ld a,060h ; Wait for a bit
_loop:
	dec a
	jr nz,_loop
	ret

SET_NMI_HANDLER:
	push hl
	push bc
	push de

	; Backup previous NMI handler to 0xed2e
	ld hl,(00066h)
	ld (NMI_BACKUP),hl
	ld hl,(00068h)
	ld (NMI_BACKUP+2),hl
	ld hl,(0006ah)
	ld (NMI_BACKUP+4),hl
	ld hl,(0006ch)
	ld (NMI_BACKUP+6),hl

	; Copy NMI handler routine to 0x66
	ld hl,NMI_HANDLER
	ld de,00066h
	ld bc,00008h
	ldir

	pop de
	pop bc
	pop hl
	ret

RESTORE_NMI_HANDLER:
	push hl
	ld hl,(NMI_BACKUP)
	ld (00066h),hl
	ld hl,(NMI_BACKUP+2)
	ld (00068h),hl
	ld hl,(NMI_BACKUP+4)
	ld (0006ah),hl
	ld hl,(NMI_BACKUP+6)
	ld (0006ch),hl
	pop hl
	ret

sub_ec14h:
	ld a,(RAM_F6C8)		;ec14	3a c8 f6 	: . .
	inc a			;ec17	3c 	<
	out (PORT_FDC_SECTOR),a		;ec18	d3 12 	. .
	ld hl,(led26h)		;ec1a	2a 26 ed 	* & .
	di			;ec1d	f3 	.
	exx			;ec1e	d9 	.
	ld c,013h		;ec1f	0e 13 	. .
	ld hl,(led26h)		;ec21	2a 26 ed 	* & .
	exx			;ec24	d9 	.
	ei			;ec25	fb 	.
	call SET_NMI_HANDLER		;ec26	cd cf eb 	. . .
	ld a,(led2ah)		;ec29	3a 2a ed 	: * .
	cp 088h		;ec2c	fe 88 	. .
	jr z,lec3ch		;ec2e	28 0c 	( .
	in a,(010h)		;ec30	db 10 	. .
	bit 6,a		;ec32	cb 77 	. w
	jp z,lec3ch		;ec34	ca 3c ec 	. < .
	ld a,003h		;ec37	3e 03 	> .
	jp lec4ch		;ec39	c3 4c ec 	. L .
lec3ch:
	ld a,000h		;ec3c	3e 00 	> .
	ret			;ec3e	c9 	.

sub_ec3fh:
	ld hl,RAM_F6DA		;ec3f	21 da f6 	! . .
	ld (led26h),hl		;ec42	22 26 ed 	" & .
	ld a,(RAM_F6C5)		;ec45	3a c5 f6 	: . .
	call le981h+2		;ec48	cd 83 e9 	. . .
	ret			;ec4b	c9 	.
lec4ch:
	ld (led2dh),a		;ec4c	32 2d ed 	2 - .
	ld a,0ffh		;ec4f	3e ff 	> .
	ret			;ec51	c9 	.
lec52h:
	ld a,(led2bh)		;ec52	3a 2b ed 	: + .
	ld (RAM_F6C8),a		;ec55	32 c8 f6 	2 . .
	ld a,004h		;ec58	3e 04 	> .
	ld (led25h),a		;ec5a	32 25 ed 	2 % .
	ld (led24h),a		;ec5d	32 24 ed 	2 $ .
	ld a,000h		;ec60	3e 00 	> .
	ld (led29h),a		;ec62	32 29 ed 	2 ) .
	ld a,(led2dh)		;ec65	3a 2d ed 	: - .
	cp 003h		;ec68	fe 03 	. .
	jr z,lec84h		;ec6a	28 18 	( .
	cp 001h		;ec6c	fe 01 	. .
	jr z,lec84h		;ec6e	28 14 	( .
	ld a,(led2ch)		;ec70	3a 2c ed 	: , .
	or a			;ec73	b7 	.
	jr z,lec84h		;ec74	28 0e 	( .
	ld a,(led2ah)		;ec76	3a 2a ed 	: * .
	cp 088h		;ec79	fe 88 	. .
	ld a,(led2ch)		;ec7b	3a 2c ed 	: , .
	jp z,le9a3h		;ec7e	ca a3 e9 	. . .
	jp lea7ch		;ec81	c3 7c ea 	. | .
lec84h:
	ld a,(led2dh)		;ec84	3a 2d ed 	: - .
	ld hl,ERRTRACK		;ec87	21 cb ec 	! . .
	cp 001h		;ec8a	fe 01 	. .
	jp z,lecach		;ec8c	ca ac ec 	. . .
	ld hl,DRNOTREADY		;ec8f	21 da ec 	! . .
	cp 002h		;ec92	fe 02 	. .
	jp z,lecach		;ec94	ca ac ec 	. . .
	ld hl,lecebh		;ec97	21 eb ec 	! . .
	cp 003h		;ec9a	fe 03 	. .
	jp z,lecach		;ec9c	ca ac ec 	. . .
	ld a,(led2ah)		;ec9f	3a 2a ed 	: * .
	cp 088h		;eca2	fe 88 	. .
	ld hl,led01h		;eca4	21 01 ed 	! . .
	jr z,lecach		;eca7	28 03 	( .
	ld hl,led12h		;eca9	21 12 ed 	! . .
lecach:
	call PRINT		;ecac	cd 41 e9 	. A .
	ld a,(RAM_F6C5)		;ecaf	3a c5 f6 	: . .
	ld (led29h),a		;ecb2	32 29 ed 	2 ) .
	ld a,00ah		;ecb5	3e 0a 	> .
	ld (led2ch),a		;ecb7	32 2c ed 	2 , .
	ld a,001h		;ecba	3e 01 	> .
	ld (RAM_F6D2),a		;ecbc	32 d2 f6 	2 . .
	ret			;ecbf	c9 	.
lecc0h:
	ld a,004h		;ecc0	3e 04 	> .
	ld (led25h),a		;ecc2	32 25 ed 	2 % .
	ld a,000h		;ecc5	3e 00 	> .
	ld (RAM_F6D2),a		;ecc7	32 d2 f6 	2 . .
	ret			;ecca	c9 	.
ERRTRACK:
	db CR,LF,"Piste erreur",EOT
DRNOTREADY:
	db CR,LF,"Drive non pret",EOT
lecebh:
	db CR,LF,"Protection ecriture",EOT
led01h:
	db CR,LF,"Erreur lecture",EOT
led12h:
	db CR,LF,"Erreur ecriture",EOT
led24h:
	inc b			;ed24	04 	.
led25h:
	inc b			;ed25	04 	.
led26h:
	nop			;ed26	00 	.
	nop			;ed27	00 	.
led28h:
	nop			;ed28	00 	.
led29h:
	nop			;ed29	00 	.
led2ah:
	nop			;ed2a	00 	.
led2bh:
	nop			;ed2b	00 	.
led2ch:
	ld a,(bc)			;ed2c	0a 	.
led2dh:
	nop			;ed2d	00 	.
	nop			;ed2e	00 	.
	nop			;ed2f	00 	.
	nop			;ed30	00 	.
	nop			;ed31	00 	.
	nop			;ed32	00 	.
	nop			;ed33	00 	.
	nop			;ed34	00 	.
	nop			;ed35	00 	.

; NMI handler
NMI_HANDLER:
	ex af,af'		;ed36	08 	.
	exx			;ed37	d9 	.
	ini			;ed38	ed a2 	. .
	exx			;ed3a	d9 	.
	ex af,af'		;ed3b	08 	.
	retn			;ed3c	ed 45 	. E

sub_ed3eh:
	ld a,007h		;ed3e	3e 07 	> .
	out (060h),a		;ed40	d3 60 	. `
	in a,(070h)		;ed42	db 70 	. p
	and 001h		;ed44	e6 01 	. .
	ld a,0ffh		;ed46	3e ff 	> .
	jr z,led4bh		;ed48	28 01 	( .
	inc a			;ed4a	3c 	<
led4bh:
	or a			;ed4b	b7 	.
	ret			;ed4c	c9 	.
led4dh:
	ld a,007h		;ed4d	3e 07 	> .
	out (060h),a		;ed4f	d3 60 	. `
led51h:
	in a,(070h)		;ed51	db 70 	. p
	bit 1,a		;ed53	cb 4f 	. O
	jp z,lede6h		;ed55	ca e6 ed 	. . .
	call sub_ed62h		;ed58	cd 62 ed 	. b .
led5bh:
	ld (lf371h),a		;ed5b	32 71 f3 	2 q .
led5eh:
	ld (lf372h),a		;ed5e	32 72 f3 	2 r .
	ret			;ed61	c9 	.

sub_ed62h:
	in a,(070h)		;ed62	db 70 	. p
	bit 0,a		;ed64	cb 47 	. G
	jr z,sub_ed62h		;ed66	28 fa 	( .
	in a,(PORT_KBD_DATA)
	ld c,a			;ed6a	4f 	O
	ld hl,lf38ah		;ed6b	21 8a f3 	! . .
led6eh:
	cp (hl)			;ed6e	be 	.
	inc hl			;ed6f	23 	#
	jr z,led7ah		;ed70	28 08 	( .
	inc hl			;ed72	23 	#
	ld a,(hl)			;ed73	7e 	~
	and a			;ed74	a7 	.
	ld a,c			;ed75	79 	y
	jr nz,led6eh		;ed76	20 f6 	  .
	jr led7ch		;ed78	18 02 	. .
led7ah:
	ld a,(hl)			;ed7a	7e 	~
	ld c,a			;ed7b	4f 	O
led7ch:
	cp 000h		;ed7c	fe 00 	. .
	jp z,ledd5h		;ed7e	ca d5 ed 	. . .
led81h:
	cp 0a1h		;ed81	fe a1 	. .
	jr z,ledcdh		;ed83	28 48 	( H
	cp 0a0h		;ed85	fe a0 	. .
	jr z,ledd1h		;ed87	28 48 	( H
	ld a,(RAM_FFFB)		;ed89	3a fb ff 	: . .
	or a			;ed8c	b7 	.
	jr nz,led9ch		;ed8d	20 0d 	  .
	ld a,c			;ed8f	79 	y
	cp 082h		;ed90	fe 82 	. .
	jr z,ledc9h		;ed92	28 35 	( 5
	bit 7,a		;ed94	cb 7f 	. 
	ret z			;ed96	c8 	.
led97h:
	inc sp			;ed97	33 	3
	inc sp			;ed98	33 	3
	jp led4dh		;ed99	c3 4d ed 	. M .
led9ch:
	ld a,c			;ed9c	79 	y
	cp 090h		;ed9d	fe 90 	. .
	jr z,led97h		;ed9f	28 f6 	( .
	cp 0a4h		;eda1	fe a4 	. .
	jr nz,leda9h		;eda3	20 04 	  .
	ld a,05eh		;eda5	3e 5e 	> ^
	ld c,a			;eda7	4f 	O
	ret			;eda8	c9 	.
leda9h:
	cp 08eh		;eda9	fe 8e 	. .
	jr nz,ledb1h		;edab	20 04 	  .
	ld a,060h		;edad	3e 60 	> `
	ld c,a			;edaf	4f 	O
	ret			;edb0	c9 	.
ledb1h:
	cp 082h		;edb1	fe 82 	. .
	jr nz,ledb9h		;edb3	20 04 	  .
	ld a,05ch		;edb5	3e 5c 	> \
	ld c,a			;edb7	4f 	O
	ret			;edb8	c9 	.
ledb9h:
	cp 0a5h		;edb9	fe a5 	. .
	jr z,ledc4h		;edbb	28 07 	( .
	cp 0a6h		;edbd	fe a6 	. .
	jr z,ledc4h		;edbf	28 03 	( .
	and 07fh		;edc1	e6 7f 	. 
	ret			;edc3	c9 	.
ledc4h:
	ld (lf375h),a		;edc4	32 75 f3 	2 u .
	jr led97h		;edc7	18 ce 	. .
ledc9h:
	ld a,003h		;edc9	3e 03 	> .
	ld c,a			;edcb	4f 	O
	ret			;edcc	c9 	.
ledcdh:
	ld c,008h		;edcd	0e 08 	. .
	ld a,c			;edcf	79 	y
	ret			;edd0	c9 	.
ledd1h:
	ld c,020h		;edd1	0e 20 	.
	ld a,c			;edd3	79 	y
	ret			;edd4	c9 	.
ledd5h:
	ld a,(RAM_FFFB)		;edd5	3a fb ff 	: . .
	cp 000h		;edd8	fe 00 	. .
	ld a,0ffh		;edda	3e ff 	> .
	jr z,lede0h		;eddc	28 02 	( .
	ld a,000h		;edde	3e 00 	> .
lede0h:
	ld (RAM_FFFB),a		;ede0	32 fb ff 	2 . .
	jp led97h		;ede3	c3 97 ed 	. . .
lede6h:
	in a,(070h)		;ede6	db 70 	. p
	bit 0,a		;ede8	cb 47 	. G
	jp nz,lee01h		;edea	c2 01 ee 	. . .
	push bc			;eded	c5 	.
	ld bc,04000h		;edee	01 00 40 	. . @
ledf1h:
	dec bc			;edf1	0b 	.
	ld a,b			;edf2	78 	x
	or c			;edf3	b1 	.
	jr nz,ledf1h		;edf4	20 fb 	  .
	pop bc			;edf6	c1 	.
	jp ledfdh		;edf7	c3 fd ed 	. . .
	ld (lf372h),a		;edfa	32 72 f3 	2 r .
ledfdh:
	ld a,(lf372h)		;edfd	3a 72 f3 	: r .
	ret			;ee00	c9 	.
lee01h:
	call sub_ed62h		;ee01	cd 62 ed 	. b .
	push bc			;ee04	c5 	.
	ld b,a			;ee05	47 	G
	ld a,(lf371h)		;ee06	3a 71 f3 	: q .
	cp b			;ee09	b8 	.
	ld a,b			;ee0a	78 	x
	pop bc			;ee0b	c1 	.
	jp nz,led5bh		;ee0c	c2 5b ed 	. [ .
	jp ledfdh		;ee0f	c3 fd ed 	. . .
sub_ee12h:
	ld a,019h		;ee12	3e 19 	> .
	ld (lf362h),a		;ee14	32 62 f3 	2 b .
	xor a			;ee17	af 	.
	ld (lf363h),a		;ee18	32 63 f3 	2 c .
	ld a,(lf367h)		;ee1b	3a 67 f3 	: g .
	ld (lf365h),a		;ee1e	32 65 f3 	2 e .
	ld a,02eh		;ee21	3e 2e 	> .
	ld (lf364h),a		;ee23	32 64 f3 	2 d .
	call sub_f115h		;ee26	cd 15 f1 	. . .
	ld a,(lf374h)		;ee29	3a 74 f3 	: t .
	cp 028h		;ee2c	fe 28 	. (
	ld a,080h		;ee2e	3e 80 	> .
	jr z,lee34h		;ee30	28 02 	( .
	ld a,001h		;ee32	3e 01 	> .
lee34h:
	ld (lf363h),a		;ee34	32 63 f3 	2 c .
	call sub_f115h		;ee37	cd 15 f1 	. . .
	xor a			;ee3a	af 	.
lee3bh:
	ld (lf362h),a		;ee3b	32 62 f3 	2 b .
	xor a			;ee3e	af 	.
	ld (lf363h),a		;ee3f	32 63 f3 	2 c .
	ld a,020h		;ee42	3e 20 	>
	ld (lf364h),a		;ee44	32 64 f3 	2 d .
	ld a,00eh		;ee47	3e 0e 	> .
	ld (lf365h),a		;ee49	32 65 f3 	2 e .
	call sub_f353h		;ee4c	cd 53 f3 	. S .
	ld a,(lf362h)		;ee4f	3a 62 f3 	: b .
	inc a			;ee52	3c 	<
	cp 019h		;ee53	fe 19 	. .
	jp nz,lee3bh		;ee55	c2 3b ee 	. ; .
	xor a			;ee58	af 	.
	ld (lf363h),a		;ee59	32 63 f3 	2 c .
	ld (lf366h),a		;ee5c	32 66 f3 	2 f .
	out (PORT_SCROLL),a		;ee5f	d3 03 	. .
	call sub_f2d6h		;ee61	cd d6 f2 	. . .
	ret			;ee64	c9 	.
lee65h:
	call sub_ee12h		;ee65	cd 12 ee 	. . .
	call sub_f2d6h		;ee68	cd d6 f2 	. . .
	xor a			;ee6b	af 	.
	ld (lf362h),a		;ee6c	32 62 f3 	2 b .
	ld (lf363h),a		;ee6f	32 63 f3 	2 c .
	jp lf244h		;ee72	c3 44 f2 	. D .
lee75h:
	ld a,(lf367h+2)		;ee75	3a 69 f3 	: i .
	and a			;ee78	a7 	.
	jp nz,lefebh		;ee79	c2 eb ef 	. . .
	ld a,(lf36ah)		;ee7c	3a 6a f3 	: j .
	or a			;ee7f	b7 	.
	jp nz,lf01eh		;ee80	c2 1e f0 	. . .
	ld a,c			;ee83	79 	y
	cp 066h		;ee84	fe 66 	. f
	jp z,lf016h		;ee86	ca 16 f0 	. . .
	cp 063h		;ee89	fe 63 	. c
	jp z,lefc7h		;ee8b	ca c7 ef 	. . .
	cp 062h		;ee8e	fe 62 	. b
	jp z,lefcfh		;ee90	ca cf ef 	. . .
	cp 061h		;ee93	fe 61 	. a
	jp z,lefd7h		;ee95	ca d7 ef 	. . .
	cp 070h		;ee98	fe 70 	. p
	jp z,lefe1h		;ee9a	ca e1 ef 	. . .
	cp 04bh		;ee9d	fe 4b 	. K
	jp z,lef76h		;ee9f	ca 76 ef 	. v .
	cp 04ah		;eea2	fe 4a 	. J
	jp z,lef87h		;eea4	ca 87 ef 	. . .
	cp 04dh		;eea7	fe 4d 	. M
	jp z,lef2eh		;eea9	ca 2e ef 	. . .
	cp 04ch		;eeac	fe 4c 	. L
	jp z,leec6h		;eeae	ca c6 ee 	. . .
	cp 01bh		;eeb1	fe 1b 	. .
	jp nz,leebch		;eeb3	c2 bc ee 	. . .
	ld (lf367h+2),a		;eeb6	32 69 f3 	2 i .
	jp lf292h		;eeb9	c3 92 f2 	. . .
leebch:
	xor a			;eebc	af 	.
	ld (lf367h+1),a		;eebd	32 68 f3 	2 h .
	ld (lf367h+2),a		;eec0	32 69 f3 	2 i .
	jp lf292h		;eec3	c3 92 f2 	. . .
leec6h:
	ld hl,(lf362h)		;eec6	2a 62 f3 	* b .
	push hl			;eec9	e5 	.
	call sub_f2d6h		;eeca	cd d6 f2 	. . .
	pop hl			;eecd	e1 	.
	push hl			;eece	e5 	.
	ld a,018h		;eecf	3e 18 	> .
	cp l			;eed1	bd 	.
	jr nz,leee1h		;eed2	20 0d 	  .
leed4h:
	call sub_efaeh		;eed4	cd ae ef 	. . .
	pop hl			;eed7	e1 	.
	ld (lf362h),hl		;eed8	22 62 f3 	" b .
	call sub_f2d6h		;eedb	cd d6 f2 	. . .
	jp leebch		;eede	c3 bc ee 	. . .
leee1h:
	ld e,018h		;eee1	1e 18 	. .
leee3h:
	ld d,000h		;eee3	16 00 	. .
	dec e			;eee5	1d 	.
	ld a,e			;eee6	7b 	{
	cp l			;eee7	bd 	.
	jp z,lef1ah		;eee8	ca 1a ef 	. . .
	push hl			;eeeb	e5 	.
	ld l,e			;eeec	6b 	k
	ld h,d			;eeed	62 	b
	inc e			;eeee	1c 	.
	call sub_eef6h		;eeef	cd f6 ee 	. . .
	dec e			;eef2	1d 	.
	pop hl			;eef3	e1 	.
	jr leee3h		;eef4	18 ed 	. .
sub_eef6h:
	push hl			;eef6	e5 	.
	push de			;eef7	d5 	.
	ld (lf362h),hl		;eef8	22 62 f3 	" b .
	call sub_f157h		;eefb	cd 57 f1 	. W .
	ld a,c			;eefe	79 	y
	ld (lf364h),a		;eeff	32 64 f3 	2 d .
	ld a,e			;ef02	7b 	{
	ld (lf365h),a		;ef03	32 65 f3 	2 e .
	pop de			;ef06	d1 	.
	push de			;ef07	d5 	.
	ld (lf362h),de		;ef08	ed 53 62 f3 	. S b .
	call sub_f115h		;ef0c	cd 15 f1 	. . .
	pop de			;ef0f	d1 	.
	pop hl			;ef10	e1 	.
	inc d			;ef11	14 	.
	inc h			;ef12	24 	$
	ld a,(lf374h)		;ef13	3a 74 f3 	: t .
	cp h			;ef16	bc 	.
	jr nz,sub_eef6h		;ef17	20 dd 	  .
	ret			;ef19	c9 	.
lef1ah:
	pop hl			;ef1a	e1 	.
	push hl			;ef1b	e5 	.
	ld d,000h		;ef1c	16 00 	. .
	ld e,l			;ef1e	5d 	]
	inc e			;ef1f	1c 	.
	call sub_eef6h		;ef20	cd f6 ee 	. . .
	call sub_efaeh		;ef23	cd ae ef 	. . .
	pop hl			;ef26	e1 	.
	ld (lf362h),hl		;ef27	22 62 f3 	" b .
	push hl			;ef2a	e5 	.
	jp leed4h		;ef2b	c3 d4 ee 	. . .
lef2eh:
	ld hl,(lf362h)		;ef2e	2a 62 f3 	* b .
	ld h,000h		;ef31	26 00 	& .
	push hl			;ef33	e5 	.
	ld hl,lf362h		;ef34	21 62 f3 	! b .
lef37h:
	ld a,000h		;ef37	3e 00 	> .
	ld (lf363h),a		;ef39	32 63 f3 	2 c .
	ld a,018h		;ef3c	3e 18 	> .
	cp (hl)			;ef3e	be 	.
	jp nz,lef4fh		;ef3f	c2 4f ef 	. O .
	call sub_efaeh		;ef42	cd ae ef 	. . .
	pop hl			;ef45	e1 	.
	ld (lf362h),hl		;ef46	22 62 f3 	" b .
	call sub_f2d6h		;ef49	cd d6 f2 	. . .
	jp leebch		;ef4c	c3 bc ee 	. . .
lef4fh:
	ld hl,lf362h		;ef4f	21 62 f3 	! b .
	push hl			;ef52	e5 	.
	inc (hl)			;ef53	34 	4
	call sub_f157h		;ef54	cd 57 f1 	. W .
	ld a,c			;ef57	79 	y
	ld (lf364h),a		;ef58	32 64 f3 	2 d .
	ld a,e			;ef5b	7b 	{
	ld (lf365h),a		;ef5c	32 65 f3 	2 e .
	pop hl			;ef5f	e1 	.
	dec (hl)			;ef60	35 	5
	call sub_f115h		;ef61	cd 15 f1 	. . .
	ld a,(lf363h)		;ef64	3a 63 f3 	: c .
	inc a			;ef67	3c 	<
	ld (lf363h),a		;ef68	32 63 f3 	2 c .
	cp 050h		;ef6b	fe 50 	. P
	jr nz,lef4fh		;ef6d	20 e0 	  .
	ld hl,lf362h		;ef6f	21 62 f3 	! b .
	inc (hl)			;ef72	34 	4
	jp lef37h		;ef73	c3 37 ef 	. 7 .
lef76h:
	ld hl,(lf362h)		;ef76	2a 62 f3 	* b .
	push hl			;ef79	e5 	.
	call sub_efaeh		;ef7a	cd ae ef 	. . .
	pop hl			;ef7d	e1 	.
	ld (lf362h),hl		;ef7e	22 62 f3 	" b .
	call sub_f2d6h		;ef81	cd d6 f2 	. . .
	jp leebch		;ef84	c3 bc ee 	. . .
lef87h:
	ld hl,(lf362h)		;ef87	2a 62 f3 	* b .
	push hl			;ef8a	e5 	.
	call sub_efaeh		;ef8b	cd ae ef 	. . .
lef8eh:
	ld a,(lf362h)		;ef8e	3a 62 f3 	: b .
	inc a			;ef91	3c 	<
	cp 019h		;ef92	fe 19 	. .
	jp z,lefa4h		;ef94	ca a4 ef 	. . .
	ld (lf362h),a		;ef97	32 62 f3 	2 b .
	xor a			;ef9a	af 	.
	ld (lf363h),a		;ef9b	32 63 f3 	2 c .
	call sub_efaeh		;ef9e	cd ae ef 	. . .
	jp lef8eh		;efa1	c3 8e ef 	. . .
lefa4h:
	pop hl			;efa4	e1 	.
	ld (lf362h),hl		;efa5	22 62 f3 	" b .
	call sub_f2d6h		;efa8	cd d6 f2 	. . .
	jp leebch		;efab	c3 bc ee 	. . .
sub_efaeh:
	ld a,020h		;efae	3e 20 	>
	ld (lf364h),a		;efb0	32 64 f3 	2 d .
	ld a,00eh		;efb3	3e 0e 	> .
	ld (lf365h),a		;efb5	32 65 f3 	2 e .
	call sub_f115h		;efb8	cd 15 f1 	. . .
	ld a,(lf363h)		;efbb	3a 63 f3 	: c .
	inc a			;efbe	3c 	<
	cp 050h		;efbf	fe 50 	. P
	ret z			;efc1	c8 	.
	ld (lf363h),a		;efc2	32 63 f3 	2 c .
	jr sub_efaeh		;efc5	18 e7 	. .
lefc7h:
	ld a,080h		;efc7	3e 80 	> .
	ld (lf36ch+1),a		;efc9	32 6d f3 	2 m .
	jp leebch		;efcc	c3 bc ee 	. . .
lefcfh:
	ld a,040h		;efcf	3e 40 	> @
	ld (lf36eh),a		;efd1	32 6e f3 	2 n .
	jp leebch		;efd4	c3 bc ee 	. . .
lefd7h:
	xor a			;efd7	af 	.
	ld (lf36eh),a		;efd8	32 6e f3 	2 n .
	ld (lf36ch+1),a		;efdb	32 6d f3 	2 m .
	jp leebch		;efde	c3 bc ee 	. . .
lefe1h:
	pop bc			;efe1	c1 	.
	pop de			;efe2	d1 	.
	ld hl,lf361h		;efe3	21 61 f3 	! a .
	call PRINT		;efe6	cd 41 e9 	. A .
	pop hl			;efe9	e1 	.
	ret			;efea	c9 	.
lefebh:
	ld a,c			;efeb	79 	y
	cp 030h		;efec	fe 30 	. 0
	jp z,lf103h		;efee	ca 03 f1 	. . .
	cp 031h		;eff1	fe 31 	. 1
	jp z,lf0e7h		;eff3	ca e7 f0 	. . .
	cp 064h		;eff6	fe 64 	. d
	jp z,lf0c9h		;eff8	ca c9 f0 	. . .
	cp 061h		;effb	fe 61 	. a
	jp z,lf0dfh		;effd	ca df f0 	. . .
	cp 067h		;f000	fe 67 	. g
	jp z,lf056h		;f002	ca 56 f0 	. V .
	sub 032h		;f005	d6 32 	. 2
	cp 008h		;f007	fe 08 	. .
	jp c,lf093h		;f009	da 93 f0 	. . .
	sub 00eh		;f00c	d6 0e 	. .
	cp 008h		;f00e	fe 08 	. .
	jp c,lf05eh		;f010	da 5e f0 	. ^ .
	jp leebch		;f013	c3 bc ee 	. . .
lf016h:
	ld a,0ffh		;f016	3e ff 	> .
	ld (lf36ah),a		;f018	32 6a f3 	2 j .
	jp lf292h		;f01b	c3 92 f2 	. . .
lf01eh:
	ld a,c			;f01e	79 	y
	sub 020h		;f01f	d6 20 	.
	ld c,a			;f021	4f 	O
	ld hl,lf36ah		;f022	21 6a f3 	! j .
	inc (hl)			;f025	34 	4
	jp z,lf040h		;f026	ca 40 f0 	. @ .
	xor a			;f029	af 	.
	ld (hl),a			;f02a	77 	w
	ld (lf367h+1),a		;f02b	32 68 f3 	2 h .
	ld a,c			;f02e	79 	y
	cp 019h		;f02f	fe 19 	. .
	jp nc,lf292h		;f031	d2 92 f2 	. . .
	push bc			;f034	c5 	.
	call sub_f2d6h		;f035	cd d6 f2 	. . .
	pop bc			;f038	c1 	.
	ld a,c			;f039	79 	y
	ld (lf362h),a		;f03a	32 62 f3 	2 b .
	jp lf244h		;f03d	c3 44 f2 	. D .
lf040h:
	inc (hl)			;f040	34 	4
	ld a,(lf374h)		;f041	3a 74 f3 	: t .
	dec a			;f044	3d 	=
	cp c			;f045	b9 	.
	ld a,c			;f046	79 	y
	jp c,lf292h		;f047	da 92 f2 	. . .
	push bc			;f04a	c5 	.
	call sub_f2d6h		;f04b	cd d6 f2 	. . .
	pop bc			;f04e	c1 	.
	ld a,c			;f04f	79 	y
	ld (lf363h),a		;f050	32 63 f3 	2 c .
	jp lf244h		;f053	c3 44 f2 	. D .
lf056h:
	ld a,080h		;f056	3e 80 	> .
	ld (lf36fh),a		;f058	32 6f f3 	2 o .
	jp leebch		;f05b	c3 bc ee 	. . .
lf05eh:
	rlca			;f05e	07 	.
	ld c,a			;f05f	4f 	O
	rlca			;f060	07 	.
	rlca			;f061	07 	.
	rlca			;f062	07 	.
	ld (lf36bh),a		;f063	32 6b f3 	2 k .
	or c			;f066	b1 	.
	ld c,a			;f067	4f 	O
	push bc			;f068	c5 	.
	call sub_f157h		;f069	cd 57 f1 	. W .
	ld a,c			;f06c	79 	y
	bit 7,a		;f06d	cb 7f 	. 
	pop bc			;f06f	c1 	.
	jr nz,lf085h		;f070	20 13 	  .
	and 07fh		;f072	e6 7f 	. 
	jr z,lf07eh		;f074	28 08 	( .
	xor a			;f076	af 	.
	ld (lf364h),a		;f077	32 64 f3 	2 d .
	ld a,c			;f07a	79 	y
	jp lf0cfh		;f07b	c3 cf f0 	. . .
lf07eh:
	ld a,e			;f07e	7b 	{
	and 081h		;f07f	e6 81 	. .
	or c			;f081	b1 	.
	jp lf0cfh		;f082	c3 cf f0 	. . .
lf085h:
	ld (lf364h),a		;f085	32 64 f3 	2 d .
	ld a,c			;f088	79 	y
	and 070h		;f089	e6 70 	. p
	ld c,a			;f08b	4f 	O
	ld a,e			;f08c	7b 	{
	and 08fh		;f08d	e6 8f 	. .
	or c			;f08f	b1 	.
	jp lf0cfh		;f090	c3 cf f0 	. . .
lf093h:
	rlca			;f093	07 	.
	ld c,a			;f094	4f 	O
	ld (lf36ch),a		;f095	32 6c f3 	2 l .
	push bc			;f098	c5 	.
	call sub_f157h		;f099	cd 57 f1 	. W .
	pop bc			;f09c	c1 	.
	ld a,e			;f09d	7b 	{
	and 0f1h		;f09e	e6 f1 	. .
	or c			;f0a0	b1 	.
	ld (lf365h),a		;f0a1	32 65 f3 	2 e .
	call sub_f115h		;f0a4	cd 15 f1 	. . .
	jp leebch		;f0a7	c3 bc ee 	. . .
sub_f0aah:
	call sub_f157h		;f0aa	cd 57 f1 	. W .
	ld a,c			;f0ad	79 	y
	and 07fh		;f0ae	e6 7f 	. 
	jr z,lf0b8h		;f0b0	28 06 	( .
	xor a			;f0b2	af 	.
	ld (lf364h),a		;f0b3	32 64 f3 	2 d .
	ld e,a			;f0b6	5f 	_
	ret			;f0b7	c9 	.
lf0b8h:
	push bc			;f0b8	c5 	.
	ld a,e			;f0b9	7b 	{
	and 0f1h		;f0ba	e6 f1 	. .
	ld c,a			;f0bc	4f 	O
	ld a,e			;f0bd	7b 	{
	cpl			;f0be	2f 	/
	and 00eh		;f0bf	e6 0e 	. .
	or c			;f0c1	b1 	.
	pop bc			;f0c2	c1 	.
	ld e,a			;f0c3	5f 	_
	ld a,c			;f0c4	79 	y
	ld (lf364h),a		;f0c5	32 64 f3 	2 d .
	ret			;f0c8	c9 	.
lf0c9h:
	call sub_f0aah		;f0c9	cd aa f0 	. . .
	ld a,e			;f0cc	7b 	{
	or 080h		;f0cd	f6 80 	. .
lf0cfh:
	ld (lf365h),a		;f0cf	32 65 f3 	2 e .
	xor a			;f0d2	af 	.
	ld (lf367h+1),a		;f0d3	32 68 f3 	2 h .
	ld (lf367h+2),a		;f0d6	32 69 f3 	2 i .
	call sub_f115h		;f0d9	cd 15 f1 	. . .
	jp lf241h		;f0dc	c3 41 f2 	. A .
lf0dfh:
	call sub_f0aah		;f0df	cd aa f0 	. . .
	ld a,e			;f0e2	7b 	{
	and 07fh		;f0e3	e6 7f 	. 
	jr lf0cfh		;f0e5	18 e8 	. .
lf0e7h:
	ld a,028h		;f0e7	3e 28 	> (
	ld (lf374h),a		;f0e9	32 74 f3 	2 t .
	ld a,(lf367h)		;f0ec	3a 67 f3 	: g .
	bit 0,a		;f0ef	cb 47 	. G
	jp z,leebch		;f0f1	ca bc ee 	. . .
	and 0feh		;f0f4	e6 fe 	. .
lf0f6h:
	ld (lf367h),a		;f0f6	32 67 f3 	2 g .
	xor a			;f0f9	af 	.
	ld (lf367h+1),a		;f0fa	32 68 f3 	2 h .
	ld (lf367h+2),a		;f0fd	32 69 f3 	2 i .
	jp lee65h		;f100	c3 65 ee 	. e .
lf103h:
	ld a,050h		;f103	3e 50 	> P
	ld (lf374h),a		;f105	32 74 f3 	2 t .
	ld a,(lf367h)		;f108	3a 67 f3 	: g .
	bit 0,a		;f10b	cb 47 	. G
	jp nz,leebch		;f10d	c2 bc ee 	. . .
	or 001h		;f110	f6 01 	. .
	jp lf0f6h		;f112	c3 f6 f0 	. . .
sub_f115h:
	ld hl,lf362h		;f115	21 62 f3 	! b .
	ld a,(hl)			;f118	7e 	~
	out (000h),a		;f119	d3 00 	. .
	inc hl			;f11b	23 	#
	ld a,(lf374h)		;f11c	3a 74 f3 	: t .
	cp 028h		;f11f	fe 28 	. (
	ld a,(hl)			;f121	7e 	~
	jr z,lf126h		;f122	28 02 	( .
	or a			;f124	b7 	.
	rrca			;f125	0f 	.
lf126h:
	ld d,a			;f126	57 	W
	or 040h		;f127	f6 40 	. @
	ld b,a			;f129	47 	G
	inc hl			;f12a	23 	#
	ld c,(hl)			;f12b	4e 	N
	inc hl			;f12c	23 	#
	ld e,(hl)			;f12d	5e 	^
	ld hl,RAM_FFFF		;f12e	21 ff ff 	! . .
	set 5,(hl)		;f131	cb ee 	. .
	ld a,006h		;f133	3e 06 	> .
	out (060h),a		;f135	d3 60 	. `
lf137h:
	in a,(070h)		;f137	db 70 	. p
	bit 0,a		;f139	cb 47 	. G
	jr z,lf137h		;f13b	28 fa 	( .
	di			;f13d	f3 	.
	ld a,(hl)			;f13e	7e 	~
	res 5,(hl)		;f13f	cb ae 	. .
	ld h,(hl)			;f141	66 	f
	push hl			;f142	e5 	.
	pop hl			;f143	e1 	.
	out (PORT_SYS_CTRL),a		;f144	d3 20 	.
	ld a,b			;f146	78 	x
	out (001h),a		;f147	d3 01 	. .
	ld a,c			;f149	79 	y
	out (002h),a		;f14a	d3 02 	. .
	ld a,d			;f14c	7a 	z
	out (001h),a		;f14d	d3 01 	. .
	ld a,e			;f14f	7b 	{
	out (002h),a		;f150	d3 02 	. .
	ld a,h			;f152	7c 	|
	out (PORT_SYS_CTRL),a		;f153	d3 20 	.
	ei			;f155	fb 	.
	ret			;f156	c9 	.
sub_f157h:
	ld hl,lf362h		;f157	21 62 f3 	! b .
	ld a,(hl)			;f15a	7e 	~
	out (000h),a		;f15b	d3 00 	. .
	inc hl			;f15d	23 	#
	ld a,(lf374h)		;f15e	3a 74 f3 	: t .
	cp 028h		;f161	fe 28 	. (
	ld a,(hl)			;f163	7e 	~
	jr z,lf168h		;f164	28 02 	( .
	or a			;f166	b7 	.
	rrca			;f167	0f 	.
lf168h:
	ld d,a			;f168	57 	W
	or 040h		;f169	f6 40 	. @
	ld b,a			;f16b	47 	G
	ld hl,RAM_FFFF		;f16c	21 ff ff 	! . .
	set 5,(hl)		;f16f	cb ee 	. .
	ld a,006h		;f171	3e 06 	> .
	out (060h),a		;f173	d3 60 	. `
lf175h:
	in a,(070h)		;f175	db 70 	. p
	bit 0,a		;f177	cb 47 	. G
	jr z,lf175h		;f179	28 fa 	( .
	di			;f17b	f3 	.
	ld a,(hl)			;f17c	7e 	~
	res 5,(hl)		;f17d	cb ae 	. .
	ld h,(hl)			;f17f	66 	f
	push hl			;f180	e5 	.
	pop hl			;f181	e1 	.
	out (PORT_SYS_CTRL),a		;f182	d3 20 	.
	ld a,b			;f184	78 	x
	out (001h),a		;f185	d3 01 	. .
	in a,(002h)		;f187	db 02 	. .
	ld c,a			;f189	4f 	O
	ld a,d			;f18a	7a 	z
	out (001h),a		;f18b	d3 01 	. .
	in a,(002h)		;f18d	db 02 	. .
	ld e,a			;f18f	5f 	_
	ld a,h			;f190	7c 	|
	out (PORT_SYS_CTRL),a		;f191	d3 20 	.
	ei			;f193	fb 	.
	ret			;f194	c9 	.
sub_f195h:
	ld (lf466h),sp		;f195	ed 73 66 f4 	. s f .
	ld sp,lf465h		;f199	31 65 f4 	1 e .
	push hl			;f19c	e5 	.
	push de			;f19d	d5 	.
	push bc			;f19e	c5 	.
	ld a,(lf36fh)		;f19f	3a 6f f3 	: o .
	or c			;f1a2	b1 	.
	ld c,a			;f1a3	4f 	O
	ld a,(lf36fh)		;f1a4	3a 6f f3 	: o .
	and a			;f1a7	a7 	.
	jp nz,lf1d1h		;f1a8	c2 d1 f1 	. . .
	ld a,(lf367h+1)		;f1ab	3a 68 f3 	: h .
	and a			;f1ae	a7 	.
	jp nz,lee75h		;f1af	c2 75 ee 	. u .
	ld a,c			;f1b2	79 	y
	cp 00ch		;f1b3	fe 0c 	. .
	jp z,lee65h		;f1b5	ca 65 ee 	. e .
	cp 00ah		;f1b8	fe 0a 	. .
	jp z,lf27dh		;f1ba	ca 7d f2 	. } .
	cp 00dh		;f1bd	fe 0d 	. .
	jp z,lf286h		;f1bf	ca 86 f2 	. . .
	cp 01bh		;f1c2	fe 1b 	. .
	jp z,lf28fh		;f1c4	ca 8f f2 	. . .
	cp 008h		;f1c7	fe 08 	. .
	jp z,lf2a7h		;f1c9	ca a7 f2 	. . .
	cp 020h		;f1cc	fe 20 	.
	jp c,lf292h		;f1ce	da 92 f2 	. . .
lf1d1h:
	ld a,c			;f1d1	79 	y
	ld a,(lf36fh)		;f1d2	3a 6f f3 	: o .
	and a			;f1d5	a7 	.
	ld a,c			;f1d6	79 	y
	jp nz,lf1eah		;f1d7	c2 ea f1 	. . .
	ld hl,lf376h		;f1da	21 76 f3 	! v .
lf1ddh:
	cp (hl)			;f1dd	be 	.
	inc hl			;f1de	23 	#
	jr z,lf1e9h		;f1df	28 08 	( .
	inc hl			;f1e1	23 	#
	ld a,(hl)			;f1e2	7e 	~
	and a			;f1e3	a7 	.
	jr z,lf1eah		;f1e4	28 04 	( .
	ld a,c			;f1e6	79 	y
	jr lf1ddh		;f1e7	18 f4 	. .
lf1e9h:
	ld c,(hl)			;f1e9	4e 	N
lf1eah:
	ld a,(RAM_FFFB)		;f1ea	3a fb ff 	: . .
	or a			;f1ed	b7 	.
	jp z,lf23dh		;f1ee	ca 3d f2 	. = .
	ld hl,lf37dh		;f1f1	21 7d f3 	! } .
lf1f4h:
	ld a,c			;f1f4	79 	y
	cp (hl)			;f1f5	be 	.
	inc hl			;f1f6	23 	#
	jp z,lf215h		;f1f7	ca 15 f2 	. . .
	inc hl			;f1fa	23 	#
	ld a,(hl)			;f1fb	7e 	~
	and a			;f1fc	a7 	.
	jr nz,lf1f4h		;f1fd	20 f5 	  .
	ld a,(lf375h)		;f1ff	3a 75 f3 	: u .
	or a			;f202	b7 	.
	jp z,lf23dh		;f203	ca 3d f2 	. = .
	cp 0a5h		;f206	fe a5 	. .
	jr z,lf231h		;f208	28 27 	( '
	cp 0a6h		;f20a	fe a6 	. .
	jp z,lf21bh		;f20c	ca 1b f2 	. . .
lf20fh:
	xor a			;f20f	af 	.
	ld (lf375h),a		;f210	32 75 f3 	2 u .
	jr lf23dh		;f213	18 28 	. (
lf215h:
	xor a			;f215	af 	.
	ld (lf375h),a		;f216	32 75 f3 	2 u .
	jr lf23ch		;f219	18 21 	. !
lf21bh:
	ld a,c			;f21b	79 	y
	ld d,c			;f21c	51 	Q
	cp 061h		;f21d	fe 61 	. a
	ld c,012h		;f21f	0e 12 	. .
	jr z,lf20fh		;f221	28 ec 	( .
	cp 065h		;f223	fe 65 	. e
	ld c,014h		;f225	0e 14 	. .
	jr z,lf20fh		;f227	28 e6 	( .
	cp 075h		;f229	fe 75 	. u
	ld c,024h		;f22b	0e 24 	. $
	jr z,lf20fh		;f22d	28 e0 	( .
	jr lf239h		;f22f	18 08 	. .
lf231h:
	ld d,c			;f231	51 	Q
	ld a,c			;f232	79 	y
	cp 065h		;f233	fe 65 	. e
	ld c,015h		;f235	0e 15 	. .
	jr z,lf20fh		;f237	28 d6 	( .
lf239h:
	ld c,d			;f239	4a 	J
	jr lf20fh		;f23a	18 d3 	. .
lf23ch:
	ld c,(hl)			;f23c	4e 	N
lf23dh:
	ld a,c			;f23d	79 	y
	call sub_f24eh		;f23e	cd 4e f2 	. N .
lf241h:
	call sub_f2fdh		;f241	cd fd f2 	. . .
lf244h:
	call sub_f2d6h		;f244	cd d6 f2 	. . .
	xor a			;f247	af 	.
	ld (lf36fh),a		;f248	32 6f f3 	2 o .
	jp lf292h		;f24b	c3 92 f2 	. . .
sub_f24eh:
	ld (lf364h),a		;f24e	32 64 f3 	2 d .
	call sub_f157h		;f251	cd 57 f1 	. W .
	ld a,c			;f254	79 	y
	and 07fh		;f255	e6 7f 	. 
	jr z,lf276h		;f257	28 1d 	( .
	bit 7,c		;f259	cb 79 	. y
	ld a,e			;f25b	7b 	{
	jr nz,lf279h		;f25c	20 1b 	  .
	and 031h		;f25e	e6 31 	. 1
	ld c,a			;f260	4f 	O
	ld a,(lf36eh)		;f261	3a 6e f3 	: n .
	or c			;f264	b1 	.
lf265h:
	ld c,a			;f265	4f 	O
	ld a,(lf36ch+1)		;f266	3a 6d f3 	: m .
	or c			;f269	b1 	.
lf26ah:
	ld c,a			;f26a	4f 	O
	ld a,(lf36ch)		;f26b	3a 6c f3 	: l .
	or c			;f26e	b1 	.
	ld (lf365h),a		;f26f	32 65 f3 	2 e .
	call sub_f115h		;f272	cd 15 f1 	. . .
	ret			;f275	c9 	.
lf276h:
	xor a			;f276	af 	.
	jr lf26ah		;f277	18 f1 	. .
lf279h:
	and 070h		;f279	e6 70 	. p
	jr lf265h		;f27b	18 e8 	. .
lf27dh:
	call sub_f2d6h		;f27d	cd d6 f2 	. . .
	call sub_f29ah		;f280	cd 9a f2 	. . .
	jp lf244h		;f283	c3 44 f2 	. D .
lf286h:
	call sub_f2d6h		;f286	cd d6 f2 	. . .
	call sub_f2d1h		;f289	cd d1 f2 	. . .
	jp lf244h		;f28c	c3 44 f2 	. D .
lf28fh:
	ld (lf367h+1),a		;f28f	32 68 f3 	2 h .
lf292h:
	pop bc			;f292	c1 	.
	pop de			;f293	d1 	.
	pop hl			;f294	e1 	.
	ld sp,(lf466h)		;f295	ed 7b 66 f4 	. { f .
	ret			;f299	c9 	.
sub_f29ah:
	ld a,(lf362h)		;f29a	3a 62 f3 	: b .
	cp 018h		;f29d	fe 18 	. .
	jp z,lf31ah		;f29f	ca 1a f3 	. . .
	ld hl,lf362h		;f2a2	21 62 f3 	! b .
	inc (hl)			;f2a5	34 	4
	ret			;f2a6	c9 	.
lf2a7h:
	call sub_f2d6h		;f2a7	cd d6 f2 	. . .
	call sub_f2b0h		;f2aa	cd b0 f2 	. . .
	jp lf244h		;f2ad	c3 44 f2 	. D .
sub_f2b0h:
	ld a,(lf363h)		;f2b0	3a 63 f3 	: c .
	or a			;f2b3	b7 	.
	jr z,lf2bbh		;f2b4	28 05 	( .
	dec a			;f2b6	3d 	=
	ld (lf363h),a		;f2b7	32 63 f3 	2 c .
	ret			;f2ba	c9 	.
lf2bbh:
	ld a,(lf374h)		;f2bb	3a 74 f3 	: t .
	dec a			;f2be	3d 	=
	ld (lf363h),a		;f2bf	32 63 f3 	2 c .
	ld a,(lf362h)		;f2c2	3a 62 f3 	: b .
	or a			;f2c5	b7 	.
	jr z,lf2cdh		;f2c6	28 05 	( .
	dec a			;f2c8	3d 	=
lf2c9h:
	ld (lf362h),a		;f2c9	32 62 f3 	2 b .
	ret			;f2cc	c9 	.
lf2cdh:
	ld a,018h		;f2cd	3e 18 	> .
	jr lf2c9h		;f2cf	18 f8 	. .
sub_f2d1h:
	xor a			;f2d1	af 	.
	ld (lf363h),a		;f2d2	32 63 f3 	2 c .
	ret			;f2d5	c9 	.
sub_f2d6h:
	call sub_f157h		;f2d6	cd 57 f1 	. W .
	ld a,c			;f2d9	79 	y
	ld (lf364h),a		;f2da	32 64 f3 	2 d .
	and 07fh		;f2dd	e6 7f 	. 
	ld a,e			;f2df	7b 	{
	jr z,lf2eah		;f2e0	28 08 	( .
	bit 7,c		;f2e2	cb 79 	. y
	jr z,lf2f9h		;f2e4	28 13 	( .
	xor 080h		;f2e6	ee 80 	. .
	jr lf2f2h		;f2e8	18 08 	. .
lf2eah:
	and 0f1h		;f2ea	e6 f1 	. .
	ld c,a			;f2ec	4f 	O
	ld a,e			;f2ed	7b 	{
	cpl			;f2ee	2f 	/
	and 00eh		;f2ef	e6 0e 	. .
	or c			;f2f1	b1 	.
lf2f2h:
	ld (lf365h),a		;f2f2	32 65 f3 	2 e .
	call sub_f115h		;f2f5	cd 15 f1 	. . .
	ret			;f2f8	c9 	.
lf2f9h:
	xor 0c0h		;f2f9	ee c0 	. .
	jr lf2f2h		;f2fb	18 f5 	. .
sub_f2fdh:
	ld a,(lf367h)		;f2fd	3a 67 f3 	: g .
	rrca			;f300	0f 	.
lf301h:
	ld a,(lf363h)		;f301	3a 63 f3 	: c .
	jr c,lf30fh		;f304	38 09 	8 .
	cp 027h		;f306	fe 27 	. '
	jr z,lf313h		;f308	28 09 	( .
lf30ah:
	inc a			;f30a	3c 	<
	ld (lf363h),a		;f30b	32 63 f3 	2 c .
	ret			;f30e	c9 	.
lf30fh:
	cp 04fh		;f30f	fe 4f 	. O
	jr nz,lf30ah		;f311	20 f7 	  .
lf313h:
	call sub_f2d1h		;f313	cd d1 f2 	. . .
	call sub_f29ah		;f316	cd 9a f2 	. . .
	ret			;f319	c9 	.
lf31ah:
	ld a,(lf363h)		;f31a	3a 63 f3 	: c .
	push af			;f31d	f5 	.
	xor a			;f31e	af 	.
	ld (lf362h),a		;f31f	32 62 f3 	2 b .
	ld (lf363h),a		;f322	32 63 f3 	2 c .
	ld a,020h		;f325	3e 20 	>
	ld (lf364h),a		;f327	32 64 f3 	2 d .
	ld a,(lf36ch)		;f32a	3a 6c f3 	: l .
	ld (lf365h),a		;f32d	32 65 f3 	2 e .
	call sub_f353h		;f330	cd 53 f3 	. S .
	ld a,018h		;f333	3e 18 	> .
	ld (lf362h),a		;f335	32 62 f3 	2 b .
	ld a,(lf366h)		;f338	3a 66 f3 	: f .
	inc a			;f33b	3c 	<
	ld (lf366h),a		;f33c	32 66 f3 	2 f .
	cp 019h		;f33f	fe 19 	. .
	jr z,lf34ah		;f341	28 07 	( .
	out (004h),a		;f343	d3 04 	. .
lf345h:
	pop af			;f345	f1 	.
	ld (lf363h),a		;f346	32 63 f3 	2 c .
	ret			;f349	c9 	.
lf34ah:
	xor a			;f34a	af 	.
	ld (lf366h),a		;f34b	32 66 f3 	2 f .
	out (PORT_SCROLL),a		;f34e	d3 03 	. .
	jp lf345h		;f350	c3 45 f3 	. E .
sub_f353h:
	call sub_f115h		;f353	cd 15 f1 	. . .
	ld hl,lf363h		;f356	21 63 f3 	! c .
	inc (hl)			;f359	34 	4
	ld a,(lf374h)		;f35a	3a 74 f3 	: t .
	cp (hl)			;f35d	be 	.
	jr nz,sub_f353h		;f35e	20 f3 	  .
	ret			;f360	c9 	.
lf361h:
	ld h,d			;f361	62 	b
lf362h:
	nop			;f362	00 	.
lf363h:
	nop			;f363	00 	.
lf364h:
	nop			;f364	00 	.
lf365h:
	nop			;f365	00 	.
lf366h:
	nop			;f366	00 	.
lf367h:
	ld bc,00000h		;f367	01 00 00 	. . .
lf36ah:
	nop			;f36a	00 	.
lf36bh:
	nop			;f36b	00 	.
lf36ch:
	ld c,000h		;f36c	0e 00 	. .
lf36eh:
	nop			;f36e	00 	.
lf36fh:
	nop			;f36f	00 	.
	rst 38h			;f370	ff 	.
lf371h:
	rst 38h			;f371	ff 	.
lf372h:
	nop			;f372	00 	.
	nop			;f373	00 	.
lf374h:
	ld d,b			;f374	50 	P
lf375h:
	nop			;f375	00 	.
lf376h:
	inc hl			;f376	23 	#
	ld b,05eh		;f377	06 5e 	. ^
	dec c			;f379	0d 	.
	inc h			;f37a	24 	$
	inc b			;f37b	04 	.
	nop			;f37c	00 	.
lf37dh:
	ld b,015h		;f37d	06 15 	. .
	ld e,l			;f37f	5d 	]
	inc d			;f380	14 	.
	ld e,h			;f381	5c 	\
	dec de			;f382	1b 	.
	ld b,b			;f383	40 	@
	ld (de),a			;f384	12 	.
	ld h,b			;f385	60 	`
	djnz lf404h		;f386	10 7c 	. |
	inc h			;f388	24 	$
	nop			;f389	00 	.
lf38ah:
	nop			;f38a	00 	.
	nop			;f38b	00 	.
	nop			;f38c	00 	.
	nop			;f38d	00 	.
	nop			;f38e	00 	.
	nop			;f38f	00 	.
	nop			;f390	00 	.
	nop			;f391	00 	.
	nop			;f392	00 	.
	nop			;f393	00 	.
	nop			;f394	00 	.
	nop			;f395	00 	.
	nop			;f396	00 	.
	nop			;f397	00 	.
	nop			;f398	00 	.
	nop			;f399	00 	.
	nop			;f39a	00 	.
	nop			;f39b	00 	.
	nop			;f39c	00 	.
	nop			;f39d	00 	.
	nop			;f39e	00 	.
	nop			;f39f	00 	.
	nop			;f3a0	00 	.
	nop			;f3a1	00 	.
	nop			;f3a2	00 	.
	nop			;f3a3	00 	.
	nop			;f3a4	00 	.
	nop			;f3a5	00 	.
	nop			;f3a6	00 	.
	nop			;f3a7	00 	.
	nop			;f3a8	00 	.
	nop			;f3a9	00 	.
	nop			;f3aa	00 	.
	nop			;f3ab	00 	.
	nop			;f3ac	00 	.
	nop			;f3ad	00 	.
	nop			;f3ae	00 	.
	nop			;f3af	00 	.
	nop			;f3b0	00 	.
	nop			;f3b1	00 	.
	nop			;f3b2	00 	.
	nop			;f3b3	00 	.
	nop			;f3b4	00 	.
	nop			;f3b5	00 	.
	nop			;f3b6	00 	.
	nop			;f3b7	00 	.
	nop			;f3b8	00 	.
	nop			;f3b9	00 	.
	nop			;f3ba	00 	.
	nop			;f3bb	00 	.
	nop			;f3bc	00 	.
	nop			;f3bd	00 	.
	nop			;f3be	00 	.
	nop			;f3bf	00 	.
	nop			;f3c0	00 	.
	nop			;f3c1	00 	.
	nop			;f3c2	00 	.
	nop			;f3c3	00 	.
	nop			;f3c4	00 	.
	nop			;f3c5	00 	.
	nop			;f3c6	00 	.
	nop			;f3c7	00 	.
	nop			;f3c8	00 	.
	nop			;f3c9	00 	.
	nop			;f3ca	00 	.
	nop			;f3cb	00 	.
	nop			;f3cc	00 	.
	nop			;f3cd	00 	.
	nop			;f3ce	00 	.
	nop			;f3cf	00 	.
	nop			;f3d0	00 	.
	nop			;f3d1	00 	.
	nop			;f3d2	00 	.
	nop			;f3d3	00 	.
	nop			;f3d4	00 	.
	nop			;f3d5	00 	.
	nop			;f3d6	00 	.
	nop			;f3d7	00 	.
	nop			;f3d8	00 	.
	nop			;f3d9	00 	.
	nop			;f3da	00 	.
	nop			;f3db	00 	.
	nop			;f3dc	00 	.
	nop			;f3dd	00 	.
	nop			;f3de	00 	.
	nop			;f3df	00 	.
	nop			;f3e0	00 	.
	nop			;f3e1	00 	.
	nop			;f3e2	00 	.
	nop			;f3e3	00 	.
	nop			;f3e4	00 	.
	nop			;f3e5	00 	.
	nop			;f3e6	00 	.
	nop			;f3e7	00 	.
	nop			;f3e8	00 	.
	nop			;f3e9	00 	.
	nop			;f3ea	00 	.
	nop			;f3eb	00 	.
	nop			;f3ec	00 	.
	nop			;f3ed	00 	.
	nop			;f3ee	00 	.
	nop			;f3ef	00 	.
	nop			;f3f0	00 	.
	nop			;f3f1	00 	.
	nop			;f3f2	00 	.
	nop			;f3f3	00 	.
	nop			;f3f4	00 	.
	nop			;f3f5	00 	.
	nop			;f3f6	00 	.
	nop			;f3f7	00 	.
	nop			;f3f8	00 	.
	nop			;f3f9	00 	.
	nop			;f3fa	00 	.
	nop			;f3fb	00 	.
	nop			;f3fc	00 	.
	nop			;f3fd	00 	.
	nop			;f3fe	00 	.
	nop			;f3ff	00 	.
	nop			;f400	00 	.
	nop			;f401	00 	.
	nop			;f402	00 	.
	nop			;f403	00 	.
lf404h:
	nop			;f404	00 	.
	nop			;f405	00 	.
	nop			;f406	00 	.
	nop			;f407	00 	.
	nop			;f408	00 	.
	nop			;f409	00 	.
	nop			;f40a	00 	.
	nop			;f40b	00 	.
	nop			;f40c	00 	.
	nop			;f40d	00 	.
	nop			;f40e	00 	.
	nop			;f40f	00 	.
	nop			;f410	00 	.
	nop			;f411	00 	.
	nop			;f412	00 	.
	nop			;f413	00 	.
	nop			;f414	00 	.
	nop			;f415	00 	.
	nop			;f416	00 	.
	nop			;f417	00 	.
	nop			;f418	00 	.
	nop			;f419	00 	.
	nop			;f41a	00 	.
	nop			;f41b	00 	.
	nop			;f41c	00 	.
	nop			;f41d	00 	.
	nop			;f41e	00 	.
	nop			;f41f	00 	.
	nop			;f420	00 	.
	nop			;f421	00 	.
	nop			;f422	00 	.
	nop			;f423	00 	.
	nop			;f424	00 	.
	nop			;f425	00 	.
	nop			;f426	00 	.
	nop			;f427	00 	.
	nop			;f428	00 	.
	nop			;f429	00 	.
	nop			;f42a	00 	.
	nop			;f42b	00 	.
	nop			;f42c	00 	.
	nop			;f42d	00 	.
	nop			;f42e	00 	.
	nop			;f42f	00 	.
	nop			;f430	00 	.
	nop			;f431	00 	.
	nop			;f432	00 	.
	nop			;f433	00 	.
	nop			;f434	00 	.
	nop			;f435	00 	.
	nop			;f436	00 	.
	nop			;f437	00 	.
	nop			;f438	00 	.
	nop			;f439	00 	.
	nop			;f43a	00 	.
	nop			;f43b	00 	.
	nop			;f43c	00 	.
	nop			;f43d	00 	.
	nop			;f43e	00 	.
	nop			;f43f	00 	.
	nop			;f440	00 	.
	nop			;f441	00 	.
	nop			;f442	00 	.
	nop			;f443	00 	.
	nop			;f444	00 	.
	nop			;f445	00 	.
	nop			;f446	00 	.
	nop			;f447	00 	.
	nop			;f448	00 	.
	nop			;f449	00 	.
	nop			;f44a	00 	.
	nop			;f44b	00 	.
	nop			;f44c	00 	.
	nop			;f44d	00 	.
	nop			;f44e	00 	.
	nop			;f44f	00 	.
	nop			;f450	00 	.
	nop			;f451	00 	.
	nop			;f452	00 	.
	nop			;f453	00 	.
	nop			;f454	00 	.
	nop			;f455	00 	.
	nop			;f456	00 	.
	nop			;f457	00 	.
	nop			;f458	00 	.
	nop			;f459	00 	.
	nop			;f45a	00 	.
	nop			;f45b	00 	.
	nop			;f45c	00 	.
	nop			;f45d	00 	.
	nop			;f45e	00 	.
	nop			;f45f	00 	.
	nop			;f460	00 	.
	nop			;f461	00 	.
	nop			;f462	00 	.
	nop			;f463	00 	.
	nop			;f464	00 	.
lf465h:
	nop			;f465	00 	.
lf466h:
	nop			;f466	00 	.
	nop			;f467	00 	.

sub_f468h:
	ld a,006h		;f468	3e 06 	> .
	out (060h),a		;f46a	d3 60 	. `
	in a,(070h)		;f46c	db 70 	. p
	bit 2,a		;f46e	cb 57 	. W
	jp z,lf481h		;f470	ca 81 f4 	. . .
	bit 3,a		;f473	cb 5f 	. _
	jp z,lf495h		;f475	ca 95 f4 	. . .
	bit 4,a		;f478	cb 67 	. g
	jp nz,lf495h		;f47a	c2 95 f4 	. . .
	ld a,0ffh		;f47d	3e ff 	> .
	or a			;f47f	b7 	.
	ret			;f480	c9 	.
lf481h:
	push hl			;f481	e5 	.
	ld hl,RAM_FFFF		;f482	21 ff ff 	! . .
	set 2,(hl)		;f485	cb d6 	. .
	ld a,(hl)			;f487	7e 	~
	out (PORT_SYS_CTRL),a		;f488	d3 20 	.
	ld a,040h		;f48a	3e 40 	> @
lf48ch:
	dec a			;f48c	3d 	=
	jr nz,lf48ch		;f48d	20 fd 	  .
	res 2,(hl)		;f48f	cb 96 	. .
	ld a,(hl)			;f491	7e 	~
	out (PORT_SYS_CTRL),a		;f492	d3 20 	.
	pop hl			;f494	e1 	.
lf495h:
	xor a			;f495	af 	.
	ret			;f496	c9 	.
	ld a,(RAM_FFFB)		;f497	3a fb ff 	: . .
	and a			;f49a	a7 	.
	jp nz,lf4a7h		;f49b	c2 a7 f4 	. . .
lf49eh:
	call sub_f468h		;f49e	cd 68 f4 	. h .
	jr z,lf49eh		;f4a1	28 fb 	( .
	call sub_f4cfh		;f4a3	cd cf f4 	. . .
	ret			;f4a6	c9 	.
lf4a7h:
	ld hl,lfbebh		;f4a7	21 eb fb 	! . .
lf4aah:
	ld a,(hl)			;f4aa	7e 	~
	cp 000h		;f4ab	fe 00 	. .
	jr z,lf49eh		;f4ad	28 ef 	( .
	cp c			;f4af	b9 	.
	jr z,lf4b6h		;f4b0	28 04 	( .
	inc hl			;f4b2	23 	#
	inc hl			;f4b3	23 	#
	jr lf4aah		;f4b4	18 f4 	. .
lf4b6h:
	inc hl			;f4b6	23 	#
	ld c,01bh		;f4b7	0e 1b 	. .
	call lf49eh		;f4b9	cd 9e f4 	. . .
	ld c,053h		;f4bc	0e 53 	. S
	call lf49eh		;f4be	cd 9e f4 	. . .
	ld c,(hl)			;f4c1	4e 	N
	call lf49eh		;f4c2	cd 9e f4 	. . .
	ld c,01bh		;f4c5	0e 1b 	. .
	call lf49eh		;f4c7	cd 9e f4 	. . .
	ld c,052h		;f4ca	0e 52 	. R
	jp lf49eh		;f4cc	c3 9e f4 	. . .

sub_f4cfh:
	push hl			;f4cf	e5 	.
	ld hl,0ffffh		;f4d0	21 ff ff 	! . .
	res 0,(hl)		;f4d3	cb 86 	. .
	ld a,(hl)			;f4d5	7e 	~
	out (PORT_SYS_CTRL),a		;f4d6	d3 20 	.
	set 0,(hl)		;f4d8	cb c6 	. .
	ld a,c			;f4da	79 	y
	out (040h),a		;f4db	d3 40 	. @
	ld a,(hl)			;f4dd	7e 	~
	out (PORT_SYS_CTRL),a		;f4de	d3 20 	.
	res 0,(hl)		;f4e0	cb 86 	. .
	ld a,(hl)			;f4e2	7e 	~
	ld a,(hl)			;f4e3	7e 	~
	out (PORT_SYS_CTRL),a		;f4e4	d3 20 	.
	pop hl			;f4e6	e1 	.
	ret			;f4e7	c9 	.
lf4e8h:
	push bc			;f4e8	c5 	.
	ld a,(lf539h)		;f4e9	3a 39 f5 	: 9 .
	cp 0ffh		;f4ec	fe ff 	. .
	jr z,lf501h		;f4ee	28 11 	( .
	ld a,0cah		;f4f0	3e ca 	> .
	out (052h),a		;f4f2	d3 52 	. R
	ld a,03eh		;f4f4	3e 3e 	> >
	out (052h),a		;f4f6	d3 52 	. R
	ld a,027h		;f4f8	3e 27 	> '
	out (053h),a		;f4fa	d3 53 	. S
	ld a,0ffh		;f4fc	3e ff 	> .
	ld (lf539h),a		;f4fe	32 39 f5 	2 9 .
lf501h:
	pop bc			;f501	c1 	.
	ld a,(RAM_FFFB)		;f502	3a fb ff 	: . .
	and a			;f505	a7 	.
	jp z,lf51ah		;f506	ca 1a f5 	. . .
	ld hl,lf53ah		;f509	21 3a f5 	! : .
lf50ch:
	ld a,(hl)			;f50c	7e 	~
	cp 0ffh		;f50d	fe ff 	. .
	jr z,lf51ah		;f50f	28 09 	( .
	cp c			;f511	b9 	.
	jr z,lf518h		;f512	28 04 	( .
	inc hl			;f514	23 	#
	inc hl			;f515	23 	#
	jr lf50ch		;f516	18 f4 	. .
lf518h:
	inc hl			;f518	23 	#
	ld c,(hl)			;f519	4e 	N
lf51ah:
	call DELAY		;f51a	cd 33 f5 	. 3 .
_wait_uart_rxrdy:
	; Wait until we can send
	call CHECK_UART_TX
	jr z,_wait_uart_rxrdy
	ld a,c			;f522	79 	y
	out (PORT_UART_DATA),a		;f523	d3 50 	. P
	ret			;f525	c9 	.

CHECK_UART_TX: ; Check if UART Tx register is empty and data set ready
	in a,(PORT_UART_STATUS)		;f526	db 51 	. Q
	and 001h		;f528	e6 01 	. .
	ret z			;f52a	c8 	.
	in a,(PORT_UART_STATUS)		;f52b	db 51 	. Q
	and 080h		;f52d	e6 80 	. .
	ret z			;f52f	c8 	.
	ld a,0ffh		;f530	3e ff 	> .
	ret			;f532	c9 	.

DELAY:
	ld a,0ffh
_delay_loop:
	dec a
	jr nz,_delay_loop
	ret

lf539h:
	nop			;f539	00 	.
lf53ah:
	db "#]@{[@]}|``["
	rst 38h			;f546	ff 	.


	org	0fbebh
lfbebh:
	db "@#\\'#)],|q`J[]"


	org	0fc00h

	db 0,0
	db 01ah,01ah,01ah,01ah,01ah,01ah,01ah,01ah
	db 01ah,01ah,01ah,01ah,01ah,01ah,01ah,01ah
	db 01ah,01ah,01ah,01ah,01ah,01ah,01ah,01ah
