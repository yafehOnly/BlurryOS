[ORG 0x7c00]
[BITS 16]

    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00

    mov [MAIN_DISK], dl

    ; Mensaje de carga
    mov bx, MSG_LOADING
    call print_string

    ; Configurar la lectura del disco
    ; Leemos el kernel (segunda etapa) a 0x7e00 (justo despues del boot sector)
    mov dl, [MAIN_DISK]
    mov ah, 0x02    ; Operacion de lectura
    mov al, 10      ; Nº de sectores a leer (leemos mas para asegurar)
    mov ch, 0x00    ; Cilindro
    mov dh, 0x00    ; Cabezal
    mov cl, 0x02    ; Sector (empezamos en el 2, el 1 es el boot sector)
    mov bx, 0x7e00  ; Dirección a la que escribimos (0x7c00 + 512)
    int 0x13        ; Llamada a la bios
    jc disk_error   ; Si hay error (carry flag set), saltar a error

    ; Saltar a la segunda etapa
    jmp 0x0000:0x7e00

disk_error:
    mov bx, MSG_DISK_ERROR
    call print_string
    jmp $

; Rutina basica de impresion para el bootloader
print_string:
    pusha
    mov ah, 0x0E
.loop:
    mov al, [bx]
    cmp al, 0
    je .end
    int 0x10
    inc bx
    jmp .loop
.end:
    popa
    ret

MSG_LOADING: db "Cargando BlurryOS...", 13, 10, 0
MSG_DISK_ERROR: db "Error de disco!", 13, 10, 0
MAIN_DISK: db 0

times 510-($-$$) db 0
dw 0xaa55

; SEGUNDA ETAPA (KERNEL / SHELL)
; Se carga en 0x7e00

second_stage:
    ; Mensaje de bienvenida
    mov bx, MSG_WELCOME
    call print_string_k

    ; Instalar teclado
    call install_keyboard

    ; Prompt inicial
    call print_prompt

    ; Bucle infinito principal
    jmp $

; Funciones del sistema (Kernel)

print_prompt:
    mov bx, MSG_PROMPT
    call print_string_k
    ret

print_string_k:
    pusha
    mov ah, 0x0E
.loop:
    mov al, [bx]
    cmp al, 0
    je .end
    int 0x10
    inc bx
    jmp .loop
.end:
    popa
    ret

; Driver de Teclado y Shell

install_keyboard:
    cli
    push ds
    xor ax, ax
    mov ds, ax
    mov [4 * 9], word keyboardHandler
    mov [4 * 9 + 2], cs
    pop ds
    sti
    ret

keyboardHandler:
    pusha
    in al, 0x60
    test al, 0x80
    jnz .end_int        ; Ignorar key release

    ; Mapear scancode a ASCII
    mov bl, al
    xor bh, bh
    mov al, [cs:bx + keymap]
    
    cmp al, 0
    je .end_int         ; Tecla no mapeada

    cmp al, 13          ; Enter
    je .handle_enter

    cmp al, 8           ; Backspace
    je .handle_backspace

    ; Caracter normal
    mov bx, [WORD_SIZE]
    cmp bx, 63          ; Limite de buffer
    jge .end_int
    
    mov [WRD + bx], al  ; Guardar en buffer
    inc word [WORD_SIZE]
    
    ; Echo del caracter
    mov ah, 0x0E
    int 0x10
    jmp .end_int

.handle_backspace:
    mov bx, [WORD_SIZE]
    cmp bx, 0
    je .end_int
    
    dec word [WORD_SIZE]
    mov byte [WRD + bx - 1], 0
    
    ; Borrar visualmente
    mov ah, 0x0E
    mov al, 8
    int 0x10
    mov al, ' '
    int 0x10
    mov al, 8
    int 0x10
    jmp .end_int

.handle_enter:
    ; Nueva linea visual
    mov ah, 0x0E
    mov al, 13
    int 0x10
    mov al, 10
    int 0x10

    ; Procesar comando
    mov bx, [WORD_SIZE]
    mov byte [WRD + bx], 0 ; Null terminate
    
    call execute_command
    
    ; Reset buffer
    mov word [WORD_SIZE], 0
    call print_prompt

.end_int:
    mov al, 0x20
    out 0x20, al
    popa
    iret

; Ejecucion de Comandos

execute_command:
    mov si, WRD
    cmp byte [si], 0    ; Buffer vacio?
    je .done

    ; Comparar con "help"
    mov di, CMD_HELP
    call strcmp
    je .do_help

    ; Comparar con "clear"
    mov di, CMD_CLEAR
    call strcmp
    je .do_clear

    ; Comparar con "reboot"
    mov di, CMD_REBOOT
    call strcmp
    je .do_reboot

    ; Comparar con "shutdown"
    mov di, CMD_SHUTDOWN
    call strcmp
    je .do_shutdown

    ; Comparar con "echo" (prefijo)
    mov di, CMD_ECHO
    call strncmp_echo
    je .do_echo

    ; Comparar con "time"
    mov di, CMD_TIME
    call strcmp
    je .do_time

    ; Comparar con "info"
    mov di, CMD_INFO
    call strcmp
    je .do_info

    ; Comparar con "ver"
    mov di, CMD_VER
    call strcmp
    je .do_ver

    ; Comando desconocido
    mov bx, MSG_UNKNOWN
    call print_string_k
    jmp .done

.do_help:
    mov bx, MSG_HELP
    call print_string_k
    jmp .done

.do_clear:
    mov ax, 0x0003  ; Modo texto 80x25
    int 0x10
    jmp .done

.do_reboot:
    jmp 0xFFFF:0x0000

