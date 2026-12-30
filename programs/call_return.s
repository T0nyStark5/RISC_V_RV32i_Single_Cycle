# call_return: JAL to call, JALR to return, with the return address in x1
    addi x10, x0, 5
    jal  x1, double          # call 1: x10 = 10, x1 = 0x08
    addi x20, x1, 0          # save return address of call 1
    jal  x1, double          # call 2: x10 = 20, x1 = 0x10
    addi x21, x1, 0          # save return address of call 2
    jal  x1, addten          # call 3: x10 = 30, x1 = 0x18
    jal  x0, done            # jump over the functions
double:
    add  x10, x10, x10
    jalr x0, x1, 0           # return
addten:
    addi x10, x10, 10
    jalr x0, x1, 1           # return; the odd offset checks that bit 0 of the target is cleared
done:
    jal  x0, done
# End: x10 = 30, x1 = 0x18, x20 = 8, x21 = 0x10
