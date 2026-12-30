# First program: x3 must end up as 12
    addi x1, x0, 5
    addi x2, x0, 7
    add  x3, x1, x2
done:
    jal  x0, done        # park here forever
