; =====================================================================
; МОДУЛЬ ВВОДА С КЛАВИАТУРЫ (UEFI ConIn)
; Возвращает: RAX = 0 (Enter), RAX = 1 (Esc)
; =====================================================================

read_line:
    push rbx
    push rdi
    push r12
    sub rsp, 32

    lea rdi, [input_buf]
    xor r12, r12                ; R12 = счётчик введённых символов

.next_key:
    pause                       ; Снижаем нагрузку на процессор в цикле ожидания
    mov rcx, 1
    mov rdx, [con_in]
    add rdx, 16                 ; ConIn->WaitForKey
    ; Прямой опрос без зависающего WaitForEvent на реальном железе:
    mov rcx, [con_in]
    lea rdx, [key_struct]
    call qword [rcx + 8]        ; ConIn->ReadKeyStroke
    test rax, rax
    jnz .next_key

    movzx rdx, word [key_struct]     ; ScanCode
    movzx rbx, word [key_struct + 2] ; UnicodeChar

    ; Клавиша Esc (ScanCode 0x0017)
    cmp dx, 0x0017
    je .pressed_esc

    ; Клавиша Delete (ScanCode 0x0008)
    cmp dx, 0x0008
    je .pressed_backspace

    ; Клавиша Enter (CR 0x000D или LF 0x000A)
    cmp bx, 0x000D
    je .pressed_enter
    cmp bx, 0x000A
    je .pressed_enter

    ; Клавиша Backspace (BS 0x0008 или DEL 0x007F)
    cmp bx, 0x0008
    je .pressed_backspace
    cmp bx, 0x007F
    je .pressed_backspace

    ; Разрешённые символы: пробел, скобки '(', ')', операторы '+', '-', '*', '/', цифры '0'..'9'
    cmp bx, ' '
    je .valid_char
    cmp bx, '('
    je .valid_char
    cmp bx, ')'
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
