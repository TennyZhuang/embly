.intel_syntax noprefix
.text
/* Throughput reference. Only the return value is constant. The loads
   are written here directly. No compiler can eliminate or combine them. */
.p2align 6
.globl asm_load
.type asm_load,@function
asm_load:
 lea rsi,[rdi+4096]
1:
 .irp n,0,1,2,3,4,5,6,7
 vmovdqu ymm\n,[rdi+32*\n]
 .endr
 add rdi,256
 cmp rdi,rsi
 jne 1b
 vzeroupper
 mov eax,1
 ret
.size asm_load,.-asm_load
.p2align 6
.globl asm_empty
.type asm_empty,@function
asm_empty:
 mov eax,1
 ret
.size asm_empty,.-asm_empty
.section .note.GNU-stack,"",@progbits
