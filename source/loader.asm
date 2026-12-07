global loader                   ; entry symbol for ELF

extern sum_of_three             ;  C functions defined in kmain.c
extern factorial
extern max_of_two
extern kmain

MAGIC_NUMBER equ 0x1BADB002     ; GRUB looks for this to recognise a kernel
FLAGS        equ 0x0            ; multiboot flags
CHECKSUM     equ -MAGIC_NUMBER  ; magic + flags + checksum must equal 0

KERNEL_STACK_SIZE equ 4096      ; size of the stack (4 KB)

section .bss                    ; uninitialised memory for the stack
align 4
kernel_stack:
    resb KERNEL_STACK_SIZE

section .text
align 4                         ; header must be 4-byte aligned
    dd MAGIC_NUMBER
    dd FLAGS
    dd CHECKSUM

loader:                         ; GRUB jumps here
    mov esp, kernel_stack + KERNEL_STACK_SIZE
    mov esi, 0xCAFEBABE       ; the value we look for in the log

    ; sum_of_three(1, 2, 3) -> 6
    push dword 3                ; arguments pushed in reverse order
    push dword 2
    push dword 1
    call sum_of_three           ; result returned in eax
    add esp, 12                 ; removes 3 arguments (3 x 4 bytes)
    mov ebx, eax                ; keep result in ebx

    ; factorial(5) -> 120
    push dword 5
    call factorial
    add esp, 4
    mov ecx, eax                ; keep result in ecx

    ; max_of_two(7, 42) -> 42 (stays in eax)
    push dword 42
    push dword 7
    call max_of_two
    add esp, 8

call kmain                  ; draw on the screen
.loop:
    jmp .loop                   ; loop forever: there's nothing to return to