b0 = open('core0.bin','rb').read(); b1 = open('core1.bin','rb').read()
assert len(b0) <= 0x0F00, "core0 image too big: %d" % len(b0)
assert len(b1) <= 0x0F00, "core1 image too big: %d" % len(b1)
img = b0.ljust(0x1000, b'\0') + b1
img = img.ljust((len(img)+3)//4*4, b'\0')
with open('fw.hex','w') as f:
    for i in range(0, len(img), 4):
        f.write('%08x\n' % int.from_bytes(img[i:i+4], 'little'))
