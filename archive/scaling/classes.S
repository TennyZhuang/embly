.intel_syntax noprefix
.section .rodata
.p2align 6
.Lhex:
# Valid ASCII hexadecimal bytes are distinct modulo 64.
# For unused indices, the sentinel never hashes to its own index.
.byte 255
.ascii "ABCDEF"
.zero 26
.ascii "abcdef"
.zero 9
.ascii "0123456789"
.zero 6
.Lws:
# Indexed by low nibble. A high bit makes VPSHUFB return zero,
# which correctly compares unequal for every non-ASCII byte.
.byte 32,0,0,0,0,0,0,0,0,9,10,11,12,13,0,0
.text
.macro begin name
.p2align 6
.globl asm_\name
.type asm_\name,@function
asm_\name:
 vpxor xmm1,xmm1,xmm1
 vpxor xmm2,xmm2,xmm2
 vpxor xmm3,xmm3,xmm3
 vpxor xmm4,xmm4,xmm4
 lea rdx,[rdi+4096]
.endm
.macro end name
 vzeroupper
 ret
.size asm_\name,.-asm_\name
.endm
# Like rustc's SIMD schedule, issue batches of four loads.
# Keep four unrelated reductions instead of a single serial dependency.
.macro load4 offset
 vmovdqu64 zmm8,[rdi+\offset]
 vmovdqu64 zmm9,[rdi+\offset+64]
 vmovdqu64 zmm10,[rdi+\offset+128]
 vmovdqu64 zmm11,[rdi+\offset+192]
.endm

begin hex
 vmovdqa64 zmm0,[rip+.Lhex]
 /* Probe the first vector. On success rescan it with aligned groups. */
 vmovdqu64 zmm8,[rdi]
 vpermb zmm16,zmm8,zmm0
 vpcmpneqb k1,zmm8,zmm16
 kortestq k1,k1
 jnz .Lhex_bad
 .p2align 5
.Lhex_loop:
 .irp base,0,256
 load4 \base
 vpermb zmm16,zmm8,zmm0
 vpermb zmm17,zmm9,zmm0
 vpermb zmm18,zmm10,zmm0
 vpermb zmm19,zmm11,zmm0
 # Each accumulator ORs in (input XOR table[input & 63]).
 vpternlogd zmm1,zmm8,zmm16,0xf6
 vpternlogd zmm2,zmm9,zmm17,0xf6
 vpternlogd zmm3,zmm10,zmm18,0xf6
 vpternlogd zmm4,zmm11,zmm19,0xf6
 .endr
 add rdi,512
 cmp rdi,rdx
 jne .Lhex_loop
 vporq zmm1,zmm1,zmm3
 vporq zmm2,zmm2,zmm4
 vporq zmm1,zmm1,zmm2
 vptestmd k1,zmm1,zmm1
 xor eax,eax
 kortestw k1,k1
 setz al
 vzeroupper
 ret
.Lhex_bad:
 xor eax,eax
 end hex

begin space
 vbroadcasti32x4 zmm0,[rip+.Lws]
 vpternlogd zmm6,zmm6,zmm6,0xff
 .p2align 5
.Lws_loop:
 load4 0
 vpshufb zmm16,zmm0,zmm8
 vpshufb zmm17,zmm0,zmm9
 vpshufb zmm18,zmm0,zmm10
 vpshufb zmm19,zmm0,zmm11
 vpcmpeqb k1,zmm8,zmm16
 vpcmpeqb k2,zmm9,zmm17
 vpcmpeqb k3,zmm10,zmm18
 vpcmpeqb k4,zmm11,zmm19
 # Subtract -1 only in matching lanes, no mask-to-vector conversion.
 vpsubb zmm1{k1},zmm1,zmm6
 vpsubb zmm2{k2},zmm2,zmm6
 vpsubb zmm3{k3},zmm3,zmm6
 vpsubb zmm4{k4},zmm4,zmm6
 add rdi,256
 cmp rdi,rdx
 jne .Lws_loop
 # 16 per lane for each counter, at most 64 after combining.
 vpaddb zmm1,zmm1,zmm3
 vpaddb zmm2,zmm2,zmm4
 vpaddb zmm1,zmm1,zmm2
 vpxor xmm2,xmm2,xmm2
 vpsadbw zmm1,zmm1,zmm2
 vextracti64x4 ymm2,zmm1,1
 vpaddq ymm1,ymm1,ymm2
 vextracti128 xmm2,ymm1,1
 vpaddq xmm1,xmm1,xmm2
 vpshufd xmm2,xmm1,0xee
 vpaddq xmm1,xmm1,xmm2
 vmovq rax,xmm1
 end space
.section .note.GNU-stack,"",@progbits
