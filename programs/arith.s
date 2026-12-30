# arith: ALU operations, shifts, LUI/AUIPC, and a write to x0 that must be ignored
    lui   x1, 0xABCDE        # x1  = 0xABCDE000
    auipc x2, 1              # x2  = PC(4) + 0x1000 = 0x00001004
    addi  x3, x0, -16        # x3  = 0xFFFFFFF0
    srai  x4, x3, 2          # x4  = 0xFFFFFFFC  (arithmetic shift keeps the sign)
    srli  x5, x3, 28         # x5  = 0x0000000F  (logical shift fills with zeros)
    slli  x6, x5, 4          # x6  = 0x000000F0
    slt   x7, x3, x0         # x7  = 1  (-16 < 0, signed)
    sltu  x8, x3, x0         # x8  = 0  (0xFFFFFFF0 < 0, unsigned)
    sub   x9, x0, x5         # x9  = 0xFFFFFFF1  (-15)
    addi  x0, x0, 5          # write to x0: must be ignored
    add   x12, x0, x0        # x12 = 0
    xor   x13, x3, x5        # x13 = 0xFFFFFFFF
    and   x14, x3, x6        # x14 = 0x000000F0
    or    x15, x5, x6        # x15 = 0x000000FF
    sra   x16, x3, x5        # x16 = 0xFFFFFFFF  (shift by 15)
    sll   x17, x5, x5        # x17 = 0x00078000
    srl   x18, x3, x5        # x18 = 0x0001FFFF
    slti  x19, x3, -15       # x19 = 1  (-16 < -15)
    sltiu x20, x0, 1         # x20 = 1  (0 < 1)
done:
    jal   x0, done