.do_shutdown:
    mov bx, MSG_SHUTDOWN
    call print_string_k
    cli
    hlt
    jmp $

.do_echo:
    ; Imprimir lo que sigue a "echo "
    mov bx, WRD + 5
    call print_string_k
    mov ah, 0x0E
    mov al, 13
    int 0x10
    mov al, 10
    int 0x10
    jmp .done

.do_ver:
    mov bx, MSG_VER
    call print_string_k
    jmp .done

.do_time:
    ; Leer hora del RTC (CMOS)
    ; Horas
    mov al, 4
    out 0x70, al
    in al, 0x71
    call print_bcd
    
    mov ah, 0x0E
    mov al, ':'
    int 0x10

    ; Minutos
    mov al, 2
    out 0x70, al
    in al, 0x71
    call print_bcd

    mov ah, 0x0E
    mov al, ':'
    int 0x10

    ; Segundos
    mov al, 0
    out 0x70, al
    in al, 0x71
    call print_bcd

    mov ah, 0x0E
    mov al, ' '
    int 0x10
    mov al, 'U'
    int 0x10
    mov al, 'T'
    int 0x10
    mov al, 'C'
    int 0x10

    mov al, 13
    int 0x10
    mov al, 10
    int 0x10
    jmp .done

.do_info:
    ; Memoria base (0x0413 en BDA)
    mov bx, MSG_MEM
    call print_string_k
    
    push es
    xor ax, ax
    mov es, ax
    mov ax, [es:0x413]
    pop es
    
    call print_hex_word
    mov ah, 0x0E
    mov al, ' '
    int 0x10
    mov al, 'K'
    int 0x10
    mov al, 'B'
    int 0x10
    
    mov al, 13
    int 0x10
    mov al, 10
    int 0x10

    ; Modo de video (0x0449 en BDA)
    mov bx, MSG_VID
    call print_string_k
    
    push es
    xor ax, ax
    mov es, ax
    mov al, [es:0x449]
    pop es
    
    call print_hex_byte
    
    mov ah, 0x0E
    mov al, 13
    int 0x10
    mov al, 10
    int 0x10
    jmp .done

.done:
    ret

; Utilidades de Strings y Numeros

; Imprime AL como BCD (2 digitos)
print_bcd:
    push ax
    mov bl, al
    shr al, 4
    add al, '0'
    mov ah, 0x0E
    int 0x10
    
    mov al, bl
    and al, 0x0F
    add al, '0'
    mov ah, 0x0E
    int 0x10
    pop ax
    ret

; Imprime AX en Hex (4 digitos)
print_hex_word:
    push ax
    mov al, ah
    call print_hex_byte
    pop ax
    call print_hex_byte
    ret

; Imprime AL en Hex (2 digitos)
print_hex_byte:
    push ax
    push bx
    mov bl, al
    
    shr al, 4
    call .print_nibble
    
    mov al, bl
    and al, 0x0F
    call .print_nibble
    
    pop bx
    pop ax
    ret

.print_nibble:
    cmp al, 9
    jg .letter
    add al, '0'
    jmp .print
.letter:
    add al, 'A' - 10
.print:
    mov ah, 0x0E
    int 0x10
    ret

; SI = string 1 (input), DI = string 2 (cmd)
; Retorna ZF=1 si iguales
strcmp:
    pusha
.loop:
    mov al, [si]
    mov bl, [di]
    cmp al, bl
    jne .notequal
    cmp al, 0
    je .equal
    inc si
    inc di
    jmp .loop
.notequal:
    popa
    or al, 1    ; Clear ZF
    ret
.equal:
    popa
    cmp al, al  ; Set ZF
    ret

; Check if SI starts with "echo "
strncmp_echo:
    pusha
    mov di, CMD_ECHO
    mov cx, 5   ; Length of "echo "
.loop:
    mov al, [si]
    mov bl, [di]
    cmp al, bl
    jne .notequal
    inc si
    inc di
    loop .loop
    popa
    cmp al, al ; Set ZF
    ret
.notequal:
    popa
    or al, 1
    ret

; Datos

MSG_WELCOME: db "Bienvenido a BlurryOS v0.3", 13, 10, "Escribe 'help' para ver comandos.", 13, 10, 0
MSG_PROMPT: db "BlurryOS> ", 0
MSG_UNKNOWN: db "Comando desconocido.", 13, 10, 0
MSG_HELP: db "Comandos disponibles:", 13, 10, " - help: Muestra esta ayuda", 13, 10, " - clear: Limpia la pantalla", 13, 10, " - reboot: Reinicia el sistema", 13, 10, " - shutdown: Apaga (HLT) el sistema", 13, 10, " - echo [txt]: Imprime texto", 13, 10, " - time: Muestra hora UTC", 13, 10, " - info: Info del sistema", 13, 10, " - ver: Version del OS", 13, 10, 0
MSG_SHUTDOWN: db "Sistema detenido. Puede apagar el equipo.", 13, 10, 0
MSG_VER: db "BlurryOS v0.3 - Creado en ASM", 13, 10, 0
MSG_MEM: db "Memoria Base: ", 0
MSG_VID: db "Modo Video: ", 0

CMD_HELP: db "help", 0
CMD_CLEAR: db "clear", 0
CMD_REBOOT: db "reboot", 0
CMD_SHUTDOWN: db "shutdown", 0
CMD_ECHO: db "echo ", 0
CMD_TIME: db "time", 0
CMD_INFO: db "info", 0
CMD_VER: db "ver", 0

WORD_SIZE: dw 0
WRD: times 64 db 0

keymap:
%include "keymap.inc"

; Relleno para asegurar que tenemos suficientes sectores para leer (10 sectores = 5120 bytes)
times 5120-($-$$) db 0
