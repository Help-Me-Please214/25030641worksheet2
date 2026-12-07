# 25030641worksheet2 - Cameron Gifford(25030641)
I completed this project independently, using Claude to help format the README. I also used Claude to assist with implementing parts of Task 3 due to time constraints.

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

mov eax, 0xCAFEBABE places a known value into the eax register. This makes it possible to check whether the kernel successfully ran by examining the register values in the QEMU log. The .loop section creates an infinite loop using jmp .loop. This is necessary because there is no operating system or driver underneath the kernel to return control to. Unlike previous assembly programs, the kernel cannot simply return to driver.c, so it must remain running.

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

## Task 3 - Framebuffer and API

Purpose : Create a framebuffer driver that allows the kernel to display text on the screen, with a 2D API to clear the screen, move the cursor, change text colours and print strings and numbers.

How the framebuffer works (Memory mapped I/O)

```c
static volatile char *fb = (volatile char *) 0x000B8000;

fb[i * 2] = c;           /* the character */
fb[i * 2 + 1] = attr;    /* its colour */
```

The framebuffer is an area of memory that is directly connected to the display. In this case, the screen uses VGA text mode, which has a resolution of 80 columns by 25 rows. The framebuffer starts at memory address 0xB8000. Each screen position takes up 2 bytes:

The first byte stores the character to display.

The second byte stores the character's colour attributes

The character is written to fb[i * 2], while its colour is written to fb[i * 2 + 1]. The pointer is declared as volatile because the framebuffer is connected to hardware. This tells the compiler that every read and write must actually happen. 

Moving the cursor (I/O ports)

```nasm
outb:
    mov al, [esp + 8]
    mov dx, [esp + 4]
    out dx, al
    ret
```

Unlike the framebuffer, the VGA cursor is controlled through I/O ports rather than memory addresses. The out instruction sends a byte to a hardware I/O port. C cannot directly execute this instruction, so I used a small assembly function called outb to allow the C code to communicate with the hardware. The function takes two arguments from the stack:

[esp + 4] contains the I/O port.

[esp + 8] contains the data to send.

These values are loaded into DX and AL respectively before the out instruction sends the byte to the specified port. The cursor is controlled using ports 0x3D4 and 0x3D5. Since the cursor position is 16 bits but each port operation sends one byte, the position must be sent in two parts. The high byte is selected using command 14 and the low byte using command 15. This allows the driver to update the cursor to the correct screen position.

The 2D API

```c
void fb_move(unsigned short x, unsigned short y)
{
    cursor_x = x;
    cursor_y = y;
    fb_move_cursor(y * FB_WIDTH + x);
}
```

The 2D API provides simpler functions for controlling the framebuffer without having to work directly with memory addresses each time. The fb_move function changes the cursor position using an X and Y coordinate. The framebuffer stores its positions as a single number rather than separate coordinates, so the function converts them using:

[
position = (y \times 80) + x
]

This calculates the correct position in the framebuffer based on the row and column. The other functions provide the following features: 

-fb_clear clears the screen by filling the framebuffer with blank characters.

-fb_set_colour changes the text and background colours. The upper 4 bits represent the background colour, while the lower 4 bits represent the foreground colour.

fb_write_char displays an individual character at the current cursor position. It also handles newlines and automatically moves to the next line when the end of a row is reached.

fb_write_string displays a complete string by repeatedly writing individual characters until it reaches the null terminator (0), similar to the string handling from Worksheet 1.

fb_write_number converts an integer into individual digits so that it can be displayed on the screen. Because extracting digits using division gives them in reverse order, the function needs to print them in reverse to display the correct number.

These functions make it easier to display information on the screen without having to manually access the framebuffer each time.

Makefile changes

I updated the Makefile to support the additional driver files and headers.

I introduced an OBJECTS variable to keep track of the object files required to build the kernel. This makes the Makefile easier to maintain because new object files can be added to one list rather than repeatedly changing individual commands. I also introduced pattern rules using %.o. These allow Make to automatically compile different source files into object files without needing a separate rule for every file. For example, the C pattern rule builds an object file from a corresponding C source file, while the NASM pattern rule does the same for assembly files. I added -I. to the compiler flags so that the compiler can find the required driver header files in the project directory. I also added a run-curses target to start QEMU using its curses display mode. This allows the kernel's framebuffer output to be viewed directly inside the terminal.

Problems:

 I encountered a few issues when updating the Makefile and adding the new driver files.

1 Undefined reference to kmain

I initially encountered an undefined reference to kmain when linking the kernel. This happened because the required source file had not been saved before attempting to build the project.

After saving the file and rebuilding, the linker was able to find the function.

2 Duplicate kernel.elf rule

I also encountered an issue with having duplicate rules for kernel.elf in the Makefile. This caused problems when trying to combine the original build instructions with the new driver files.

I resolved this by updating the existing rule to include the new object files rather than creating a separate rule for the same target.

#### Results

![alt text](Task3_Output.png) 

The screenshot shows the framebuffer driver working successfully.

The initial greeting is displayed in white, followed by the results from the three C functions implemented in Task 2, now displayed in green directly on the screen rather than only being visible in the QEMU log. Finally, red text is displayed at coordinate (30, 12), demonstrating that fb_move can position the cursor using X and Y coordinates. This confirms that the framebuffer driver and 2D API are working, including text output, number conversion, colour changes and cursor positioning.