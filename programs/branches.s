# branches: every branch type, both taken and not taken, plus a backward loop
    # Phase 1: x1 = -1, x2 = 1  (signed and unsigned comparisons disagree)
    addi x1, x0, -1
    addi x2, x0, 1
    addi x10, x0, 0
    beq  x1, x2, s1          # not taken
    ori  x10, x10, 1         # runs
s1: bne  x1, x2, s2          # taken
    ori  x10, x10, 2         # skipped
s2: blt  x1, x2, s3          # taken   (signed: -1 < 1)
    ori  x10, x10, 4         # skipped
s3: bge  x1, x2, s4          # not taken
    ori  x10, x10, 8         # runs
s4: bltu x1, x2, s5          # not taken (unsigned: 0xFFFFFFFF > 1)
    ori  x10, x10, 16        # runs
s5: bgeu x1, x2, s6          # taken
    ori  x10, x10, 32        # skipped
    # Phase 2: x3 = x4 = 7  (equal operands)
s6: addi x3, x0, 7
    addi x4, x0, 7
    addi x11, x0, 0
    beq  x3, x4, u1          # taken
    ori  x11, x11, 1         # skipped
u1: bne  x3, x4, u2          # not taken
    ori  x11, x11, 2         # runs
u2: bge  x3, x4, u3          # taken
    ori  x11, x11, 4         # skipped
u3: bgeu x3, x4, u4          # taken
    ori  x11, x11, 8         # skipped
u4: blt  x3, x4, u5          # not taken
    ori  x11, x11, 16        # runs
u5: bltu x3, x4, u6          # not taken
    ori  x11, x11, 32        # runs
    # Phase 3: backward branch taken twice
u6: addi x5, x0, 0
    addi x6, x0, 3
back:
    addi x5, x5, 1
    bne  x5, x6, back
done:
    jal  x0, done
# End: x10 = 25 (1+8+16), x11 = 50 (2+16+32), x5 = 3, x6 = 3
