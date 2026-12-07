# compiler flags for kernel C code: 32-bit, no C library or start-up files
CFLAGS = -m32 -nostdlib -nostdinc -fno-builtin -fno-stack-protector \
         -nostartfiles -nodefaultlibs -Wall -Wextra -c

# default: build the bootable CD image
all: os.iso

# assemble the loader (32-bit ELF object)
source/loader.o: source/loader.asm
	nasm -f elf32 source/loader.asm -o source/loader.o

# compile the C functions called from the loader
source/kmain.o: source/kmain.c
	gcc $(CFLAGS) source/kmain.c -o source/kmain.o

# link into the kernel, using the linker script (load at 1 MB)
kernel.elf: source/loader.o source/kmain.o source/link.ld
	ld -T source/link.ld -melf_i386 source/loader.o source/kmain.o -o kernel.elf

# copy the kernel into the GRUB folder and build the ISO
os.iso: kernel.elf iso/boot/grub/menu.lst
	cp kernel.elf iso/boot/kernel.elf
	genisoimage -R -b boot/grub/stage2_eltorito -no-emul-boot \
		-boot-load-size 4 -A os -input-charset utf8 -quiet \
		-boot-info-table -o os.iso iso

# boot it in qemu, logging the CPU state to logQ.txt
run: os.iso
	qemu-system-i386 -nographic -boot d -cdrom os.iso -m 32 -d cpu -D logQ.txt

clean:
	rm -f source/*.o kernel.elf iso/boot/kernel.elf os.iso logQ.txt