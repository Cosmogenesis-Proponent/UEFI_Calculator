; =====================================================================
; МОДУЛЬ МАТЕМАТИЧЕСКОГО ПАРСЕРА (Линейные выражения (An*x + Bn)/Bd + факториал !)
; Выход всех функций parse_*:
;   RAX = Bn (свободный член числителя)
;   RDX = An (коэффициент при x)
;   R8  = Bd (числовой знаменатель, != 0)
;   R15 = код ошибки (0=ок, 1=синтаксис, 2=деление на 0, 3=скобки, 4=нелинейное, 5=переполнение, 6=факториал)
; =====================================================================

; Вычисление НОД(|RAX|, |RDX|) -> результат в RAX (всегда >= 1)
gcd_64:
    test rax, rax
    jns .abs_a
    neg rax
.abs_a:
    test rdx, rdx
    jns .abs_b
    neg rdx
.abs_b:
    test rdx, rdx
    jz .done
.loop:
    mov rcx, rdx
    xor rdx, rdx
    div rcx
    mov rax, rcx
    test rdx, rdx
    jnz .loop
.done:
    test rax, rax
    jnz .ret_ok
    mov rax, 1
.ret_ok:
    ret

; Сокращение дроби (An*x + Bn)/Bd на общий НОД(|Bn|, |An|, |Bd|)
; Вход/Выход: RAX=Bn, RDX=An, R8=Bd
reduce_linear:
    push rbx
    push r12
    push r13

    mov rbx, rax                ; Bn
    mov r13, rdx                ; An
    mov r12, r8                 ; Bd

    ; Знаменатель Bd всегда делаем положительным
    test r12, r12
    jns .calc_gcd
    neg rbx
    jo .ovf
    neg r13
    jo .ovf
    neg r12
    jo .ovf

.calc_gcd:
    mov rax, rbx
    mov rdx, r13
    call gcd_64                 ; RAX = gcd(Bn, An)

    mov rdx, r12
    call gcd_64                 ; RAX = gcd(..., Bd)

    cmp rax, 1
    jbe .finish

    mov rcx, rax

    mov rax, rbx
    cqo
    idiv rcx
    mov rbx, rax

    mov rax, r13
    cqo
    idiv rcx
    mov r13, rax

    mov rax, r12
    cqo
    idiv rcx
    mov r12, rax

.finish:
    mov rax, rbx
    mov rdx, r13
    mov r8, r12
    pop r13
    pop r12
    pop rbx
    ret

.ovf:
    mov r15, 5
    pop r13
    pop r12
    pop rbx
    ret

; --- Уровень 1: Сложение и вычитание (+, -) ---
parse_expr:
    push rbx
    push r12
    push r13
    sub rsp, 48                 ; 48 + 24 (3 push) + 8 (ret) = 80 (кратно 16)

    call parse_term
    test r15, r15
    jnz .done
    mov rbx, rax                ; RBX = Bn1
    mov r13, rdx                ; R13 = An1
    mov r12, r8                 ; R12 = Bd1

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
    call add_sub_linear_add
    test r15, r15
    jnz .done
    jmp .loop

.is_sub:
    add rsi, 2
    call parse_term
    test r15, r15
    jnz .done
    call add_sub_linear_sub
    test r15, r15
    jnz .done
    jmp .loop

.finish:
    mov rax, rbx
    mov rdx, r13
    mov r8, r12
.done:
    add rsp, 48
    pop r13
    pop r12
    pop rbx
    ret

; Сложение/вычитание: (An1*x + Bn1)/Bd1 +/- (An2*x + Bn2)/Bd2
add_sub_linear_sub:
    neg rax
    jo add_sub_linear_add.err_ovf
    neg rdx
    jo add_sub_linear_add.err_ovf
