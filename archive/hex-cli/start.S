/* System V, Linux x86-64. Link the same input loop with each bare validator. */
.intel_syntax noprefix
.text
.globl _start
.type _start,@function
_start:
 sub rsp,4160
 mov rsi,rsp
 mov edx,4097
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
 mov edi,2
 jmp .Lexit
.Lerr:
 cmp eax,-4
 je .Lread
 jmp .Lbad
.Lend:
 cmp edx,1
 jne .Lbad
 mov rdi,rsp
 call validate
 xor eax,1
 mov edi,eax
.Lexit:
 mov eax,60
 syscall
.size _start,.-_start
.section .note.GNU-stack,"",@progbits
