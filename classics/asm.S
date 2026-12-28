.intel_syntax noprefix
.section .text.queens,"ax",@progbits

/* Ten queens. edx = unused columns, esi/edi = diagonal attacks, ecx = choices.
   Preserve BLSI/BLSR from both compilers but expand the nine decision levels.
   Each level owns a 16-byte slot, eight of them in the SysV red zone. No calls, no frame per child. */
.macro search depth
 test ecx,ecx
 jz .Ldone\@
 mov [rsp-128+16*\depth],edx
 mov [rsp-128+16*\depth+4],esi
 mov [rsp-128+16*\depth+8],edi
.Ltry\@:
 mov [rsp-128+16*\depth+12],ecx
 blsi eax,ecx
 xor edx,eax
 or esi,eax
 or edi,eax
 add esi,esi
 shr edi,1
 mov ecx,esi
 or ecx,edi
 andn ecx,ecx,edx
 .if \depth < 8
 search %(\depth+1)
 .else
 # Nine placed, so ecx is either empty or a single legal last position.
 cmp ecx,1
 sbb r8d,-1
 .endif
 blsr ecx,DWORD PTR [rsp-128+16*\depth+12]
 jz .Ldone\@
 mov edx,[rsp-128+16*\depth]
 mov esi,[rsp-128+16*\depth+4]
 mov edi,[rsp-128+16*\depth+8]
 jmp .Ltry\@
.Ldone\@:
.endm
.altmacro
.p2align 4
.globl asm_queens
.type asm_queens,@function
asm_queens:
 mov rdx,rdi
 movabs rax,0xcccccccccccccccd
 mulx rax,rax,rax
 shr eax,3
 imul eax,eax,10
 sub edi,eax
 mov ecx,1023
 btc ecx,edi
 mov edx,1023
 xor esi,esi
 xor edi,edi
 xor r8d,r8d
 sub rsp,16
 search 0
 mov eax,r8d
 add rsp,16
 ret
.size asm_queens,.-asm_queens
.noaltmacro

.section .rodata
.p2align 4
.globl lanes
lanes:
 .byte 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16
.section .text.collatz,"ax",@progbits
.macro step x,active,count
 # Only values above 1 enter a step. Completed lanes drift to zero.
 vpcmpud \active,\x,zmm0,6
 vptestmd k6{\active},\x,zmm0
 vpaddd zmm16,\x,\x
 vpaddd zmm17,\x,zmm0
 vpsrld \x,\x,1
 vpaddd \x{k6},zmm16,zmm17
 vpaddd \count{\active},\count,zmm0
.endm
.p2align 4
.globl asm_collatz
.type asm_collatz,@function
asm_collatz:
 # Both compilers lower seed % 1000 to high-half multiplication.
 mov rdx,rdi
 shr rdx,3
 movabs rax,0x20c49ba5e353f7cf
 mulx rax,rax,rax
 shr rax,4
 imul eax,eax,1000
 sub edi,eax
 vpbroadcastd zmm7,edi
 vpmovzxbd zmm6,[rip+lanes]
 vpaddd zmm7,zmm7,zmm6
 mov eax,16
 vpbroadcastd zmm6,eax
 mov eax,1
 vpbroadcastd zmm0,eax
 vpxor xmm8,xmm8,xmm8
 vpxor xmm9,xmm9,xmm9
 vpxor xmm10,xmm10,xmm10
 vpxor xmm11,xmm11,xmm11
 vpxor xmm12,xmm12,xmm12
 mov ecx,125
.Lbatch:
 vmovdqa64 zmm1,zmm7
 vpaddd zmm2,zmm1,zmm6
 vpaddd zmm3,zmm2,zmm6
 vpaddd zmm4,zmm3,zmm6
 vpaddd zmm5,zmm4,zmm6
 vpaddd zmm7,zmm5,zmm6
 .p2align 5
.Lstep:
 step zmm1,k1,zmm8
 step zmm2,k2,zmm9
 step zmm3,k3,zmm10
 step zmm4,k4,zmm11
 step zmm5,k5,zmm12
 korw k1,k1,k2
 korw k3,k3,k4
 korw k1,k1,k5
 kortestw k1,k3
 jnz .Lstep
 dec ecx
 jnz .Lbatch
 vpaddd zmm8,zmm8,zmm9
 vpaddd zmm10,zmm10,zmm11
 vpaddd zmm8,zmm8,zmm12
 vpaddd zmm8,zmm8,zmm10
 vextracti64x4 ymm1,zmm8,1
 vpaddd ymm0,ymm1,ymm8
 vextracti128 xmm1,ymm0,1
 vpaddd xmm0,xmm0,xmm1
 vpshufd xmm1,xmm0,0xee
 vpaddd xmm0,xmm0,xmm1
 vpshufd xmm1,xmm0,0x55
 vpaddd xmm0,xmm0,xmm1
 vmovd eax,xmm0
 vzeroupper
 ret
.size asm_collatz,.-asm_collatz
.section .note.GNU-stack,"",@progbits
