# array_sum: build an 8-word array, add it up, then copy it to byte address 64
    addi x1, x0, 3
    sw   x1, 0(x0)
    addi x1, x0, 1
    sw   x1, 4(x0)
    addi x1, x0, 4
    sw   x1, 8(x0)
    addi x1, x0, 1
    sw   x1, 12(x0)
    addi x1, x0, 5
    sw   x1, 16(x0)
    addi x1, x0, 9
    sw   x1, 20(x0)
    addi x1, x0, 2
    sw   x1, 24(x0)
    addi x1, x0, 6
    sw   x1, 28(x0)
    # sum the array
    addi x10, x0, 0          # sum
    addi x11, x0, 0          # byte pointer
    addi x12, x0, 32         # end = 8 words * 4 bytes
sumloop:
    lw   x13, 0(x11)
    add  x10, x10, x13
    addi x11, x11, 4
    blt  x11, x12, sumloop
    # copy the array to byte address 64 (words 16..23)
    addi x11, x0, 0
copyloop:
    lw   x13, 0(x11)
    sw   x13, 64(x11)        # base register plus non-zero offset
    addi x11, x11, 4
    blt  x11, x12, copyloop
done:
    jal  x0, done
# End: x10 = 31, x11 = 32, x12 = 32, x13 = 6
# mem words 0..7 and 16..23 = 3 1 4 1 5 9 2 6
