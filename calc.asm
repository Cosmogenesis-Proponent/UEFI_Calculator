format pe64 dll efi
entry main

section '.text' code executable readable

main:
    sub rsp, 56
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

    ; 1. Читаем первое число (до знака операции)
    call read_number
    mov r12, rax                ; R12 = первое число
    mov r13w, bx                ; R13W = символ операции (+, -, *, /)

    ; Проверяем, что введён корректный оператор
    cmp r13w, '+'
    je .valid_op
    cmp r13w, '-'
    je .valid_op
    cmp r13w, '*'
    je .valid_op
    cmp r13w, '/'
    je .valid_op

    lea rdx, [err_op_msg]
    call print_str
    jmp calc_loop

.valid_op:
    ; Выводим символ операции на экран
    mov [char_buf], r13w
    lea rdx, [char_buf]
    call print_str

    ; 2. Читаем второе число (до нажатия Enter)
    call read_number
    mov r14, rax                ; R14 = второе число

    lea rdx, [eq_msg]
    call print_str

    ; 3. Выполняем вычисление
    mov rax, r12
    cmp r13w, '+'
    je .do_add
    cmp r13w, '-'
    je .do_sub
    cmp r13w, '*'
    je .do_mul
    cmp r13w, '/'
    je .do_div

.do_add:
    add rax, r14
    jmp .show_res

.do_sub:
    sub rax, r14
    jmp .show_res

.do_mul:
    imul rax, r14
    jmp .show_res

.do_div:
    test r14, r14               ; Проверка деления на 0
    jz .div_zero
    cqo                         ; Расширяем знак RAX в RDX:RAX для знакового деления
    idiv r14
    jmp .show_res

.div_zero:
    lea rdx, [err_zero_msg]
    call print_str
    jmp calc_loop

.show_res:
    call print_int              ; Выводим число из RAX
    lea rdx, [newline_msg]
    call print_str
    jmp calc_loop               ; Повторяем цикл для следующего примера

; --- Подпрограмма чтения числа с клавиатуры ---
; Возвращает: RAX = введённое число, BX = символ, прервавший ввод (+, -, *, / или Enter)
; --- Исправленная подпрограмма чтения числа с клавиатуры ---
read_number:
    push rsi                    ; Сохраняем RSI в стек (выравнивание стека: 8 байт)
    sub rsp, 32                 ; Выделяем 32 байта shadow space (32 + 8 + 8 адрес возврата = 48, кратно 16)
    xor rsi, rsi                ; RSI = накапливаемое число (0) — UEFI не перезапишет RSI!

.next_key:
    mov rcx, [con_in]
    lea rdx, [key_struct]
    call qword [rcx + 8]        ; ConIn->ReadKeyStroke
    test rax, rax
    jnz .next_key

    movzx rbx, word [key_struct + 2]

    cmp bx, '0'
    jb .not_digit
    cmp bx, '9'
    ja .not_digit

    ; Выводим нажатую цифру на экран
    mov [char_buf], bx
    lea rdx, [char_buf]
    call print_str              ; Теперь RSI гарантированно сохранит своё значение!

    ; Добавляем цифру к числу: RSI = RSI * 10 + (BX - '0')
    sub bx, '0'
    imul rsi, 10
    add rsi, rbx
    jmp .next_key

.not_digit:
    cmp bx, 0x0D
    je .done
    cmp bx, '+'
    je .done
    cmp bx, '-'
    je .done
    cmp bx, '*'
    je .done
    cmp bx, '/'
    je .done
    jmp .next_key

.done:
    mov rax, rsi                ; Возвращаем результат в RAX
    add rsp, 32
    pop rsi                     ; Восстанавливаем RSI
    ret


; --- Подпрограмма вывода числа из RAX на экран ---
print_int:
    sub rsp, 40
    lea rdi, [num_buf + 60]     ; Заполняем буфер с конца
    mov word [rdi], 0           ; Нуль-терминатор строки
    xor r9, r9                  ; Флаг отрицательного числа (0 = плюс, 1 = минус)

    test rax, rax
    jns .convert_loop
    neg rax                     ; Делаем число положительным для деления
    mov r9, 1                   ; Запоминаем, что нужен знак '-'

.convert_loop:
    xor rdx, rdx
    mov rcx, 10
    div rcx                     ; RAX = RAX / 10, RDX = остаток (0..9)
    add dl, '0'                 ; Переводим цифру в символ
    sub rdi, 2
    mov [rdi], dx               ; Записываем UTF-16 символ
    test rax, rax
    jnz .convert_loop

    test r9, r9
    jz .print_now
    sub rdi, 2
    mov word [rdi], '-'         ; Добавляем знак минус спереди

.print_now:
    mov rdx, rdi
    call print_str
    add rsp, 40
    ret

; --- Вспомогательная функция вывода UTF-16 строки из RDX ---
print_str:
    sub rsp, 40
    mov rcx, [con_out]
    call qword [rcx + 8]        ; ConOut->OutputString
    add rsp, 40
    ret

section '.data' data readable writeable
    sys_table    dq 0
    con_in       dq 0
    con_out      dq 0
    key_struct   dw 0, 0        ; ScanCode (2 байта), UnicodeChar (2 байта)
    char_buf     dw 0, 0        ; Буфер для вывода 1 символа + нуль-терминатор
    num_buf      rw 32          ; Буфер для преобразования числа в строку

    prompt_msg   du 'Calc> ', 0
    eq_msg       du ' = ', 0
    newline_msg  du 13, 10, 0
    err_op_msg   du 13, 10, 'Error: enter number and operator (+, -, *, /)', 13, 10, 0
    err_zero_msg du 'Error: division by zero!', 13, 10, 0
