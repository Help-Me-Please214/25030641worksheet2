global loader                   ; entry symbol for ELF

MAGIC_NUMBER equ 0x1BADB002     ; GRUB looks for this to recognise a kernel
FLAGS        equ 0x0            ; multiboot flags
CHECKSUM     equ -MAGIC_NUMBER  ; magic + flags + checksum must equal 0

section .text
align 4                         ; header must be 4-byte aligned
    dd MAGIC_NUMBER
    dd FLAGS
    dd CHECKSUM

loader:                         ; GRUB jumps here
    mov eax, 0xCAFEBABE         ; the value we look for in the log
.loop:
    jmp .loop                   ; loop forever: there's nothing to return to