# fib: first 10 Fibonacci numbers stored to memory words 0..9, then x1 = fib(10)
    addi x1, x0, 0           # a = fib(0)
    addi x2, x0, 1           # b = fib(1)
    addi x3, x0, 0           # i = 0
    addi x4, x0, 10          # n = 10
    addi x5, x0, 0           # byte address of mem[i]
loop:
    sw   x1, 0(x5)           # mem[i] = fib(i)
    add  x6, x1, x2          # next = a + b
    addi x1, x2, 0           # a = b
    addi x2, x6, 0           # b = next
    addi x5, x5, 4
    addi x3, x3, 1
    blt  x3, x4, loop        # backward branch
done:
    jal  x0, done
# End: x1 = 55, x2 = 89, x3 = 10, x5 = 40, x6 = 89
# mem[0..9] = 0 1 1 2 3 5 8 13 21 34
