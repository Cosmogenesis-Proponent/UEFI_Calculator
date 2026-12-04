format pe64 dll efi
entry main

section '.text' code executable readable

main:
    sub rsp, 56                 ; Выравнивание стека (56 + 8 = 64, кратно 16) + shadow space
    mov [sys_table], rdx
    mov rax, [rdx + 48]         ; SystemTable->ConIn
    mov [con_in], rax
    mov rax, [rdx + 64]         ; SystemTable->ConOut
    mov [con_out], rax

    ; Очищаем экран и ставим ярко-белый цвет текста
    mov rcx, [con_out]
    mov rdx, 0x0F
    call qword [rcx + 40]       ; SetAttribute
    mov rcx, [con_out]
    call qword [rcx + 48]       ; ClearScreen

calc_loop:
    lea rdx, [prompt_msg]
    call print_str

    call read_line              ; Читаем строку в input_buf (RAX = 1 если нажали Esc)
    test rax, rax
    jnz .exit_efi

    lea rsi, [input_buf]        ; RSI = указатель на текущий символ в строке
    xor r15, r15                ; R15 = код ошибки (0 = ок, 1 = синтаксис, 2 = деление на 0)

    call skip_spaces
    cmp word [rsi], 0           ; Если строка пустая, просто переводим строку и повторяем
    je .empty_line

    call parse_expr             ; Вычисляем выражение с учётом приоритетов -> RAX

    test r15, r15               ; Была ли ошибка при вычислении?
    jnz .handle_error

    call skip_spaces
    cmp word [rsi], 0           ; Должны дойти строго до конца строки
    jne .syntax_err

    push rax                    ; Сохраняем результат перед выводом ' = '
    sub rsp, 8                  ; Выравниваем стек перед call (push rax = 8 байт + sub 8 = 16)
    lea rdx, [eq_msg]
    call print_str
    add rsp, 8
    pop rax

    call print_int              ; Выводим результат
    lea rdx, [newline_msg]
    call print_str
    jmp calc_loop

.empty_line:
    lea rdx, [newline_msg]
    call print_str
    jmp calc_loop

.handle_error:
    cmp r15, 2
    je .div_zero_err
.syntax_err:
    lea rdx, [err_syntax_msg]
    call print_str
    jmp calc_loop
.div_zero_err:
    lea rdx, [err_zero_msg]
    call print_str
    jmp calc_loop

.exit_efi:
    xor rax, rax                ; EFI_SUCCESS
    add rsp, 56
    ret

; =====================================================================
; ПАРСЕР ВЫРАЖЕНИЙ С ПРИОРИТЕТОМ ОПЕРАЦИЙ (Рекурсивный спуск)
; =====================================================================

parse_expr:
    push rbx
    sub rsp, 32

    call parse_term
    test r15, r15
    jnz .done
    mov rbx, rax

.loop:
    call skip_spaces
    movzx rcx, word [rsi]
    cmp cx, '+'
    je .is_add
    cmp cx, '-'
    je .is_sub
    jmp .finish

.is_add:
    add rsi, 2
    call parse_term
    test r15, r15
    jnz .done
    add rbx, rax
    jmp .loop

.is_sub:
    add rsi, 2
    call parse_term
    test r15, r15
    jnz .done
    sub rbx, rax
    jmp .loop

.finish:
    mov rax, rbx
.done:
    add rsp, 32
    pop rbx
    ret

parse_term:
    push rbx
    sub rsp, 32

    call parse_factor
    test r15, r15
    jnz .done
    mov rbx, rax

.loop:
    call skip_spaces
    movzx rcx, word [rsi]
    cmp cx, '*'
    je .is_mul
    cmp cx, '/'
    je .is_div
    jmp .finish

.is_mul:
    add rsi, 2
    call parse_factor
    test r15, r15
    jnz .done
    imul rbx, rax
    jmp .loop

.is_div:
    add rsi, 2
    call parse_factor
    test r15, r15
    jnz .done
    test rax, rax
    jz .div_by_zero

    mov rcx, rax
    mov rax, rbx
    cqo
    idiv rcx
    mov rbx, rax
    jmp .loop

.div_by_zero:
    mov r15, 2
    jmp .done

.finish:
    mov rax, rbx
.done:
    add rsp, 32
    pop rbx
    ret

parse_factor:
    sub rsp, 40
    call skip_spaces

    xor r8, r8
    movzx rcx, word [rsi]
    cmp cx, '-'
    jne .check_plus
    mov r8, 1
    add rsi, 2
    call skip_spaces
    jmp .read_digits

