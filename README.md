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

ENTRY(loader) tells the linker that loader is the entry point of the kernel, where execution should begin. . = 0x00100000 sets the starting memory address to 1 MB because memory below 1mb is used by the BIOS. ALIGN(0x1000) aligns sections to 4 KB boundaries. The .text, .data and .bss sections organise the program. .text holds the code rodata read-only data, .data initialised data and .bss uninitialised data.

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

## Task 2 - Basic C in kernel

Purpose: Extend the kernel so that it can set up its own stack and call three C functions from loader.asm

Kmain.c

``` c
int sum_of_three(int a, int b, int c)
{
    return a + b + c;
}
```

``` c
int factorial(int n)
{
    int result = 1;
    for (int i = 2; i <= n; i++)
        result = result * i;
    return result;
}
```

``` c
int max_of_two(int a, int b)
{
    if (a > b)
        return a;
    return b;
}
```
I implemented three functions to demonstrate different programming concepts.

Sum_of_three demonstrates basic arithmetic by adding three integers together. Factorial demonstrates the use of a loop to multiply numbers together until the required value is reached. Max_of_two demonstrates the use of a condition to compare two integers and return the larger one. Because the kernel doesnt have an underlying os or library so only basic cmds could be used so each program returns the results.

``` nasm
section .bss
align 4
kernel_stack:
    resb KERNEL_STACK_SIZE
```

A stack is required because C functions use it to store information such as function arguments, return addresses and local variables. resb KERNEL_STACK_SIZE reserves 4096 bytes (4 KB) of memory for the kernel stack. align 4 ensures that the stack is aligned to a 4-byte boundary. 

```nasm
mov esp, kernel_stack + KERNEL_STACK_SIZE
```

This sets esp to the top of the allocated stack. The stack grows downwards in memory meaning new values are pushed towards lower memory addresses. Therefore, esp needs to start at the highest address of the reserved stack rather than the beginning.

``` nasm
push dword 3
push dword 2
push dword 1
call sum_of_three
add esp, 12
mov ebx, eax
```
Arguments are pushed onto the stack in reverse order because of the 32-bit C calling convention this means the last argument is pushed first. The call instruction transfers execution to the C function. Once the function finishes its return value is placed in eax. add esp, 12 removes the three arguments from the stack it is 12 because each argument is 4 bytes. mov ebx, eax copies the returned result into ebx so that it can be checked later in the qemu log. 

I repeat this process for all three functions, copying each result into a separate register:

ebx stores the result of sum_of_three.

ecx stores the result of factorial.

eax stores the result of max_of_two.

I also kept 0xCAFEBABE in esi to demonstrate that its value survives the C function calls. 

#### makefile changes

``` make
source/kmain.o: source/kmain.c
	gcc $(CFLAGS) source/kmain.c -o source/kmain.o
```
I added a new rule to compile kmain.c into an object file called kmain.o.

```make
CFLAGS = -m32 -nostdlib -nostdinc -fno-builtin -fno-stack-protector \
         -nostartfiles -nodefaultlibs -Wall -Wextra -c
```
The CFLAGS variable contains the compiler options:

-m32 compiles the program for 32-bit architecture.

-nostdlib prevents linking against the standard C library.

-nostdinc prevents the use of standard include directories.

-fno-builtin stops GCC from treating certain functions as built-in library functions.

-fno-stack-protector disables stack protection features that require additional runtime support.

-nostartfiles and -nodefaultlibs prevent standard startup files and default libraries from being linked.

-Wall -Wextra enable additional compiler warnings.

-c compiles the source file into an object file without linking it.

I also added source/kmain.o to the prerequisites and linking command for kernel.elf. This ensures that the C functions are included in the final kernel executable.

#### Problems

Initially, the Makefile attempted to link the kernel without building kmain.o. This happened because I had not included source/kmain.o as a prerequisite in the kernel.elf rule I fixed this by adding it to the prerequisites and linking command ensuring that the C object file was built before the kernel was linked.

#### Results

Before calling the C functions, the registers showed:

EAX=2BADB002 which is the Multiboot magic value provided by Grub.

ESI=CAFEBABE which I set in the assembly code as a way to check that the original value was preserved.

ESP was set to the top of the allocated kernel stack.

sum_of_three(1,2,3) = ebx00000006 = 6

factorial(5) =  ecx00000078 = 120

max_of_two(7,42) = eax0000002a = 42

The final esp value was 00102000. Showing that the stack pointer returned to its original position after the function calls. This confirms that the arguments pushed onto the stack were correctly removed using add esp. 

![alt text](Task2_Results.png)