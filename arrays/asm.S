.intel_syntax noprefix
.section .text.sieve,"ax",@progbits

# Odd-only sieve. Byte i represents 2*i+1, zero for an unmarked candidate.
.p2align 4
.globl asm_sieve
.type asm_sieve,@function
asm_sieve:
 and edi,32767
 lea r8d,[rdi+32769]
 shr r8d,1
 # Probe each stack page, then clear the working set, rounded up to 256.
 mov ecx,8
.Lprobe:
 sub rsp,4096
 mov byte ptr [rsp],0
 dec ecx
 jne .Lprobe
 vpxor xmm0,xmm0,xmm0
 xor eax,eax
.Lclear:
 vmovdqu64 [rsp+rax],zmm0
 vmovdqu64 [rsp+rax+64],zmm0
 vmovdqu64 [rsp+rax+128],zmm0
 vmovdqu64 [rsp+rax+192],zmm0
 add eax,256
 cmp eax,r8d
 jb .Lclear
 lea r9,[rsp+r8]
 mov edx,3
.Lprime:
 mov eax,edx
 imul eax,edx
 shr eax,1
 cmp eax,r8d
 jae .Lreduce
 mov ecx,edx
 shr ecx,1
 cmp byte ptr [rsp+rcx],0
 jne .Lnext
 add rax,rsp
 lea rsi,[rdx+rdx*2]
 mov rdi,r9
 sub rdi,rsi
 cmp rax,rdi
 jae .Ltail
.p2align 4
.Lmark:
 mov byte ptr [rax],1
 mov byte ptr [rax+rdx],1
 mov byte ptr [rax+rdx*2],1
 mov byte ptr [rax+rsi],1
 lea rax,[rax+rdx*4]
 cmp rax,rdi
 jb .Lmark
 cmp rax,r9
 jae .Lnext
.Ltail:
 mov byte ptr [rax],1
 add rax,rdx
 cmp rax,r9
 jb .Ltail
.Lnext:
 add edx,2
 jmp .Lprime
.Lreduce:
 xor eax,eax
 vpxor xmm1,xmm1,xmm1
.Lsum:
 vpsadbw zmm2,zmm0,[rsp+rax]
 vpsadbw zmm3,zmm0,[rsp+rax+64]
 vpsadbw zmm4,zmm0,[rsp+rax+128]
 vpsadbw zmm5,zmm0,[rsp+rax+192]
 vpaddq zmm2,zmm2,zmm3
 vpaddq zmm4,zmm4,zmm5
 vpaddq zmm2,zmm2,zmm4
 vpaddq zmm1,zmm1,zmm2
 add eax,256
 cmp eax,r8d
 jb .Lsum
 vextracti64x4 ymm2,zmm1,1
 vpaddq ymm1,ymm1,ymm2
 vextracti128 xmm2,ymm1,1
 vpaddq xmm1,xmm1,xmm2
 vpshufd xmm2,xmm1,0xee
 vpaddq xmm1,xmm1,xmm2
 vmovd ecx,xmm1
 mov eax,r8d
 sub eax,ecx
 vzeroupper
 add rsp,32768
 ret
.size asm_sieve,.-asm_sieve

.section .note.GNU-stack,"",@progbits

.section .text.heapsort,"ax",@progbits
# 2048 unsigned 32-bit keys. One-based heap indices make the children 2*i,
# 2*i+1. Select the larger child with CMOV and ADC using the same carry.
.p2align 4
.globl asm_heapsort
.type asm_heapsort,@function
asm_heapsort:
 sub rsp,4096
 mov byte ptr [rsp],0
 sub rsp,4096
 movabs r8,6364136223846793005
 movabs r9,1442695040888963407
 xor eax,eax
.Lgenerate:
 imul rdi,r8
 add rdi,r9
 mov rcx,rdi
 shr rcx,32
 mov dword ptr [rsp+rax*4],ecx
 inc eax
 cmp eax,2048
 jne .Lgenerate
 mov r8d,1024
 mov r9d,2048
 jmp .Lbuild
.Lpop:
 mov eax,dword ptr [rsp]
 mov edi,dword ptr [rsp+r9*4-4]
 mov dword ptr [rsp+r9*4-4],eax
 dec r9d
 mov eax,1
 jmp .Ldown
.Lbuild:
 mov eax,r8d
 mov edi,dword ptr [rsp+rax*4-4]
 dec r8d
.p2align 4
.Ldown:
 lea ecx,[rax+rax]
 cmp ecx,r9d
 jae .Lone
 mov esi,dword ptr [rsp+rcx*4-4]
 mov edx,dword ptr [rsp+rcx*4]
 cmp esi,edx
 cmovb esi,edx
 adc ecx,0
 cmp esi,edi
 jbe .Lstore
 mov dword ptr [rsp+rax*4-4],esi
 mov eax,ecx
 jmp .Ldown
.Lone:
 ja .Lstore
 mov esi,dword ptr [rsp+rcx*4-4]
 cmp esi,edi
 jbe .Lstore
 mov dword ptr [rsp+rax*4-4],esi
 mov eax,ecx
.Lstore:
 mov dword ptr [rsp+rax*4-4],edi
 test r8d,r8d
 jnz .Lbuild
 cmp r9d,1
 ja .Lpop
 xor eax,eax
 mov ecx,1
.Lhash:
 mov edx,dword ptr [rsp+rcx*4-4]
 imul rdx,rcx
 add rax,rdx
 inc ecx
 cmp ecx,2049
 jne .Lhash
 add rsp,8192
 ret
.size asm_heapsort,.-asm_heapsort
