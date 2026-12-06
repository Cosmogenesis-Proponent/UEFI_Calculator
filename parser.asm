; =====================================================================
; МОДУЛЬ МАТЕМАТИЧЕСКОГО ПАРСЕРА (Рекурсивный спуск со скобками)
; Вход:  RSI = указатель на текущую позицию UTF-16 строки
; Выход: RAX = результат, R15 = код ошибки (0=ок, 1=синтаксис, 2=деление на 0, 3=скобки)
; =====================================================================

; --- Уровень 1: Сложение и вычитание (+, -) ---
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

; --- Уровень 2: Умножение и деление (*, /) ---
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
    test rax, rax               ; Защита от деления на 0
    jz .div_by_zero

    ; Защита от аппаратного исключения #DE при делении INT64_MIN (-9223372036854775808) на -1
    cmp rax, -1
    jne .safe_div
    mov rdx, 0x8000000000000000
    cmp rbx, rdx
    je .div_by_zero             ; Предотвращаем зависание CPU при переполнении

.safe_div:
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

; --- Уровень 3: Скобки ( ... ), унарные знаки (+ / -) и числа ---
parse_factor:
    push rbx                    ; Сохраняем RBX (используем его для флага унарного минуса)
    sub rsp, 32

    call skip_spaces
    xor rbx, rbx                ; RBX = 0 (плюс), 1 (минус)

    movzx rcx, word [rsi]
    cmp cx, '-'
    jne .check_plus
    mov rbx, 1
    add rsi, 2
    call skip_spaces
    jmp .check_parens

.check_plus:
    cmp cx, '+'
    jne .check_parens
    add rsi, 2
    call skip_spaces

.check_parens:
    movzx rcx, word [rsi]
    cmp cx, '('
    jne .read_digits

    ; --- Обработка выражения в круглых скобках ---
    add rsi, 2                  ; Пропускаем открывающую '('
    call parse_expr             ; Рекурсивно вычисляем всё, что внутри скобок!
    test r15, r15
    jnz .done

    call skip_spaces
    cmp word [rsi], ')'         ; Обязательно проверяем закрывающую ')'
    jne .parens_error
    add rsi, 2                  ; Пропускаем закрывающую ')'
    jmp .apply_sign

.read_digits:
    xor rax, rax
    xor r9, r9                  ; Счётчик прочитанных цифр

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

.apply_sign:
    test rbx, rbx
    jz .done
    neg rax
    jmp .done

.syntax_error:
    mov r15, 1
    jmp .done

.parens_error:
    mov r15, 3

.done:
    add rsp, 32
    pop rbx
    ret

; --- Пропуск пробелов ---
skip_spaces:
    cmp word [rsi], ' '
    jne .done
    add rsi, 2
    jmp skip_spaces
.done:
    ret
