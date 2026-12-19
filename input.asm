; =====================================================================
; МОДУЛЬ ВВОДА С КЛАВИАТУРЫ (UEFI ConIn + BootServices->WaitForEvent)
; Поддерживает цифры, +, -, *, /, скобки, '=', '!', 'x'/'X', Backspace и Esc
; =====================================================================

read_line:
    push rbx
    push rdi
    push r12
    sub rsp, 32

    lea rdi, [input_buf]
    xor r12, r12

.next_key:
    ; Ждём событие нажатия клавиши без загрузки процессора на 100%
    mov rax, [boot_services]
    mov rcx, 1                  ; NumberOfEvents = 1
    mov rdx, [con_in]
    add rdx, 16                 ; &ConIn->WaitForKey
    lea r8, [wait_index]
    call qword [rax + 96]       ; BootServices->WaitForEvent

    mov rcx, [con_in]
    lea rdx, [key_struct]
    call qword [rcx + 8]        ; ConIn->ReadKeyStroke
    test rax, rax
    jnz .next_key

    movzx rdx, word [key_struct]     ; ScanCode
    movzx rbx, word [key_struct + 2] ; UnicodeChar

    cmp dx, 0x0017              ; Esc -> выход к запуску ОС
    je .pressed_esc

    cmp dx, 0x0008              ; Delete
    je .pressed_backspace

    cmp bx, 0x000D              ; Enter (CR)
    je .pressed_enter
    cmp bx, 0x000A              ; Enter (LF)
    je .pressed_enter

    cmp bx, 0x0008              ; Backspace (BS)
    je .pressed_backspace
    cmp bx, 0x007F              ; Backspace (DEL)
    je .pressed_backspace

    ; Допустимые символы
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
    cmp bx, '='
    je .valid_char
    cmp bx, '!'
    je .valid_char
    cmp bx, 'x'
    je .valid_char
    cmp bx, 'X'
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
