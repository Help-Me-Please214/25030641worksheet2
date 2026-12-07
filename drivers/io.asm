global outb

; outb(port, data) - send one byte to an I/O port
; stack: [esp + 8] = data, [esp + 4] = port, [esp] = return address
outb:
    mov al, [esp + 8]       ; the byte to send
    mov dx, [esp + 4]       ; the port number
    out dx, al              ; send it to the hardware
    ret