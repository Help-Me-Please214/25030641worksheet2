#ifndef INCLUDE_FRAME_BUFFER_H
#define INCLUDE_FRAME_BUFFER_H

#define FB_BLACK 0
#define FB_GREEN 2
#define FB_RED   4
#define FB_WHITE 15

void fb_clear(void);
void fb_move(unsigned short x, unsigned short y);
void fb_set_colour(unsigned char fg, unsigned char bg);
void fb_write_char(char c);
void fb_write_string(const char *s);
void fb_write_number(int n);

#endif