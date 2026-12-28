/* Identical Linux x86-64 entry for every single-function CLI.
   Read exactly one little-endian u64, return one little-endian u64.
   Exit 2 on bogus length or IO error. */
.intel_syntax noprefix
.text
.globl _start
.type _start,@function
_start:
 push rax
 push rax
 mov rsi,rsp
 push 9
 pop rdx
 xor edi,edi
.Lread:
 xor eax,eax
 syscall
 test eax,eax
 jz .Lend
 js .Lerr
 add rsi,rax
 sub edx,eax
 jnz .Lread
.Lbad:
 push 2
 pop rdi
 jmp .Lexit
.Lerr:
 cmp eax,-4
 je .Lread
 jmp .Lbad
.Lend:
 dec edx
 jne .Lbad
 mov rdi,[rsp]
 call KERNEL
 push rax
 mov rsi,rsp
 push 8
 pop rdx
 push 1
 pop rdi
.Lwrite:
 push 1
 pop rax
 syscall
 cmp eax,-4
 je .Lwrite
 test eax,eax
 jle .Lbad
 add rsi,rax
 sub edx,eax
 jnz .Lwrite
 xor edi,edi
.Lexit:
 push 60
 pop rax
 syscall
.size _start,.-_start
.section .note.GNU-stack,"",@progbits
