/* kmain.c – C functions called from loader.asm. have to use plain C because there is no C library */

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