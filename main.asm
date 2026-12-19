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
    mov rax, [rdx + 96]         ; SystemTable->BootServices
    mov [boot_services], rax

    ; Отключаем 5-минутный UEFI Watchdog Timer, чтобы не вылетало в ОС при простое
    xor rcx, rcx                ; Timeout = 0
    xor rdx, rdx                ; WatchdogCode = 0
    xor r8, r8                  ; DataSize = 0
    xor r9, r9                  ; WatchdogData = NULL
    call qword [rax + 256]      ; BootServices->SetWatchdogTimer

    ; Сбрасываем буфер клавиатуры при запуске
    mov rcx, [con_in]
    xor rdx, rdx                ; ExtendedVerification = FALSE
    call qword [rcx]            ; ConIn->Reset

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

    lea rsi, [input_buf]
    xor r15, r15                ; R15 = код ошибки (0=ок, 1=синтаксис, 2=деление на 0, 3=скобки, 4=нелинейное, 5=переполнение, 6=факториал)

    call skip_spaces
    cmp word [rsi], 0
    je .empty_line

    ; Вычисляем левую часть -> RAX=Bn1 (число), RDX=An1 (коэфф. x), R8=Bd1 (знаменатель)
    call parse_expr
    test r15, r15
    jnz .handle_error

    call skip_spaces
    movzx rcx, word [rsi]
    cmp cx, '='                 ; Если есть '=', решаем уравнение с X
    je .solve_equation

    ; --- Обычный режим калькулятора (без '=') ---
    test rdx, rdx               ; В выражении без '=' не должно быть 'x'
    jnz .syntax_err
    cmp cx, 0
    jne .parens_err

    test r8, r8
    jz .div_zero_err

    ; Нормализуем знак знаменателя (Bd1 > 0)
    test r8, r8
    jns .calc_print_res
    neg rax
    jo .overflow_err
    neg r8
    jo .overflow_err

.calc_print_res:
    mov [tmp_den], r8           ; Сохраняем знаменатель, не нарушая выравнивание стека
    push rax
    sub rsp, 8                  ; Выравнивание стека (8 + 8 = 16)
    lea rdx, [eq_msg]
    call print_str
    add rsp, 8
    pop rax

    cmp qword [tmp_den], 1
    je .calc_int_only

    ; Вывод в виде сокращённой дроби Bn / Bd
    call print_int
    mov word [char_buf], '/'
    lea rdx, [char_buf]
    call print_str
    mov rax, [tmp_den]
    call print_int
    lea rdx, [newline_msg]
    call print_str
    jmp calc_loop

.calc_int_only:
    call print_int
    lea rdx, [newline_msg]
    call print_str
    jmp calc_loop

    ; --- Режим решения линейного уравнения: (An1*x + Bn1)/Bd1 = (An2*x + Bn2)/Bd2 ---
.solve_equation:
    add rsi, 2                  ; Пропускаем '='
    mov [lhs_bn], rax
    mov [lhs_an], rdx
    mov [lhs_bd], r8

    call parse_expr             ; Правая часть -> RAX=Bn2, RDX=An2, R8=Bd2
    test r15, r15
    jnz .handle_error

    call skip_spaces
    cmp word [rsi], 0
    jne .parens_err

    mov [rhs_bn], rax
    mov [rhs_an], rdx
    mov [rhs_bd], r8

    ; Проверка на нулевой знаменатель
    cmp qword [lhs_bd], 0
    je .div_zero_err
    cmp qword [rhs_bd], 0
    je .div_zero_err

    ; Умножаем крест-накрест: (An1*x + Bn1)*Bd2 = (An2*x + Bn2)*Bd1
    ; L_a = An1 * Bd2
    mov r13, [lhs_an]
    imul r13, [rhs_bd]
    jo .overflow_err

    ; L_b = Bn1 * Bd2
    mov r14, [lhs_bn]
    imul r14, [rhs_bd]
    jo .overflow_err

    ; R_a = An2 * Bd1
    mov r8, [rhs_an]
    imul r8, [lhs_bd]
    jo .overflow_err

    ; R_b = Bn2 * Bd1
    mov r9, [rhs_bn]
    imul r9, [lhs_bd]
    jo .overflow_err

    ; Приводим к виду: (L_a - R_a)*x = (R_b - L_b)
    sub r13, r8                 ; R13 = dA
    jo .overflow_err
    sub r9, r14                 ; R9 = dB
    jo .overflow_err
    mov r14, r9                 ; R14 = dB

    test r13, r13               ; Проверка: dA == 0?
    jz .zero_coeff

    ; Нормализуем знак знаменателя dA (R13 > 0) и сокращаем дробь dB / dA
    test r13, r13
    jns .reduce_ans
    neg r13
    jo .overflow_err
    neg r14
    jo .overflow_err

