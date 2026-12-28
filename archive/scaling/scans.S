/* AMD Zen 4, System V ABI. Every input has exactly 4096 readable bytes. */
.intel_syntax noprefix
.text

.section .rodata
.p2align 5
.Lnine: .fill 32,1,9
.Lminus48: .fill 16,1,208
.Llf: .fill 16,1,10
.text


.p2align 6
/* Four byte counters, each has at most 32 hits per lane, 128 after reduction. */
.globl asm_lines
.type asm_lines,@function
asm_lines:
 vbroadcasti128 ymm8,[rip+.Llf]
 vpxor xmm0,xmm0,xmm0
 vpxor xmm1,xmm1,xmm1
 vpxor xmm2,xmm2,xmm2
 vpxor xmm3,xmm3,xmm3
 lea rsi,[rdi+4096]
 .p2align 4
1:
 vpcmpeqb ymm9,ymm8,[rdi+0]
 vpsubb ymm0,ymm0,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+32]
 vpsubb ymm1,ymm1,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+64]
 vpsubb ymm2,ymm2,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+96]
 vpsubb ymm3,ymm3,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+128]
 vpsubb ymm0,ymm0,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+160]
 vpsubb ymm1,ymm1,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+192]
 vpsubb ymm2,ymm2,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+224]
 vpsubb ymm3,ymm3,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+256]
 vpsubb ymm0,ymm0,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+288]
 vpsubb ymm1,ymm1,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+320]
 vpsubb ymm2,ymm2,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+352]
 vpsubb ymm3,ymm3,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+384]
 vpsubb ymm0,ymm0,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+416]
 vpsubb ymm1,ymm1,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+448]
 vpsubb ymm2,ymm2,ymm9
 vpcmpeqb ymm9,ymm8,[rdi+480]
 add rdi,512
 vpsubb ymm3,ymm3,ymm9
 cmp rdi,rsi
 jne 1b
 vpaddb ymm0,ymm0,ymm2
 vpaddb ymm1,ymm1,ymm3
 vpaddb ymm0,ymm0,ymm1
 vpxor xmm1,xmm1,xmm1
 vpsadbw ymm0,ymm1,ymm0
 vextracti128 xmm1,ymm0,1
 vpaddq xmm0,xmm0,xmm1
 vpshufd xmm1,xmm0,0xee
 vpaddq xmm0,xmm0,xmm1
 vmovq rax,xmm0
 vzeroupper
 ret
.size asm_lines,.-asm_lines

.p2align 6
/* Eight VNNI accumulators use signed ones. The full sum fits in 20 bits. */
.globl asm_sum
.type asm_sum,@function
asm_sum:
 vpxor xmm0,xmm0,xmm0
 vpxor xmm1,xmm1,xmm1
 vpxor xmm2,xmm2,xmm2
 vpxor xmm3,xmm3,xmm3
 vpxor xmm4,xmm4,xmm4
 vpxor xmm5,xmm5,xmm5
 vpxor xmm6,xmm6,xmm6
 vpxor xmm7,xmm7,xmm7
 mov eax,1
 vpbroadcastb zmm8,eax
 lea rsi,[rdi+4096]
1:
 vmovdqu64 zmm9,[rdi+0]
 vpdpbusd zmm0,zmm9,zmm8
 vmovdqu64 zmm9,[rdi+64]
 vpdpbusd zmm1,zmm9,zmm8
 vmovdqu64 zmm9,[rdi+128]
 vpdpbusd zmm2,zmm9,zmm8
 vmovdqu64 zmm9,[rdi+192]
 vpdpbusd zmm3,zmm9,zmm8
 vmovdqu64 zmm9,[rdi+256]
 vpdpbusd zmm4,zmm9,zmm8
 vmovdqu64 zmm9,[rdi+320]
 vpdpbusd zmm5,zmm9,zmm8
 vmovdqu64 zmm9,[rdi+384]
 vpdpbusd zmm6,zmm9,zmm8
 vmovdqu64 zmm9,[rdi+448]
 add rdi,512
 vpdpbusd zmm7,zmm9,zmm8
 cmp rdi,rsi
 jne 1b
 vpaddd zmm0,zmm0,zmm4
 vpaddd zmm1,zmm1,zmm5
 vpaddd zmm2,zmm2,zmm6
 vpaddd zmm3,zmm3,zmm7
 vpaddd zmm0,zmm0,zmm2
 vpaddd zmm1,zmm1,zmm3
 vpaddd zmm0,zmm0,zmm1
 vextracti64x4 ymm1,zmm0,1
 vpaddd ymm0,ymm1,ymm0
 vextracti128 xmm1,ymm0,1
 vpaddd xmm0,xmm0,xmm1
 vpshufd xmm1,xmm0,0xee
 vpaddd xmm0,xmm0,xmm1
 vpshufd xmm1,xmm0,0x55
 vpaddd xmm0,xmm0,xmm1
 vmovd eax,xmm0
 vzeroupper
 ret
.size asm_sum,.-asm_sum

.p2align 6
/* Seed minima from the first vector group. Only rescan for an offset on a hit. */
.globl asm_nul
.type asm_nul,@function
asm_nul:
 mov rdx,rdi
 lea rsi,[rdi+4096]
 vmovdqu64 ymm0,[rdi+0]
 /* The short-input path in Blood's find_byte uses VPTESTNMB and TZCNT.
    Check the first vector while seeding the fast no-match path. */
 vptestnmb k1,ymm0,ymm0
 kortestd k1,k1
 jnz .Lfirst
 vmovdqu64 ymm1,[rdi+32]
 vmovdqu64 ymm2,[rdi+64]
 vmovdqu64 ymm3,[rdi+96]
 vmovdqu64 ymm4,[rdi+128]
 vmovdqu64 ymm5,[rdi+160]
 vmovdqu64 ymm6,[rdi+192]
 vmovdqu64 ymm7,[rdi+224]
 add rdi,256
 .p2align 4