add_sub_linear_add:
    test r12, r12
    jz .err_zero
    test r8, r8
    jz .err_zero

    ; Находим НОД знаменателей Bd1 (r12) и Bd2 (r8)
    push rax
    push rdx
    mov rax, r12
    mov rdx, r8
    call gcd_64
    mov r11, rax                ; R11 = g = gcd(Bd1, Bd2)

    mov rax, r8
    cqo
    idiv r11
    mov r10, rax                ; R10 = m1 = Bd2 / g

    mov rax, r12
    cqo
    idiv r11
    mov rcx, rax                ; RCX = m2 = Bd1 / g
    pop rdx
    pop rax

    ; Новый числитель: (An1*m1 + An2*m2)*x + (Bn1*m1 + Bn2*m2)
    imul r13, r10
    jo .err_ovf
    imul rdx, rcx
    jo .err_ovf
    add r13, rdx
    jo .err_ovf

    imul rbx, r10
    jo .err_ovf
    imul rax, rcx
    jo .err_ovf
    add rbx, rax
    jo .err_ovf

    ; Новый знаменатель: Bd1 * m1
    imul r12, r10
    jo .err_ovf

    ; Сокращаем дробь
    mov rax, rbx
    mov rdx, r13
    mov r8, r12
    call reduce_linear
    mov rbx, rax
    mov r13, rdx
    mov r12, r8
    ret

.err_zero:
    mov r15, 2
    ret
.err_ovf:
    mov r15, 5
    ret

; --- Уровень 2: Умножение (*), неявное умножение (2x) и деление (/) ---
parse_term:
    push rbx
    push r12
    push r13
    sub rsp, 48

    call parse_unary
    test r15, r15
    jnz .done
    mov rbx, rax                ; Bn1
    mov r13, rdx                ; An1
    mov r12, r8                 ; Bd1

.loop:
    call skip_spaces
    movzx rcx, word [rsi]
    cmp cx, '*'
    je .explicit_mul
    cmp cx, '/'
    je .is_div

    ; Неявное умножение: 2x, 2(x+1), (x+1)2
    cmp cx, '('
    je .implicit_mul
    cmp cx, 'x'
    je .implicit_mul
    cmp cx, 'X'
    je .implicit_mul
    cmp cx, '0'
    jb .finish
    cmp cx, '9'
    jbe .implicit_mul
    jmp .finish

.explicit_mul:
    add rsi, 2
.implicit_mul:
    call parse_unary
    test r15, r15
    jnz .done
    call mul_linear
    test r15, r15
    jnz .done
    jmp .loop

.is_div:
    add rsi, 2
    call parse_unary
    test r15, r15
    jnz .done

    ; Деление на выражение с 'x' не поддерживается
    test rdx, rdx
    jnz .err_nonlin

    ; Проверка деления на 0
    test rax, rax
    jz .div_by_zero

    ; Деление на число Bn2/Bd2 == умножение на Bd2/Bn2
    xchg rax, r8
    call mul_linear
    test r15, r15
    jnz .done
    jmp .loop

.div_by_zero:
    mov r15, 2
    jmp .done

.err_nonlin:
    mov r15, 4
    jmp .done

.finish:
    mov rax, rbx
    mov rdx, r13
    mov r8, r12
.done:
    add rsp, 48
    pop r13
    pop r12
    pop rbx
    ret

; Умножение: (An1*x + Bn1)/Bd1 * (An2*x + Bn2)/Bd2
mul_linear:
    ; Не допускаем x * x (оба An1 и An2 != 0)
    test r13, r13
    jz .deg_ok
    test rdx, rdx
    jnz .err_nonlin
.deg_ok:
    ; Новый числитель: An_new = An1*Bn2 + Bn1*An2, Bn_new = Bn1*Bn2
    imul r13, rax
    jo .err_ovf
    imul rdx, rbx
    jo .err_ovf
    add r13, rdx
    jo .err_ovf
    imul rbx, rax
    jo .err_ovf

    ; Новый знаменатель: Bd_new = Bd1 * Bd2
    imul r12, r8
    jo .err_ovf
    jz .err_zero

    ; Сокращаем получившуюся дробь
    mov rax, rbx
    mov rdx, r13
    mov r8, r12
    call reduce_linear
    mov rbx, rax
    mov r13, rdx
    mov r12, r8
    ret

