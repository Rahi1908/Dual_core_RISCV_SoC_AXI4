#define LOCK    (*(volatile unsigned int *)0x20000000)
#define COUNTER (*(volatile unsigned int *)0x00002000)
#define DONE1   (*(volatile unsigned int *)0x00002004)
#define N 50

void main(void) {
    for (int i = 0; i < N; i++) {
        while (LOCK);
        unsigned t = COUNTER;
        COUNTER = t + 1;
        LOCK = 0;
    }
    DONE1 = 1;
    while (1);
}
