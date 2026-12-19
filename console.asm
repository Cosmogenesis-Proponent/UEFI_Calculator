; =====================================================================
; МОДУЛЬ ВЫВОДА НА ЭКРАН (UEFI ConOut)
; =====================================================================

print_int:
    push rdi
    sub rsp, 32

    lea rdi, [num_buf + 60]
    mov word [rdi], 0
    xor r9, r9

    test rax, rax
    jns .convert_loop
    neg rax
    mov r9, 1

.convert_loop:
    xor rdx, rdx
    mov rcx, 10
    div rcx
    add dl, '0'
    sub rdi, 2
    mov [rdi], dx
    test rax, rax
    jnz .convert_loop

    test r9, r9
    jz .print_now
    sub rdi, 2
    mov word [rdi], '-'

.print_now:
    mov rdx, rdi
    call print_str
    add rsp, 32
    pop rdi
    ret

print_str:
    sub rsp, 40
    mov rcx, [con_out]
    call qword [rcx + 8]        ; ConOut->OutputString
    add rsp, 40
    ret