.err_zero:
    mov r15, 2
    ret
.err_nonlin:
    mov r15, 4
    ret
.err_ovf:
    mov r15, 5
    ret

; --- Уровень 3: Унарные знаки (+, -) ---
parse_unary:
    sub rsp, 40
    call skip_spaces
    movzx rcx, word [rsi]
    cmp cx, '-'
    je .is_neg
    cmp cx, '+'
    je .is_pos

    call parse_postfix
    jmp .done

.is_pos:
    add rsi, 2
    call parse_unary
    jmp .done

.is_neg:
    add rsi, 2
    call parse_unary
    test r15, r15
    jnz .done
    neg rax
    jo .ovf
    neg rdx
    jo .ovf
    jmp .done

.ovf:
    mov r15, 5

.done:
    add rsp, 40
    ret

; --- Уровень 4: Постфиксный факториал (!) ---
parse_postfix:
    sub rsp, 40
    call parse_primary
    test r15, r15
    jnz .done

.fact_loop:
    call skip_spaces
    cmp word [rsi], '!'
    jne .done

    add rsi, 2
    test rdx, rdx               ; Факториал от X (x!) не поддерживается
    jnz .fact_err

    ; Если знаменатель != 1 (например, (6/2)!), проверяем делимость нацело
    cmp r8, 1
    je .check_fact_range
    test r8, r8
    jz .fact_err
    mov rcx, r8
    cqo
    idiv rcx
    test rdx, rdx
    jnz .fact_err
    mov r8, 1

.check_fact_range:
    test rax, rax
    js .fact_err
    cmp rax, 20
    ja .fact_err

    mov rcx, rax
    mov rax, 1
    test rcx, rcx
    jz .fact_done
    mov r10, 1
.calc_fact:
    imul rax, r10
    inc r10
    cmp r10, rcx
    jbe .calc_fact

.fact_done:
    xor rdx, rdx
    mov r8, 1
    jmp .fact_loop

.fact_err:
    mov r15, 6

.done:
    add rsp, 40
    ret

; --- Уровень 5: Скобки ( ... ), переменная X и числа ---
parse_primary:
    sub rsp, 40
    call skip_spaces

    movzx rcx, word [rsi]
    cmp cx, '('
    jne .check_var_x

    add rsi, 2
    call parse_expr
    test r15, r15
    jnz .done

    call skip_spaces
    cmp word [rsi], ')'
    jne .parens_error
    add rsi, 2
    jmp .done

.check_var_x:
    cmp cx, 'x'
    je .is_var_x
    cmp cx, 'X'
    jne .read_digits

.is_var_x:
    add rsi, 2
    xor rax, rax                ; Bn = 0
    mov rdx, 1                  ; An = 1
    mov r8, 1                   ; Bd = 1
    jmp .done

.read_digits:
    xor rax, rax
    xor r10, r10

.digit_loop:
    movzx rcx, word [rsi]
    cmp cx, '0'
    jb .end_digits
    cmp cx, '9'
    ja .end_digits

    sub cx, '0'
    imul rax, 10
    jo .overflow_error
    add rax, rcx
    jo .overflow_error
    add rsi, 2
    inc r10
    jmp .digit_loop

.end_digits:
    test r10, r10
    jz .syntax_error
    xor rdx, rdx                ; An = 0
    mov r8, 1                   ; Bd = 1
    jmp .done

.syntax_error:
    mov r15, 1
    jmp .done

.parens_error:
    mov r15, 3
    jmp .done

.overflow_error:
    mov r15, 5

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
