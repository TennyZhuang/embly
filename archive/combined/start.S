/* Identical Linux x86-64 entry for every six-function CLI.
   Read exactly one little-endian u64, return six u64s in the documented order.
   Exit 2 on bogus length or IO error. */
.intel_syntax noprefix
.text
.globl _start
.type _start,@function
_start:
 sub rsp,64
 mov rsi,rsp
 mov edx,9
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
 mov r12,[rsp]
 .set pos,0
 .irp name,sieve,heapsort,queens,collatz,matrix,mandel
 mov rdi,r12
 call PREFIX_\name
 mov [rsp+pos],rax
 .set pos,pos+8
 .endr
 mov rsi,rsp
 mov edx,48
 mov edi,1
.Lwrite:
 mov eax,1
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
 mov eax,60
 syscall
.size _start,.-_start
.section .note.GNU-stack,"",@progbits
