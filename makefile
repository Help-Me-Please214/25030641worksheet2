# compiler flags for kernel C code: 32-bit, no C library or start-up files
CFLAGS = -I. -m32 -nostdlib -nostdinc -fno-builtin -fno-stack-protector \
         -nostartfiles -nodefaultlibs -Wall -Wextra -c

OBJECTS = source/loader.o source/kmain.o drivers/frame_buffer.o drivers/io.o

# default: build the bootable CD image
all: os.iso

kernel.elf: $(OBJECTS) source/link.ld
	ld -T source/link.ld -melf_i386 $(OBJECTS) -o kernel.elf

# pattern rules: how to build any .o from a .c or .asm file
%.o: %.c
	gcc $(CFLAGS) $< -o $@

%.o: %.asm
	nasm -f elf32 $< -o $@
# copy the kernel into the GRUB folder and build the ISO
os.iso: kernel.elf iso/boot/grub/menu.lst
	cp kernel.elf iso/boot/kernel.elf
	genisoimage -R -b boot/grub/stage2_eltorito -no-emul-boot \
		-boot-load-size 4 -A os -input-charset utf8 -quiet \
		-boot-info-table -o os.iso iso

# boot it in qemu, logging the CPU state to logQ.txt
run: os.iso
	qemu-system-i386 -nographic -boot d -cdrom os.iso -m 32 -d cpu -D logQ.txt

# boot with a visible text screen; quit via: telnet localhost 45454, then type quit
run-curses: os.iso
	qemu-system-i386 -display curses -monitor telnet::50641,server,nowait \
		-serial mon:stdio -boot d -cdrom os.iso -m 32 -d cpu -D logQ.txt

clean:
	rm -f source/*.o drivers/*.o kernel.elf iso/boot/kernel.elf os.iso logQ.txt