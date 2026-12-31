# nyan.s with sound: the PC speaker plays the melody, still within 446 bytes.
#
# The BIOS tick counter (18.2 Hz) is the only clock: one frame per tick, one
# sixteenth note per two ticks. Animation, stars and melody all derive from it.

.set TICKS, 0x46c

.code16
.section .text
.global _start
_start:

push %cs
pop %ds
cld

# 320x200x256
mov $0x13, %ax
out %al, $0x61 # low two bits of 0x13 also happen to turn the speaker on
int $0x10
mov $0xb6, %al # timer 2: lobyte/hibyte, square wave
out %al, $0x43

push $0xa000
pop %es

nyan:
#
# sound
#
mov TICKS, %al
or $0x80, %al # -> index 32..63, below that are the pitches
shr $2, %al   # CF = which nibble
mov $(pitches-2), %bx
xlat
mov $(320*2), %bp # phase: +-2 lines, flips together with the nibble
jc 1f
neg %bp
shr $4, %al
1:
and $15, %al
xlat
out %al, $0x42 # divisor = (al&15)*256 + al
and $15, %al
out %al, $0x42

xor %di, %di # virtualbox workaround bug
# paint background
mov $126, %al
dec %cx # was 0
rep stosb

mov $(64*320), %di

mov $5, %cl
rainbow:
push %di
add %bp, %di
neg %bp
# 1 gradient strip
mov $40, %al
0:
mov $24, %bx
mov $12, %dx
call rect
add $4, %al
cmp $60, %al
jne 0b
#
pop %di
add $24, %di
loop rainbow

add %bp, %di
push %di

# star n sits at n*K - 4*ticks, and is only shown for 11 out of 64 frames
imul $-4, TICKS, %ax
mov $25, %cl
starloop:
add $0x9e37, %ax
mov %ax, %di
cmp $0x28, %al
ja 2f
mov $star1, %si
jp 1f
mov $star2, %si
1:
push %ax
call xsquares
pop %ax
2:
loop starloop

#
# tail
#

mov $3, %cl
mov $(92*320+100), %di
0:
mov $12, %bl
xor %ax, %ax
call square
add $(320*-8+4), %di
mov $25, %al
mov $4, %dl
call rect
add $(320*-8+-16), %di
sub %bp, %di
sub %bp, %di
loop 0b
pop %di

mov $data, %si

#
# sammish
#

call double_xslantedrect
call double_xslantedrect

#
# catface
#
add $(320*8-36), %di
mov TICKS, %al
dec %ax
or $0xfd, %al # coord (19,3) or (21,3): sways a quarter turn off the wave
call double_xslantedrect_al

mov $5, %cl
0:
call xsquares
loop 0b

#
# feet
#

mov $4, %cl
0:
lodsb
cbw
add %ax, %di
pusha
mov $foot, %si
call double_xslantedrect
popa
loop 0b

sti
hlt # next tick
mov $(0x3da), %dx
wait_for_retrace:
in %dx, %al
test $8, %al
jz wait_for_retrace
jmp nyan

xsquares:
lodsb
cbw
xchg %ax, %bx
lodsb
0:
xchg %ax, %dx
lodsb
cmp $4, %al
je some_ret
call load_coord_jump
xchg %ax, %dx
call square
jmp 0b

pitches: # notes 2..7: B C# D D# F# G#
.byte 105, 104, 247, 119, 70, 149
foot:
.byte 202, 2,8,12, 0,25

square:
mov %bx, %dx
rect:
push %cx
0:
push %di
mov %bx, %cx
rep stosb
pop %di
addw $320, %di
dec %dx
jne 0b
pop %cx
some_ret:
ret

# two notes per byte, high nibble first
.org pitches - 2 + 32 # where the xlat index expects it
melody:
.byte 0x66, 0x77, 0x55, 0x52, 0x43, 0x22, 0x22, 0x33
.byte 0x44, 0x43, 0x23, 0x56, 0x75, 0x63, 0x52, 0x32
.byte 0x55, 0x66, 0x75, 0x63, 0x52, 0x45, 0x43, 0x23
.byte 0x44, 0x23, 0x56, 0x35, 0x32, 0x33, 0x22, 0x33

# coord, steps, width, height, outline color, fill color
double_xslantedrect:
lodsb
double_xslantedrect_al:
call load_coord_jump
lodsb
cbw
xchg %ax, %cx
lodsb
xchg %ax, %bx
lodsb
xchg %ax, %dx
call 1f
# the fill is the same shape, 4 lines down, one step and 8 lines less
add $(320*4), %di
dec %cx
sub $8, %dl
1:
lodsb
pusha
0:
pusha
call rect
popa
sub $8, %dl
add $8, %bl
add $(320*4-4), %di
loop 0b
popa
ret

load_coord_jump: # byte -> ( x:[-10..21], y:[-4..3] ) -> x*4 + y*1280
aam $32 # ah = y, al = x
lea (%edi,%eax,4), %di # x*4 + y*1024
sub $0x15, %ah
mov $-40, %al
add %ax, %di # y*256 - 5160
ret

data:
.byte 106, 3,72,72, 0,89
.byte 172, 3,56,56, 60,60
.byte      4,40,40, 0,25 # coord is computed

.byte 16,25
.byte  40, 20, 4

.byte 8,65
.byte  225, 85, 4

.byte 8,0
.byte  1, 81, 4

.byte 4,15
.byte  67, 113, 4

.byte 4,0
.byte  32, 74, 74, 74, 75, 107, 139, 138, 113, 74, 75, 107, 139, 138, 138, 138, 197, 166, 138, 107, 107, 107, 107, 107, 107, 74, 103, 4

.byte -72, 20, 36, 24
star1:
.byte 4, 15
.byte 138, 10, 138, 167, 107, 110, 107, 167, 138 # 4
star2:
.byte 4, 15
.byte 42, 140, 171, 169, 136, 72, 41, 43, 4
