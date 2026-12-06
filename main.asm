format pe64 dll efi
entry main

; Объединяем код и данные в одну секцию — экономит место в .EFI файле
section '.text' code data readable writeable executable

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
    xor r15, r15                ; R15 = код ошибки (0=ок, 1=синтаксис, 2=деление на 0, 3=скобки)

    call skip_spaces
    cmp word [rsi], 0           ; Если строка пустая — переводим строку и повторяем
    je .empty_line

    call parse_expr             ; Вычисляем выражение со скобками и приоритетами -> RAX

    test r15, r15               ; Проверяем, не возникла ли ошибка внутри парсера
    jnz .handle_error

    call skip_spaces
    cmp word [rsi], 0           ; Если после выражения остались лишние символы (например, лишняя ')')
    jne .parens_err

    push rax                    ; Сохраняем результат перед выводом ' = '
    sub rsp, 8                  ; Выравниваем стек на 16 байт перед вызовом
    lea rdx, [eq_msg]
    call print_str
    add rsp, 8
    pop rax

    call print_int              ; Выводим 64-битный результат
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
    cmp r15, 3
    je .parens_err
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

.exit_efi:
    xor rax, rax                ; EFI_SUCCESS
    add rsp, 56
    ret

; Подключаем остальные модули проекта
include 'console.asm'
include 'input.asm'
include 'parser.asm'

; --- Данные и буферы ---
sys_table      dq 0
con_in         dq 0
con_out        dq 0
key_struct     dw 0, 0
char_buf       dw 0, 0

prompt_msg     du 'Calc> ', 0
eq_msg         du ' = ', 0
newline_msg    du 13, 10, 0
err_syntax_msg du 13, 10, 'Error: invalid expression', 13, 10, 0
err_zero_msg   du 13, 10, 'Error: division by zero!', 13, 10, 0
err_parens_msg du 13, 10, 'Error: mismatched parentheses!', 13, 10, 0

; Неинициализированные буферы в самом конце секции (не увеличивают размер файла на диске!)
num_buf        rw 32
input_buf      rw 128

section '.reloc' fixups data discardable
    dd 0, 8
