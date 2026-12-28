/* System V x86-64, AVX-512F. A tile is four rows of eight pixels.
   zmm0 = x origin, zmm1 = cx, zmm2:zmm5 = cy, zmm6 = 4,
   zmm7 = total, zmm8 = -1. zmm9:28 hold x, y, xx, yy, xy.
   All coordinates and strides are exact multiples of 1/2048.
   Keep the same rounding points as the scalar iteration. */
.intel_syntax noprefix
.section .rodata
.p2align 4
.Lcols:
.double -2.125,-2.11328125,-2.1015625,-2.08984375
.double -2.078125,-2.06640625,-2.0546875,-2.04296875
.Ldxseed: .double 0.0009765625
.Ldyseed: .double 0.00048828125
.Lyorigin: .double -1.1875
.L4: .double 4.0
.Lrow: .double 0.01171875
.Lrow4: .double 0.046875
.Lcol8: .double 0.09375
.text
.globl asm_mandel
.type asm_mandel,@function
.p2align 4
asm_mandel:
 movzx eax,dil
 shr edi,8
 movzx edi,dil
 vxorpd xmm0,xmm0,xmm0
 vcvtsi2sd xmm0,xmm0,eax
 vmulsd xmm0,xmm0,[rip+.Ldxseed]
 vbroadcastsd zmm0,xmm0
 vaddpd zmm0,zmm0,[rip+.Lcols]
 vxorpd xmm2,xmm2,xmm2
 vcvtsi2sd xmm2,xmm2,edi
 vmulsd xmm2,xmm2,[rip+.Ldyseed]
 vaddsd xmm2,xmm2,[rip+.Lyorigin]
 vbroadcastsd zmm2,xmm2
 vbroadcastsd zmm6,[rip+.L4]
 vpxor xmm7,xmm7,xmm7
 vpternlogd zmm8,zmm8,zmm8,255
 vbroadcastsd zmm29,[rip+.Lrow]
 vbroadcastsd zmm30,[rip+.Lrow4]
 vbroadcastsd zmm31,[rip+.Lcol8]
 mov edx,48
.Lrows:
 vaddpd zmm3,zmm2,zmm29
 vaddpd zmm4,zmm3,zmm29
 vaddpd zmm5,zmm4,zmm29
 vmovapd zmm1,zmm0
 mov ecx,32
.Lcols_loop:
 .irp r,9,10,11,12,13,14,15,16
 vpxord zmm\r,zmm\r,zmm\r
 .endr
 .irp k,1,2,3,4
 kxnorw k\k,k\k,k\k
 .endr
 mov eax,100
 .p2align 4
.Liters:
 /* Compute xx, yy, xy for all four independent rows, then form sums. */
 .macro mandel_products x,y,xx,yy,xy
 vmulpd zmm\xx,zmm\x,zmm\x
 vmulpd zmm\yy,zmm\y,zmm\y
 vmulpd zmm\xy,zmm\x,zmm\y
 .endm
 mandel_products 9,13,17,21,25
 mandel_products 10,14,18,22,26
 mandel_products 11,15,19,23,27
 mandel_products 12,16,20,24,28
 .macro mandel_pairs x,y,xx,yy,xy,cy,k
 vaddpd zmm\x,zmm\xx,zmm\yy
 vsubpd zmm\xx,zmm\xx,zmm\yy
 vaddpd zmm\xy,zmm\xy,zmm\xy
 .endm
 mandel_pairs 9,13,17,21,25,2,1
 mandel_pairs 10,14,18,22,26,3,2
 mandel_pairs 11,15,19,23,27,4,3
 mandel_pairs 12,16,20,24,28,5,4
 /* Clearing a mask bit is permanent. Count only live lanes, zero dead ones. */
 .macro mandel_step x,y,xx,yy,xy,cy,k
 vcmplepd k\k{k\k},zmm\x,zmm6
 vaddpd zmm\x{k\k}{z},zmm\xx,zmm1
 vaddpd zmm\y{k\k}{z},zmm\xy,zmm\cy
 vpsubq zmm7{k\k},zmm7,zmm8
 .endm
 mandel_step 9,13,17,21,25,2,1
 mandel_step 10,14,18,22,26,3,2
 mandel_step 11,15,19,23,27,4,3
 mandel_step 12,16,20,24,28,5,4
 korw k5,k1,k2
 korw k6,k3,k4
 kortestw k5,k6
 jz .Ldone
 dec eax
 jne .Liters
.Ldone:
 vaddpd zmm1,zmm1,zmm31
 dec ecx
 jne .Lcols_loop
 vaddpd zmm2,zmm2,zmm30
 dec edx
 jne .Lrows
 vextracti64x4 ymm1,zmm7,1
 vpaddq ymm0,ymm1,ymm7
 vextracti128 xmm1,ymm0,1
 vpaddq xmm0,xmm0,xmm1
 vpshufd xmm1,xmm0,0xee
 vpaddq xmm0,xmm0,xmm1
 vmovq rax,xmm0
 vzeroupper
 ret
 .purgem mandel_products
 .purgem mandel_pairs
 .purgem mandel_step
.size asm_mandel,.-asm_mandel
.section .note.GNU-stack,"",@progbits
