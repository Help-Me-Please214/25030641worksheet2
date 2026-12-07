#include "drivers/io.h"
#include "drivers/frame_buffer.h"

#define FB_WIDTH  80                    /* text screen is 80 x 25 characters */
#define FB_HEIGHT 25
#define FB_COMMAND_PORT 0x3D4           /* cursor is controlled through these I/O ports */
#define FB_DATA_PORT    0x3D5
#define FB_HIGH_BYTE_COMMAND 14
#define FB_LOW_BYTE_COMMAND  15

static volatile char *fb = (volatile char *) 0x000B8000;  /* screen memory */
static unsigned short cursor_x = 0, cursor_y = 0;
static unsigned char colour = 0x0F;     /* high 4 bits background, low 4 bits foreground */

/* each cell is 2 bytes: the character, then its colour */
static void fb_write_cell(unsigned int i, char c, unsigned char attr)
{
    fb[i * 2] = c;
    fb[i * 2 + 1] = attr;
}

/* the hardware cursor position is 16 bits, sent one byte at a time */
static void fb_move_cursor(unsigned short pos)
{
    outb(FB_COMMAND_PORT, FB_HIGH_BYTE_COMMAND);
    outb(FB_DATA_PORT, (pos >> 8) & 0xFF);
    outb(FB_COMMAND_PORT, FB_LOW_BYTE_COMMAND);
    outb(FB_DATA_PORT, pos & 0xFF);
}

void fb_move(unsigned short x, unsigned short y)
{
    cursor_x = x;
    cursor_y = y;
    fb_move_cursor(y * FB_WIDTH + x);   /* 2D (x, y) -> position in the 1D screen */
}

void fb_set_colour(unsigned char fg, unsigned char bg)
{
    colour = (bg << 4) | (fg & 0x0F);
}

void fb_clear(void)
{
    for (unsigned int i = 0; i < FB_WIDTH * FB_HEIGHT; i++)
        fb_write_cell(i, ' ', colour);
    fb_move(0, 0);
}

void fb_write_char(char c)
{
    if (c == '\n') {                    /* newline: start of the next row */
        cursor_x = 0;
        cursor_y++;
    } else {
        fb_write_cell(cursor_y * FB_WIDTH + cursor_x, c, colour);
        cursor_x++;
        if (cursor_x >= FB_WIDTH) {     /* wrap at the end of a line */
            cursor_x = 0;
            cursor_y++;
        }
    }
    if (cursor_y >= FB_HEIGHT)          /* past the bottom: back to the top */
        cursor_y = 0;
    fb_move(cursor_x, cursor_y);
}

void fb_write_string(const char *s)
{
    while (*s)                          /* strings end with 0, like in worksheet 1 */
        fb_write_char(*s++);
}

void fb_write_number(int n)
{
    char digits[12];
    int i = 0;

    if (n == 0) {
        fb_write_char('0');
        return;
    }
    if (n < 0) {
        fb_write_char('-');
        n = -n;
    }
    while (n > 0) {                     /* digits come out backwards... */
        digits[i++] = '0' + (n % 10);
        n /= 10;
    }
    while (i > 0)                       /* ...so print them in reverse */
        fb_write_char(digits[--i]);
}