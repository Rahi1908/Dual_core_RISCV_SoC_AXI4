#define UART_TX     (*(volatile unsigned int *)0x10000000)
#define UART_STATUS (*(volatile unsigned int *)0x10000004)
#define LOCK        (*(volatile unsigned int *)0x20000000)
#define CORE1_EN    (*(volatile unsigned int *)0x20000008)
#define COUNTER     (*(volatile unsigned int *)0x00002000)
#define DONE1       (*(volatile unsigned int *)0x00002004)
#define N 50

static void putc_(char c) { while (UART_STATUS & 1); UART_TX = c; }
static void puts_(const char *s) { while (*s) putc_(*s++); }
static void puthex(unsigned v) {
    for (int i = 28; i >= 0; i -= 4) {
        unsigned d = (v >> i) & 0xF;
        putc_(d < 10 ? '0' + d : 'a' + d - 10);
    }
}

void main(void) {
    COUNTER = 0;
    DONE1   = 0;
    CORE1_EN = 1;                       // release core 1

    for (int i = 0; i < N; i++) {
        while (LOCK);                   // acquire
        unsigned t = COUNTER;
        COUNTER = t + 1;
        LOCK = 0;                       // release
    }

    while (!DONE1);                     // wait for core 1
    puts_("counter=");
    puthex(COUNTER);
    putc_('\n');
    puts_(COUNTER == 2 * N ? "PASS\n" : "FAIL\n");
    while (1);
}
