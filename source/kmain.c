/* kmain.c – C functions called from loader.asm. have to use plain C because there is no C library */
#include "drivers/frame_buffer.h"

/* Sum three integers */
int sum_of_three(int a, int b, int c)
{
    return a + b + c;
}

/* Calculate the factorial of a number */
int factorial(int n)
{
    int result = 1;

    for (int i = 2; i <= n; i++)
    {
        result = result * i;
    }

    return result;
}

/* Return the larger of two integers */
int max_of_two(int a, int b)
{
    if (a > b)
    {
        return a;
    }

    return b;
}

/* the text screen is memory-mapped at 0xB8000: 2 bytes per character */
void kmain(void)
{
    fb_set_colour(FB_WHITE, FB_BLACK);
    fb_clear();
    fb_write_string("Hello from my kernel!\n");

    fb_set_colour(FB_GREEN, FB_BLACK);
    fb_write_string("sum_of_three(1,2,3) = ");
    fb_write_number(sum_of_three(1, 2, 3));
    fb_write_string("\nfactorial(5) = ");
    fb_write_number(factorial(5));
    fb_write_string("\nmax_of_two(7,42) = ");
    fb_write_number(max_of_two(7, 42));

    fb_set_colour(FB_RED, FB_BLACK);
    fb_move(30, 12);                    /* jump to the middle of the screen */
    fb_write_string("fb_move works");
}