.reduce_ans:
    mov rax, r14
    mov rdx, r13
    call gcd_64                 ; RAX = НОД(|dB|, |dA|)
    mov rcx, rax

    mov rax, r14
    cqo
    idiv rcx
    mov r14, rax                ; Сокращённый числитель

    mov rax, r13
    cqo
    idiv rcx
    mov r13, rax                ; Сокращённый знаменатель

    lea rdx, [eq_x_msg]         ; Выводим " -> x = "
    call print_str

    cmp r13, 1
    jne .print_frac

    mov rax, r14
    call print_int
    lea rdx, [newline_msg]
    call print_str
    jmp calc_loop

.print_frac:
    mov rax, r14
    call print_int
    mov word [char_buf], '/'
    lea rdx, [char_buf]
    call print_str
    mov rax, r13
    call print_int
    lea rdx, [newline_msg]
    call print_str
    jmp calc_loop

.zero_coeff:
    test r14, r14
    jnz .no_sol_print

    lea rdx, [inf_sol_msg]
    call print_str
    jmp calc_loop

.no_sol_print:
    lea rdx, [no_sol_msg]
    call print_str
    jmp calc_loop

.empty_line:
    lea rdx, [newline_msg]
    call print_str
    jmp calc_loop

.handle_error:
    cmp r15, 2
    je .div_zero_err
    cmp r15, 3
    je .parens_err
    cmp r15, 4
    je .nonlin_err
    cmp r15, 5
    je .overflow_err
    cmp r15, 6
    je .fact_err
.syntax_err:
    lea rdx, [err_syntax_msg]
    call print_str
    jmp calc_loop
.div_zero_err:
    lea rdx, [err_zero_msg]
    call print_str
    jmp calc_loop
.parens_err:
    lea rdx, [err_parens_msg]
    call print_str
    jmp calc_loop
.nonlin_err:
    lea rdx, [err_nonlin_msg]
    call print_str
    jmp calc_loop
.overflow_err:
    lea rdx, [err_ovf_msg]
    call print_str
    jmp calc_loop
.fact_err:
    lea rdx, [err_fact_msg]
    call print_str
    jmp calc_loop

.exit_efi:
    xor rax, rax                ; EFI_SUCCESS -> передача управления ОС / загрузчику
    add rsp, 56
    ret

include 'console.asm'
include 'input.asm'
include 'parser.asm'

section '.data' data readable writeable
    sys_table      dq 0
    boot_services  dq 0
    con_in         dq 0
    con_out        dq 0
    wait_index     dq 0
    key_struct     dw 0, 0
    char_buf       dw 0, 0

    tmp_den        dq 0
    lhs_bn         dq 0
    lhs_an         dq 0
    lhs_bd         dq 0
    rhs_bn         dq 0
    rhs_an         dq 0
    rhs_bd         dq 0

    prompt_msg     du 'Calc> ', 0
    eq_msg         du ' = ', 0
    eq_x_msg       du ' -> x = ', 0
    newline_msg    du 13, 10, 0
    no_sol_msg     du ' -> No solution', 13, 10, 0
    inf_sol_msg    du ' -> Any x (infinite solutions)', 13, 10, 0
    err_syntax_msg du 13, 10, 'Error: invalid expression', 13, 10, 0
    err_zero_msg   du 13, 10, 'Error: division by zero!', 13, 10, 0
    err_parens_msg du 13, 10, 'Error: mismatched parentheses!', 13, 10, 0
    err_nonlin_msg du 13, 10, 'Error: x^2 or division by x not supported!', 13, 10, 0
    err_ovf_msg    du 13, 10, 'Error: integer overflow (64-bit limit)!', 13, 10, 0
    err_fact_msg   du 13, 10, 'Error: factorial requires integer 0..20!', 13, 10, 0

    num_buf        rw 32
    input_buf      rw 128

section '.reloc' fixups data discardable
    dd 0, 8