1:
 vpminub ymm0,ymm0,[rdi+0]
 vpminub ymm1,ymm1,[rdi+32]
 vpminub ymm2,ymm2,[rdi+64]
 vpminub ymm3,ymm3,[rdi+96]
 vpminub ymm4,ymm4,[rdi+128]
 vpminub ymm5,ymm5,[rdi+160]
 vpminub ymm6,ymm6,[rdi+192]
 vpminub ymm7,ymm7,[rdi+224]
 add rdi,256
 cmp rdi,rsi
 jne 1b
 vpminub ymm0,ymm0,ymm4
 vpminub ymm1,ymm1,ymm5
 vpminub ymm2,ymm2,ymm6
 vpminub ymm3,ymm3,ymm7
 vpminub ymm0,ymm0,ymm2
 vpminub ymm1,ymm1,ymm3
 vpminub ymm0,ymm0,ymm1
 mov eax,4096
 vptestnmb k1,ymm0,ymm0
 kortestd k1,k1
 jnz 2f
 vzeroupper
 ret
2:
 mov eax,32
 vpxor xmm0,xmm0,xmm0
3:
 vpcmpeqb k1,ymm0,[rdx+rax]
 kortestd k1,k1
 jnz 4f
 add eax,32
 cmp eax,4096
 jne 3b
 vzeroupper
 ret
4:
 kmovd ecx,k1
 tzcnt ecx,ecx
 add eax,ecx
 vzeroupper
 ret
.Lfirst:
 kmovd eax,k1
 tzcnt eax,eax
 vzeroupper
 ret
.size asm_nul,.-asm_nul

.p2align 6
/* Bias each byte by -48 modulo 256. All digits iff the maximum is at most 9. */
.globl asm_digits
.type asm_digits,@function
asm_digits:
 vpxor xmm0,xmm0,xmm0
 vpxor xmm1,xmm1,xmm1
 vpxor xmm2,xmm2,xmm2
 vpxor xmm3,xmm3,xmm3
 vbroadcasti128 ymm8,[rip+.Lminus48]
 vpaddb ymm9,ymm8,[rdi]
 vpcmpnleub k1,ymm9,[rip+.Lnine]
 kortestd k1,k1
 jnz .Ldigit_bad
 lea rsi,[rdi+4096]
 .p2align 4
1:
 vpaddb ymm9,ymm8,[rdi+0]
 vpaddb ymm10,ymm8,[rdi+32]
 vpaddb ymm11,ymm8,[rdi+64]
 vpaddb ymm12,ymm8,[rdi+96]
 vpmaxub ymm0,ymm0,ymm9
 vpmaxub ymm1,ymm1,ymm10
 vpmaxub ymm2,ymm2,ymm11
 vpmaxub ymm3,ymm3,ymm12
 vpaddb ymm9,ymm8,[rdi+128]
 vpaddb ymm10,ymm8,[rdi+160]
 vpaddb ymm11,ymm8,[rdi+192]
 vpaddb ymm12,ymm8,[rdi+224]
 vpmaxub ymm0,ymm0,ymm9
 vpmaxub ymm1,ymm1,ymm10
 vpmaxub ymm2,ymm2,ymm11
 add rdi,256
 vpmaxub ymm3,ymm3,ymm12
 cmp rdi,rsi
 jne 1b
 vpmaxub ymm0,ymm0,ymm2
 vpmaxub ymm1,ymm1,ymm3
 vpmaxub ymm0,ymm0,ymm1
 vpcmpnleub k1,ymm0,[rip+.Lnine]
 xor eax,eax
 kortestd k1,k1
 setz al
 vzeroupper
 ret
.Ldigit_bad:
 xor eax,eax
 vzeroupper
 ret
.size asm_digits,.-asm_digits

.p2align 6
/* OR together all high bits. Three-way OR is ternary truth table 0xfe. */
.globl asm_ascii
.type asm_ascii,@function
asm_ascii:
 vmovdqu ymm0,[rdi]
 vpmovmskb ecx,ymm0
 test ecx,ecx
 jnz .Lascii_bad
 vpxor xmm1,xmm1,xmm1
 vpxor xmm2,xmm2,xmm2
 vpxor xmm3,xmm3,xmm3
 vpxor xmm4,xmm4,xmm4
 vpxor xmm5,xmm5,xmm5
 vpxor xmm6,xmm6,xmm6
 vpxor xmm7,xmm7,xmm7
 lea rsi,[rdi+4096]
 .p2align 4
1:
 vpor ymm0,ymm0,[rdi+0]
 vpor ymm1,ymm1,[rdi+32]
 vpor ymm2,ymm2,[rdi+64]
 vpor ymm3,ymm3,[rdi+96]
 vpor ymm4,ymm4,[rdi+128]
 vpor ymm5,ymm5,[rdi+160]
 vpor ymm6,ymm6,[rdi+192]
 vpor ymm7,ymm7,[rdi+224]
 add rdi,256
 cmp rdi,rsi
 jne 1b
 vpternlogq ymm0,ymm1,ymm2,254
 vpternlogq ymm3,ymm4,ymm5,254
 vpor ymm6,ymm6,ymm7
 vpternlogq ymm0,ymm3,ymm6,254
 xor eax,eax
 vpmovmskb ecx,ymm0
 test ecx,ecx
 setz al
 vzeroupper
 ret
.Lascii_bad:
 xor eax,eax
 vzeroupper
 ret
.size asm_ascii,.-asm_ascii

.section .note.GNU-stack,"",@progbits
