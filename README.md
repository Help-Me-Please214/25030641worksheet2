# 25030641worksheet2 - Cameron Gifford(25030641)
I worked on this alone Claude was used to format this README all explanations are my own.

**Build and run:** `make` builds `os.iso`; `make run` boots it in QEMU.

## Task 1 – Booting a kernel with GRUB

**Purpose:** A minimal kernel that GRUB can boot, which puts 0xCAFEBABE in eax to show the kernel booted.

#### How the boot works

Qemu emulates a PC. The BIOS runs first and attempts to boot from the CD image (os.iso). grub then starts as the bootloader and reads its configuration from menu.lst. Grub uses this configuration to locate and load kernel.elf into memory. Once loaded, Grub transfers execution to the kernel's entry point which is the loader label in loader.asm.

#### loader.asm

```nasm
MAGIC_NUMBER equ 0x1BADB002
FLAGS        equ 0x0
CHECKSUM     equ -MAGIC_NUMBER
```

These three values form the Multiboot header which allows Grub to recognise the kernel as an executable.

MAGIC_NUMBER is a specific value that Grub searches for to identify a Multiboot header.
FLAGS specifies additional boot options.
CHECKSUM is calculated by negating the magic number.

The three values must add up to zero because this is a requirement of the Multiboot specification. This allows Grub to check that the header is valid.


```nasm
loader:
    mov eax, 0xCAFEBABE
.loop:
    jmp .loop
```
The loader label is where the kernel begins executing.

mov eax, 0xCAFEBABE places a known value into the eax register. This makes it possible to check whether the kernel successfully ran by examining the register values in the Qemu log. The .loop section creates an infinite loop using jmp .loop. This is necessary because there is no operating system or driver underneath the kernel to return control to. Unlike the previous assembly programs, which could return to driver.c.


#### link.ld

The linker script controls how the kernel's different sections are arranged in memory.

ENTRY(loader) tells the linker that loader is the entry point of the kernel, where execution should begin. . = 0x00100000 sets the starting memory address to 1 MB because memory below 1mb is used by the BIOS. ALIGN(0x1000) aligns sections to 4 KB boundaries. The .text, .data and .bss sections organise the program code into .text holds the code rodata read-only data, .data initialised data and .bss uninitialised data.

#### Grub and the ISO

Grub is responsible for loading the kernel while menu.lst provides the instructions for which kernel to load when booting. The stage2_eltorito file contains the Grub bootloader used for booting from a CD image. genisoimage takes the contents of the iso/ directory and packages them into a bootable ISO image called os.iso this image is then used by qemu to emulate booting from a CD.

#### Makefile

```make
os.iso: kernel.elf iso/boot/grub/menu.lst
	cp kernel.elf iso/boot/kernel.elf
	genisoimage -R -b boot/grub/stage2_eltorito -no-emul-boot \
```
The process follows this order:

loader.o – NASM assembles loader.asm into an object file.

kernel.elf – The linker combines the object file using link.ld to produce the kernel executable.

os.iso – The kernel is copied into the ISO directory and genisoimage creates the bootable ISO.

make run – Starts qemu and boots the ISO image.

make clean – Removes generated files so the project can be rebuilt from scratch.


#### Problem: kernel not appearing in the log

![Task1_Only_Bios.png](Task1_Only_Bios.png)

Initially, the QEMU log only showed BIOS activity rather than the kernel executing. The problem was that Grub was waiting at its boot menu for a selection the kernel had not started running yet which explains why the log only showed BIOS instructions. This was because i had forgotten to boot the kernel before running it by pressing enter which allowed boot process to continue.

#### Result

![Task1_Grub_menu.png](Task1_Grub_menu.png)

The grub menu appeared successfully showing that the bootloader was working and could locate the kernel.

![Task1_Success.png](Task1_Success.png)

The qemu log shows EAX=cafebabe which proves loader.asm ran