.check_plus:
    cmp cx, '+'
    jne .read_digits
    add rsi, 2
    call skip_spaces

.read_digits:
    xor rax, rax
    xor r9, r9

.digit_loop:
    movzx rcx, word [rsi]
    cmp cx, '0'
    jb .end_digits
    cmp cx, '9'
    ja .end_digits

    sub cx, '0'
    imul rax, 10
    add rax, rcx
    add rsi, 2
    inc r9
    jmp .digit_loop

.end_digits:
    test r9, r9
    jz .syntax_error

    test r8, r8
    jz .done
    neg rax
    jmp .done

.syntax_error:
    mov r15, 1

.done:
    add rsp, 40
    ret

skip_spaces:
    cmp word [rsi], ' '
    jne .done
    add rsi, 2
    jmp skip_spaces
.done:
    ret

; =====================================================================
; ВВОД СТРОКИ С ПОДДЕРЖКОЙ BACKSPACE И ESC (БЕЗ ЗАВИСАЮЩЕГО WaitForEvent)
; =====================================================================
read_line:
    push rbx
    push rdi
    push r12
    sub rsp, 32                 ; 32 + 24 (три push) + 8 (ret) = 64 (кратно 16)

    lea rdi, [input_buf]
    xor r12, r12

.next_key:
    pause                       ; Разгружаем CPU во время ожидания нажатия
    mov rcx, [con_in]
    lea rdx, [key_struct]
    call qword [rcx + 8]        ; ConIn->ReadKeyStroke (как в самой первой версии)
    test rax, rax
    jnz .next_key

    movzx rdx, word [key_struct]     ; ScanCode
    movzx rbx, word [key_struct + 2] ; UnicodeChar

    ; Проверяем ScanCode на Esc (0x0017)
    cmp dx, 0x0017
    je .pressed_esc

    ; Проверяем ScanCode на Delete (0x0008)
    cmp dx, 0x0008
    je .pressed_backspace

    ; Проверяем Enter: 0x000D (CR) или 0x000A (LF)
    cmp bx, 0x000D
    je .pressed_enter
    cmp bx, 0x000A
    je .pressed_enter

    ; Проверяем Backspace: 0x0008 (BS) или 0x007F (DEL)
    cmp bx, 0x0008
    je .pressed_backspace
    cmp bx, 0x007F
    je .pressed_backspace

    ; Допустимые печатные символы
    cmp bx, ' '
    je .valid_char
    cmp bx, '+'
    je .valid_char
    cmp bx, '-'
    je .valid_char
    cmp bx, '*'
    je .valid_char
    cmp bx, '/'
    je .valid_char
    cmp bx, '0'
    jb .next_key
    cmp bx, '9'
    ja .next_key

.valid_char:
    cmp r12, 126
    jae .next_key

    mov [rdi], bx
    add rdi, 2
    inc r12

    mov [char_buf], bx
    lea rdx, [char_buf]
    call print_str
    jmp .next_key

.pressed_backspace:
    test r12, r12
    jz .next_key

    sub rdi, 2
    dec r12
    mov word [rdi], 0

    mov word [char_buf], 0x0008
    lea rdx, [char_buf]
    call print_str

    mov word [char_buf], ' '
    lea rdx, [char_buf]
    call print_str

    mov word [char_buf], 0x0008
    lea rdx, [char_buf]
    call print_str
    jmp .next_key

.pressed_enter:
    mov word [rdi], 0
    xor rax, rax
    jmp .done

.pressed_esc:
    mov rax, 1

.done:
    add rsp, 32
    pop r12
    pop rdi
    pop rbx
    ret

; =====================================================================
; ВЫВОД ЗНАКОВОГО 64-БИТНОГО ЧИСЛА И СТРОК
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
    call qword [rcx + 8]
    add rsp, 40
    ret

section '.data' data readable writeable
    sys_table      dq 0
    con_in         dq 0
    con_out        dq 0
    key_struct     dw 0, 0
    char_buf       dw 0, 0
    num_buf        rw 32
    input_buf      rw 128

    prompt_msg     du 'Calc> ', 0
    eq_msg         du ' = ', 0
    newline_msg    du 13, 10, 0
    err_syntax_msg du 13, 10, 'Error: invalid expression', 13, 10, 0
    err_zero_msg   du 13, 10, 'Error: division by zero!', 13, 10, 0

section '.reloc' fixups data discardable
    dd 0, 8
