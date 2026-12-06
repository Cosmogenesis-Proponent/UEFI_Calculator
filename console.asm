; =====================================================================
; МОДУЛЬ ВЫВОДА НА ЭКРАН (UEFI ConOut)
; =====================================================================

; --- Вывод знакового 64-битного числа из RAX ---
print_int:
    push rdi
    sub rsp, 32

    lea rdi, [num_buf + 60]
    mov word [rdi], 0
    xor r9, r9                  ; Флаг отрицательного числа

    test rax, rax
    jns .convert_loop
    neg rax                     ; Корректно работает даже для минимального int64 (-2^63) при беззнаковом div ниже
    mov r9, 1

.convert_loop:
    xor rdx, rdx
    mov rcx, 10
    div rcx                     ; Беззнаковое деление (RDX:RAX / 10)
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

; --- Вывод UTF-16 строки из RDX ---
print_str:
    sub rsp, 40
    mov rcx, [con_out]
    call qword [rcx + 8]        ; ConOut->OutputString
    add rsp, 40
    ret
