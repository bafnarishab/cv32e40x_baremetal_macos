volatile int result __attribute__((section(".result"))) = 0;

int x[5] = {-2, 4, -1, 8, 3};

int main()
{
    int sum = 0;

    for (int i = 0; i < 5; i++) {
        int y = (x[i] > 0) ? x[i] : 0;
        sum += y;
    }

    result = sum;

    while (1);
}