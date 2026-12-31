# -Wtype-mismatch 
OPTS = -v --color
BINOPTS = $(OPTS) -l $(@:bin=lst) --vicelabels $(@:bin=vice) -f plain
PRGOPTS = $(OPTS) -l $(@:prg=lst) --vicelabels $(@:prg=vice) -f cbm
XPLUS4_OPTS = -sidcart -controlport11device 3


all: rom.bin romboot.bin driver.prg

%.crt: %.bin
	cartconv -i $^ -o $@ -t c1lo -n $<
	
rom.bin: rom.asm main.asm
	acme $(BINOPTS) -o $@ $<

romboot.bin: rom.asm main.asm
	acme $(BINOPTS) -DENABLE_BOOT=1 -o $@ $<
	
driver.prg: driver.asm main.asm
	acme $(PRGOPTS) -DENABLE_PRG=1 -o $@ $<
	
%.bas: %.txt
	tmpfile=$$(mktemp); \
	grep -v '^!' $< >> $$tmpfile; \
	petcat -w3 -o $@ -- $$tmpfile; \
	rm -f $$tmpfile

test: driver.prg
	echo "ll \"$(<:prx=vice)\"" > xplus4.mon
	echo "break .breakhere" >> xplus4.mon
	xplus4 -moncommands xplus4.mon $(XPLUS4_OPTS) $<

testrom: rom.bin
	echo "ll \"$(<:bin=vice)\"" > xplus4.mon
	echo "break .breakpt" >> xplus4.mon
	xplus4 -moncommands xplus4.mon $(XPLUS4_OPTS) -c1lo $<

testboot: romboot.bin
	echo "ll \"$(<:bin=vice)\"" > xplus4.mon
	echo "break .breakpt" >> xplus4.mon
	xplus4 -moncommands xplus4.mon $(XPLUS4_OPTS) -c1lo $<
	
clean:
	rm -f *.crt *.bin *.lst *.inc *.mon *.vice *.prg *.bas
