OPTS = -v -Wtype-mismatch --color -l $(@:bin=lst) --vicelabels $(@:bin=vice) -f plain
X64SC_OPTS =

.PRECIOUS: %.inc

TEST_TARGET = multicart

EXTENSION_PATH = ../Plus4MultiCartRom2

all: multicart.bin

%.crt: %.bin
#~ 	cartconv -i $^ -o $@ -t plus4 -n $<
	cartconv -i $^ -o $@ -t c1lo -n $<
	
%.inc: %.json
	./makecart.py $< -o $@

%.bin: %.inc main.asm
	acme $(OPTS) -o $@ $^

test: $(TEST_TARGET).crt
	echo "ll \"$(<:crt=vice)\"" > xplus4.mon
	echo "break .breakpt" >> xplus4.mon
	xplus4 -moncommands xplus4.mon $(XPLUS4_OPTS) -functionlo "" -functionhi "" -cartcrt $<

lo.bin: $(TEST_TARGET).bin
	dd if=$< of=$@ bs=16384 count=1

hi.bin: $(TEST_TARGET).bin
	dd if=$< of=$@ bs=16384 count=1 skip=1
	
testfn: lo.bin hi.bin
	echo "ll \"multicart.vice\"" > xplus4.mon
	echo "break .breakpt" >> xplus4.mon
	xplus4 -moncommands xplus4.mon $(XPLUS4_OPTS) -c1lo "" -c1hi "" -c2lo "" -c2hi "" -functionlo lo.bin -functionhi hi.bin
	
testc1: lo.bin hi.bin
	echo "ll \"multicart.vice\"" > xplus4.mon
	echo "break .breakpt" >> xplus4.mon
	xplus4 -moncommands xplus4.mon $(XPLUS4_OPTS) -functionlo "" -functionhi "" -c1lo lo.bin -c1hi hi.bin -c2lo "" -c2hi ""
	
testc2: lo.bin hi.bin
	echo "ll \"multicart.vice\"" > xplus4.mon
	echo "break .breakpt" >> xplus4.mon
	xplus4 -moncommands xplus4.mon $(XPLUS4_OPTS) -functionlo "" -functionhi "" -c1lo "" -c1hi "" -c2lo lo.bin -c2hi hi.bin

testext: $(TEST_TARGET).crt $(EXTENSION_PATH)/lo.bin $(EXTENSION_PATH)/hi.bin
	echo "ll \"$(<:crt=vice)\"" > xplus4.mon
	echo "break .breakpt" >> xplus4.mon
	xplus4 -moncommands xplus4.mon $(XPLUS4_OPTS) -functionlo "" -functionhi "" -cartcrt $< -c2lo $(EXTENSION_PATH)/lo.bin -c2hi $(EXTENSION_PATH)/hi.bin
	
clean:
	rm -f *.crt *.bin *.lst *.inc *.mon *.vice
