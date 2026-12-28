.intel_syntax noprefix
.section .rodata
.p2align 4
/* LCG state after j steps = pow[j]*seed + add[j] modulo 2^32.
   GAS computes these 16 coefficient pairs at assembly time. */
.Lpow:
.set mul,1
.rept 16
 .set mul,(mul*1664525)&0xffffffff
 .long mul
.endr
.Ladd:
.set incs,0
.rept 16
 .set incs,(incs*1664525+1013904223)&0xffffffff
 .long incs
.endr
.text
.p2align 4
.globl asm_matrix
.type asm_matrix,@function
asm_matrix:
 mov r11,rsp
 and rsp,-64
 sub rsp,32768
 mov rax,rsp
 lea rcx,[rsp+32768]
 /* Blood unrolled independent LCG lanes. Run those 16 states in parallel. */
 vpbroadcastd zmm0,edi
 vpmulld zmm0,zmm0,[rip+.Lpow]
 vpaddd zmm0,zmm0,[rip+.Ladd]
 vpbroadcastd zmm1,DWORD PTR [rip+.Lpow+60]
 vpbroadcastd zmm2,DWORD PTR [rip+.Ladd+60]
.Lgen:
 vpsrld zmm3,zmm0,24
 vmovdqa64 [rax],zmm3
 vpmulld zmm0,zmm0,zmm1
 vpaddd zmm0,zmm0,zmm2
 add rax,64
 cmp rax,rcx
 jne .Lgen
 /* A and B have unsigned 8-bit values stored as 32-bit words. Each
    VNNI signed word dot adds a*b + 0*0 per lane with no saturation. */
 mov rdi,rsp
 vmovdqu64 zmm28,[rip+lanes]
 mov eax,16
 vpbroadcastd zmm29,eax
 vpxord zmm30,zmm30,zmm30
 vpxord zmm31,zmm31,zmm31
.Lrows:
 .irp n,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
 vpxor xmm\n,xmm\n,xmm\n
 .endr
 lea rsi,[rsp+16384]
.Lk:
 vmovdqa64 zmm16,[rsi]
 vmovdqa64 zmm17,[rsi+64]
 vmovdqa64 zmm18,[rsi+128]
 vmovdqa64 zmm19,[rsi+192]
 vpbroadcastd zmm20,DWORD PTR [rdi]
 vpbroadcastd zmm21,DWORD PTR [rdi+256]
 vpbroadcastd zmm22,DWORD PTR [rdi+512]
 vpbroadcastd zmm23,DWORD PTR [rdi+768]
 vpdpwssd zmm0,zmm20,zmm16
 vpdpwssd zmm1,zmm20,zmm17
 vpdpwssd zmm2,zmm20,zmm18
 vpdpwssd zmm3,zmm20,zmm19
 vpdpwssd zmm4,zmm21,zmm16
 vpdpwssd zmm5,zmm21,zmm17
 vpdpwssd zmm6,zmm21,zmm18
 vpdpwssd zmm7,zmm21,zmm19
 vpdpwssd zmm8,zmm22,zmm16
 vpdpwssd zmm9,zmm22,zmm17
 vpdpwssd zmm10,zmm22,zmm18
 vpdpwssd zmm11,zmm22,zmm19
 vpdpwssd zmm12,zmm23,zmm16
 vpdpwssd zmm13,zmm23,zmm17
 vpdpwssd zmm14,zmm23,zmm18
 vpdpwssd zmm15,zmm23,zmm19
 add rdi,4
 add rsi,256
 cmp rsi,rcx
 jne .Lk
 /* Weight every matrix element by its 1-based position. */
 .irp n,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
 vmovdqa64 [rdi-256+64*\n],zmm\n
 .endr
 /* The four A rows just consumed now hold the four output rows. */
 lea rax,[rdi-256]
 lea rdx,[rdi+768]
.Lfold:
 vmovdqa64 zmm23,[rax]
 vpmuludq zmm24,zmm23,zmm28
 vpsrlq zmm25,zmm23,32
 vpsrlq zmm26,zmm28,32
 vpmuludq zmm25,zmm25,zmm26
 vpaddq zmm30,zmm30,zmm24
 vpaddq zmm31,zmm31,zmm25
 vpaddd zmm28,zmm28,zmm29
 add rax,64
 cmp rax,rdx
 jne .Lfold
 add rdi,768
 lea rdx,[rsp+16384]
 cmp rdi,rdx
 jne .Lrows
 vpaddq zmm30,zmm30,zmm31
 vextracti64x4 ymm1,zmm30,1
 vpaddq ymm0,ymm1,ymm30
 vextracti128 xmm1,ymm0,1
 vpaddq xmm0,xmm0,xmm1
 vpshufd xmm1,xmm0,0xee
 vpaddq xmm0,xmm0,xmm1
 vmovq rax,xmm0
 vzeroupper
 mov rsp,r11
 ret
.size asm_matrix,.-asm_matrix
.section .note.GNU-stack,"",@progbits
