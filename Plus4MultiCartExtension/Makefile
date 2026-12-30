OPTS = -v -Wtype-mismatch --color -l $(@:bin=lst) --vicelabels $(@:bin=vice) -f plain

.PRECIOUS: %.inc

all: lo.bin hi.bin

%.inc: %.json
	./makecart.py -e $< -o $@

%.bin: %.inc main.asm
	acme $(OPTS) -o $@ $^

lo.bin: extension.bin
	dd if=$< of=$@ bs=16384 count=1

hi.bin: extension.bin
	dd if=$< of=$@ bs=16384 count=1 skip=1

clean:
	rm -f *.crt *.bin *.lst *.inc *.mon *.vice
