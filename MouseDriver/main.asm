; PC ACIA MOUSE:
; https://bencsikszilveszter.hu/plus4/pc/pcegerdoc.htm

; SID CARD MOUSE
; http://bsz.amigaspirit.hu/nae/CAE_NAE_SIDcard-20210926-Hu.pdf

;>fd8d a1 - kártya amiga digital mode


.aciadata        =$FD00 ; ACIA data regiszter
.aciastatus      =$FD01 ; ACIA status regiszter
.aciacommand     =$FD02 ; ACIA command regiszter
.aciacontrol     =$FD03 ; ACIA control regiszter

.soldersBtn     =$FD80 ; Did mouse buttons
.SidMouseBtn     =$FD81 ; Did mouse buttons
.SidMouseX       =$FD82 ; x actual mouse position
.SidMouseY       =$FD83 ; y actual mouse position
.SidMouseTypeChk =$FD8E ; container byte to get mouse type (analog/digital)

.soldersX        =$FD59 ; Solder sid chip X
.soldersY        =$FD5A ; Solder sid chip Y

interruptRaster  =$FF0B ; Kövi megszak TEDcíme

bottonScreenModeCahnge          = $CEA0 ; Kép alja grafika visszakapcsolása ha kell (osztott mód későbbi beugrás hogy ne csak cc-nél működjön)
bottonScreenModeCahngeOriginal  = $CE9C ; Kép alja grafika visszakapcsolása ha kell (osztott mód)
casetteHandling                 = $CFBF ; Kazettámagnó, és óra kezelés
soungHandling                   = $CECD ; Hang kitartása
keyboardHandling                = $DB11 ; Billenytűolvasás
commandrowFirstCharCounting     = $DF87 ; Escape/J közepe a kurzorcím kiszámításához
commandrowActualCharCounting    = $D8A8 ; kurzor címének kiszámítása



; ### FUNCTIONS
                
;init *= .baseInit3
interruptHandle 
                LDX $ff1d               ; aktuális raszter mentése x-be, később innen szedjük ki, mikor jobban ráérünk

                LDA $FF09               ; ha raszter interrupt
                AND #$02
                BNE rasterInterru       ; akkor ugrás annak kezeléséhez
        ; check acia interrupt
noRasterInterru                         ; nem raszter interrupt
                LDA #$80
                BIT .aciastatus         ; check acia interrupt (bejövő RS232 egér adat)
                BPL contx
        ; egér bájtot berakni a saját pufferünkbe
addPuffer       LDA .aciadata           ; ACIA INCOMING BYTE
                LDY .pufferstart
                INY
                CPY #$09                ; pufferlength 
                BPL contx               ; ha a pufferstart kisebb vagy egyenlő pufferlength-nél, akkor nem tesszük le
                STY .pufferstart
                STA .pufferstart,y      ; save to puffer
        ; folytatás, mert kezeltük az ACIA-t
contx           JMP .jmpToRom

        ; ez már ide nem kell
;rasterInteOff   LDA $FF09
;                AND #$02
;                STA $FF09       ;raszter megszak törlése
;                RTS


        ; ---------- RASTER INTERRUPT ----------
rasterInterru
                TXA                     ; ha az aktuális raszter (amit a rutin elején x-be tettünk)
                BEQ renderMouse         ; egyezik az egér raszterével akkor ugrás -> renderelünk egérkurzort
                CLC                     ; ha esetleg 1 vagy 2 rasztersorral késve estünk be
                ADC #$02                ; akkor azt lekerekítjük, és
                AND #$Fc                ; FE ;  azt hazudjuk, hogy időben vagyunk, tehát 
                TAX                     ; eltesszük az X-be
                STX actualRaster        ; és az actualRaster-be is.. mert itt végre ráérünk betenni
                CPX mouseRaster         ; Az épp az egér aktuális sora
                BEQ renderMouse         ; -val egyezik az egér raszterével akkor ugrás -> renderelünk egérkurzort
skipDisplayMo   JMP skipDisplayMouse    ; különben kihagyjuk az egér kurzor megjelenítését, mert nem azért jött a megszak. (vagy screenmode, vagy kép alja, mert a soros egéeret már kezeltük)

        ; ----- kijelezzük az egérkurzort
renderMouse
;        inc $ff19 ; Keretszín a debughoz


                LDA #$80
                BIT .rsbcounter         ; check off display
                BPL skipDisplayMo       ; skipDisplayMou


        ; cursor Char on
                ; karakteres kurzor pointert a ZP pointerbe-be
                LDA .pointerCharCurLo   ;4
                STA .zeroPageLo         ;4
                LDA .pointerCharCurHi    ;4
                STA .zeroPageHi         ;4
                ; szín memória kijelzése
                LDY .MerCharX           ;4 ;44- - 92 Jajj
                LDA (.zeroPageLo),y     ;5-6 hanlde the color      ; szín kezelése
                EOR #$06                ;2
                STA (.zeroPageLo),y     ;5-6 hanlde the color      ; szín kezelése
                ; ZP pointer átváltása karakter területre
                CLC                     ;2 ;18- change the pointer to char address    ; a pointer karakter térképre mutasson
                LDA .zeroPageHi         ;4
                ADC #$04                ;2
                STA .zeroPageHi         ;4
                ; karakter invertálása
                LDA (.zeroPageLo),y     ;5-6
                EOR #$80                ;2 inverting karakter
                STA (.zeroPageLo),y     ;5-6
        ; cursor graph on
                ; grafikus kurzor pointert a ZP pointerbe-be
                LDA .pointerGraCurLo    ;4
                STA .zeroPageLo         ;4
                LDA .pointerGraCurHi    ;4
                STA .zeroPageHi         ;4
                ; invertálni a pixelt
                LDY #$00                ;2
                LDA (.zeroPageLo),y     ;5-6
                EOR .graCurCont         ;4
                STA (.zeroPageLo),y     ;5-6

displayRaster   
        ; if there is a splitmode change in mouse display       ; Ha az egérkurzor mellett raszter is van
                CPX splitScreen         ; ha osztott kpernyővel egyezik a megsazk raszterünk
                BEQ handRaChChrAtMou    ; akkor ugrunk oda, ahol ezt a váltást is kezeljük az egérkurzor kirajzolása után

                TXA                     ; ha a mostani raszter megszak egérkurzor miatt volt, 
                ADC #$08                ; de a következő sorban 
                CMP splitScreen         ; screenmode váltás lesz, 
                BEQ handRaChChrAtMouWait ; akkor ugrunk olyan helyre, ami kivárja, vált, és úgy fejezi be
                JMP skipHandRaChChr     ; különben kihagyjuk a screen mode váltós részt

handRaChChrAtMouWait
        ; kivárjuk a screenmode váltást
handRaChChOCik2 LDA $FF1D
                CMP splitScreen
                BCC handRaChChOCik2

        ; Handle Raster Change Character at mouse
        ; akkorra érünk ide, ha 3 raszter múlva váltani kell.. így beugorhatunk a ROM-ból kimásolt screenmode váltós részhez
handRaChChrAtMou
                JSR handRaChChO         ; karakteres módra váltás (rom rutin kimásolva)

;                CLC
;                LDA actualRaster
;                ADC #$16
;handRaChChrCik0 CMP $FF1D
;                BCS handRaChChrCik0

        ; várakozunk hogy biztos kirajzolódjon az (mindkét fajta) egérkurzor.
                LDX #$00
dispMouWaitInxR INX
                CPX #$40 ;30 ; várni 0
                BNE dispMouWaitInxR

                JMP handRaForward       ; ugrás a végére.. kijelzések visszaállítása, stb...

        ; ide akkor kerülünk, ha nem kellett screenmode-ot váltani csak kurzort kijelezni
skipHandRaChChr 

;                CLC
;                LDA actualRaster
;                ADC #$17
;skipHandRaChCik CMP $FF1D
;                BCS skipHandRaChCik

         ; If it is the first row, he have other delaytime      ; ha ez a első sor akkor más időzítésre van szükség
                LDA #$34; $3A is better in p01 real machine test
                STA .tmpbyte

                LDA mouseRaster ; splitScreen
                BEQ firstRow
                CMP #$C0
                BEQ lastRow
                JMP dispMouWait

skipDisplayMou  JMP skipDisplayMouse

        ; ha a képernyő utolsó sorában van az egérkurzor
lastRow
                LDA #$38 ;3F is better in p01 real machine test
                STA .tmpbyte
                JMP dispMouWait

        ; ha a képernyő első sorában van az egérkurzor
firstRow
                LDA #$28 ;2D is better in p01 real machine test
                STA .tmpbyte
        ; várakozunk az egérkurzor kirajzolásához
dispMouWait
                LDX #$00
dispMouWaitInxx INX
                CPX .tmpbyte            ; waiting 
                BNE dispMouWaitInxx

        ; itt már leszedhetjük az egérkurzort, visszaálélítunk mindent....
handRaForward
        ; karakteres kurzor helyének visszaállítása - szin
                LDA .pointerCharCurLo
                STA .zeroPageLo
                LDA .pointerCharCurHi
                STA .zeroPageHi
                ; a színmemóriában
                LDY .MerCharX           ;4 ;44- - 92 Jajj
                LDA (.zeroPageLo),y     ;5-6 hanlde the color      ; szín kezelése
                EOR #$06                ;2
                STA (.zeroPageLo),y     ;5-6 hanlde the color      ; szín kezelése

                ; ZP pointer átváltása karakter területre (changeToCharMo)
                CLC                     ;2 ;18- change the pointer to char address    ; a pointer karakter térképre mutasson
                LDA .zeroPageHi         ;4
                ADC #$04                ;2
                STA .zeroPageHi         ;4
        ; karakteres kurzor helyének visszaállítása - adat
                ; a karakter memóriában
                LDA (.zeroPageLo),y     ;5-6
                EOR #$80                ;2 inverting karakter
                STA (.zeroPageLo),y     ;5-6
               
        ; grafikus kurzor helyének visszaállítása
                LDA .pointerGraCurLo
                STA .zeroPageLo
                LDA .pointerGraCurHi
                STA .zeroPageHi

                LDY #$00
                LDA (.zeroPageLo),y
                EOR .graCurCont
                STA (.zeroPageLo),y

                JMP skipCount
;        ; ----- egérkurzor kijelzés vége

skipDisplayMouse
;        INC $ff19 ; Keretszín a debughoz
                CPX splitScreen
                BEQ handRaChChr      ; 

handRaChChrRts
;checkBigInte     
                CPX #$D0
                BNE skipCount
; itt van a nagy kép vége rész

        ; Big interrupt
handRaChGraRts
!ifdef ENABLE_PRG {
                PHA
                LDA #<bottonScreenModeCahnge ; #$A0                ; később kell beugrani, hogy ne csak eredeti cc-kor működjön
                STA .addrRomCall+4
                LDA #>bottonScreenModeCahnge ; #$CE
                STA .addrRomCall+5
                PLA
                JSR .addrRomCall
} else {
;                PHA
;                LDA #$A0
;                STA $05F0 ; address of subroutine to execute
;                LDA #$CE
;                STA $05F1
;                LDA #$00
;                STA $05F4 ; status register for subroutine call
;                PLA
;                STA $05F2 ; value of A for subroutine call
;                STX $05F3 ; value of X for subroutine call
;                        LDX #$00        
;                        LDA #$01
;                JSR $05F0
                jsr $cea0
}

                JSR interruptHanBig     ; kép alján levő megszak rutin, bill leolvasás stb 
                JSR countMouCords       ; kurzor pozíciók kiszámítása           ; counting the Mouse Cords, all resolution
                JSR setCharPointer      ; karakteres kurzor pointer 
                JSR countGraCursorAddr  ; Grafikus kurzor memóriacímének kiszámítása
                JSR countMouRaster      ; Egérpozi raszterének kiszámítása a megszak-hoz
                STA mouseRaster         ; majd berakni a mouseRaster változóba

                JSR countGraCursorAddr  ; Grafikus kurzor memóriacímének kiszámítása
                JSR setNextRaster       ; majd berakni a setNextRaster változóba
        
;        ; itt lehet állítani a kurzor pointereket, ha nem akarjuk megjeleníteni
;        ; nem jó, mert RESET-kor úgy marad. Inkább nem kéne meglejeníteni nem 6-ttal kéne andolni, ahnem 00 val
;                LDA .rsbcounter
;                AND #$80
;                CMP #$80
;                BNE skipDisplayOff
;                LDA #$10
;                STA .pointerGraCurLo    ;.zeroPageLo
;                STA .pointerGraCurHi    ;.zeroPageHi
;                STA .pointerCharCurLo
;                STA .pointerCharCurHi


skipDisplayOff

;        ; meg kell nézni a 0312 0313 -at, és ha nem $ce42 van benne, akkor behívni a mbig inte végén
;chkRasBigInte   LDA $0312
;                CMP #$42                ;
;                BEQ chkRasBigNoCall

;chkRasBigInte2  LDA $0313
;                CMP #$CE                ;
;                BEQ chkRasBigNoCall
;chkRasBigInteCall
;        ; itt lehetne meghívni
;        ; Vissza kell lapoznom, és úgy hívni JMP-t!!
;chkRasBigNoCall RTS


                LDA $FF09
                AND #$02
                STA $FF09               ;raszter megszak törlése


                JMP backx           

skipCount
                JSR setNextRaster

                LDA $FF09
                AND #$02
                STA $FF09               ;raszter megszak törlése
                
backx
; az 1.2-esben kivettem, hogy rá tudjak építeni
; nop
; nop
; nop
; nop
; nop

; Sukko: The following 2 lines were uncommented in 1.1 (r01 and p01) and the above was not present
;        LDA #$00
;        STA actualRaster        ; actualRaster törlése.. nem szükségszerű - törölhető, ha nem kell

;        DEC $ff19

;        LDA #$DE
;        STA $ff19
;        LDA #$EE
;        STA $ff19


                JMP .jmpToRom           ; $FCBE

handRaChGra
!ifdef ENABLE_PRG {
                PHA
                LDA #>bottonScreenModeCahngeOriginal ; #$9c
                STA .addrRomCall+4
                LDA #>bottonScreenModeCahngeOriginal ; #$CE
                STA .addrRomCall+5
                PLA
                JSR .addrRomCall        ;JSR $CE9c               ; to graphical mode
                JMP handRaChGraRts
} else {
;                PHA
;                LDA #$9C
;                STA $05F0 ; address of subroutine to execute
;                LDA #$CE
;                STA $05F1
;                LDA #$00
;                STA $05F4 ; status register for subroutine call
;                PLA
;                STA $05F2 ; value of A for subroutine call
;                STX $05F3 ; value of X for subroutine call
;                        LDX #$00        
;                        LDA #$01
;                JSR $05F0
                jsr $ce9c
}
                JMP handRaChGraRts

       ; rima raszteres osztottképernyő váltás
handRaChChr     
                JSR handRaChChO
                JMP handRaChChrRts

        ; eza kép alján futó gyári megszak rutin átírva
        ; copied from ROM
        ; azért van JSR .addrRomCall hívások tömkelege itt, mert ROM hívást kell hívni RAM alól, és ehhez kell a lapozós ugrás, ami $0409-re részre kerül, 
        ; de miután ezeket csak egszer használom, nem tettem ki változóba
interruptHanBig 
;                PHA
;                LDA #$bf
;                STA .addrRomCall+4
;                LDA #$Cf
;                STA .addrRomCall+5
;                PLA
;                JSR .addrRomCall        ;JSR $CFBF       ; magnó kezelés
!ifndef ENABLE_PRG {
        ;        PHA
;                LDA #$BF
;                STA $05F0 ; address of subroutine to execute
;                LDA #$CF
;                STA $05F1
;                LDA #$00
;                STA $05F4 ; status register for subroutine call
;                PLA
;                STA $05F2 ; value of A for subroutine call
;                STX $05F3 ; value of X for subroutine call
;                        LDX #$00        
;                        LDA #$01
;                JSR $05F0
        jsr $CFBF ; original rom case
;        JSR $CEF0 ; Jiffy dos case $ce43-ból
} else {
                PHA
                LDA #<casetteHandling ; #$bf
                STA .addrRomCall+4
                LDA #>casetteHandling ; #$Cf
                STA .addrRomCall+5
                PLA
                JSR .addrRomCall        ;JSR $CFBF       ; hang beállítása
}

!ifndef ENABLE_PRG {
;                PHA
;                LDA #$CD
;                STA $05F0 ; address of subroutine to execute
;                LDA #$CE
;                STA $05F1
;                LDA #$00
;                STA $05F4 ; status register for subroutine call
;                PLA
;                STA $05F2 ; value of A for subroutine call
;                STX $05F3 ; value of X for subroutine call
;                        LDX #$00        
;                        LDA #$01
;                JSR $05F0

        JSR $CECD
} else {
                PHA
                LDA #<soungHandling ; #$cd
                STA .addrRomCall+4
                LDA #>soungHandling ; #$CE
                STA .addrRomCall+5
                PLA
                JSR .addrRomCall        ;JSR $CECD
}


                LDA $FB         ; from original interrupt routin
                PHA
                LDA #$00
                STA $FB 
                PHP
                ;CLI                    ; eredeti ROM rutinban itt már törli a CLI-t, de ha én itt törlöm, kifagy, mert az addrRomCall-hoz kell tartani
                                        ; azért mert el van lapozva a basic-kernal felülről


!ifndef ENABLE_PRG {
;                PHA
;                LDA #$11
;                STA $05F0 ; address of subroutine to execute
;                LDA #$DB
;                STA $05F1
;                LDA #$00
;                STA $05F4 ; status register for subroutine call
;                PLA
;                STA $05F2 ; value of A for subroutine call
;                STX $05F3 ; value of X for subroutine call
;                        LDX #$00        
;                        LDA #$01
;                JSR $05F0

        JSR $DB11
} else {
                PHA
                LDA #<keyboardHandling ; #$11
                STA .addrRomCall+4
                LDA #>keyboardHandling ; #$db
                STA .addrRomCall+5
                PLA
                JSR .addrRomCall        ;JSR $DB11       ; bill lekérdezés
}

                PLP
                PLA
                STA $FB
                RTS

        ; kövi raszter megszak érték kiszámítása
countMouRaster  LDA .MerCharY           ; a számítás az egér karakteres Y kordinátájából van
                ASL
                ASL
                ASL                     ; 8-al szorozva
countMouRts     RTS


;# Interrupt routin from ROM - it switches the screenmodes
        ; change screen to char mode in $A3
        ; copied from ROM
handRaChChO     BIT $83
                BVC handRaChGrORTS
                LDA #$08
                STA $FF14
                LDA $FF06
                AND #$DF
                TAY
                LDA $FF07
                AND #$EF
                TAX
                LDA $FF12
                ORA $07FA
                PHA

                CLC
                LDA splitScreen         ; #$A3
                ADC #$02
handRaChChOCik0 CMP $FF1D
                BCS handRaChChOCik0

                PLA
                STA $FF12
                STY $FF06
                STX $FF07
                RTS

        ; change screen to graphic mode at bottom of screen
        ; copied from ROM
handRaChGrO     CMP #$D0
                BCC handRaChGrORTS
                LDX #$83
                BEQ handRaChGrORTS
                BPL handRaChGrHiRes     ; tehát hiRes
                LDA $FF07
                ORA #$10
                STA $FF07
handRaChGrHiRes LDA $FF06
                ORA #$20
                STA $FF06
                LDA $FF12
                AND #$FB
                STA $FF12
                LDA $07FB
                STA $FF04
handRaChGrORTS  RTS




        ; kiszámítja / beállítja a kövi raszter megszak értékét
setNextRaster
        lda mouseRaster         ; Betöltjük a mouseRaster értékét
        cmp splitScreen         ; Összehasonlítjuk a splitScreen értékkel
        bcc checkMouseRaster    ; Ha mouseRaster kisebb, ugorjunk a checkMouseRaster címre
        jmp checkSplitScreen    ; Egyébként ugorjunk a checkSplitScreen címre

checkMouseRaster
        lda $FF1D               ; Betöltjük az actualRaster értékét
        cmp mouseRaster         ; Összehasonlítjuk a mouseRaster értékkel
        bcc setMouseRaster      ; Ha actualRaster kisebb, ugorjunk a setMouseRaster címre
        cmp splitScreen         ; Összehasonlítjuk a splitScreen értékkel
        bcc setSplitScreen      ; Ha actualRaster kisebb, ugorjunk a setSplitScreen címre
        cmp #$D0                ; Összehasonlítjuk a ccRaster értékkel
        bcc setCCRaster         ; Ha actualRaster kisebb, ugorjunk a setCCRaster címre
        jmp setMouseRaster      ; Egyébként ugorjunk a setMouseRaster címre

checkSplitScreen
        lda $FF1D               ; Betöltjük az actualRaster értékét
        cmp splitScreen         ; Összehasonlítjuk a splitScreen értékkel
        bcc setSplitScreen      ; Ha actualRaster kisebb, ugorjunk a setSplitScreen címre
        cmp mouseRaster         ; Összehasonlítjuk a mouseRaster értékkel
        bcc setMouseRaster      ; Ha actualRaster kisebb, ugorjunk a setMouseRaster címre
        cmp #$D0                ; Összehasonlítjuk a ccRaster értékkel
        bcc setCCRaster         ; Ha actualRaster kisebb, ugorjunk a setCCRaster címre
        jmp setSplitScreen      ; Egyébként ugorjunk a setSplitScreen címre

setMouseRaster
        lda mouseRaster         ; Betöltjük a mouseRaster értékét
        BEQ setMoSe
        SEC
        sbc #$02
        
setMoSe sta interruptRaster     ; Beállítjuk az interruptRaster értékét
        rts

setSplitScreen
        lda splitScreen         ; Betöltjük a splitScreen értékét
        SEC
        sbc #$02
        sta interruptRaster     ; Beállítjuk az interruptRaster értékét
        rts

setCCRaster
        lda #$D0                ; Betöltjük a ccRaster értékét
        SEC
        sbc #$02
        sta interruptRaster     ; Beállítjuk az interruptRaster értékét
        rts
done
        rts                     ; Visszatérés a főprogramhoz






















        ; egér kurzor pozició kiszámítása
countMouCords   

                LDA #$00
                STA .MerLimBtn
                JSR keyMouse
                JSR keyExit

                LDA .oldPositionX       ; use the oldPosition bytes as a .rsb2 and .rsb3
                PHA
                LDA .oldPositionY
                PHA
                JSR rsmFillFromPuffer   ; fill the RSM bytes from the puffer    ; töltöm az egér bájtjait a pufferből
                JSR rsmcountpos         ; acia count position                   ; acia pozíció számítás
                PLA
                STA .oldPositionY
                PLA
                STA .oldPositionX

;                ; TODO - chkSidChip-et alakítani status -osra
;                JSR chkSidChip
;                CMP #$00
;                BEQ skipSid







; TODO itt kell megcsinálni, hogy at rsbcounter
; 7. bit: displayCursor
; 6. bit: isSolder 1351
; 5. bit: Digital Amiga mouse
; 4. bit: ACIA mouse

; amikor nullázzuk, akkor csak az utcsó 2 bitet kell nullázni
; a push-nál mindegy.
; a vizsgálatokál AND-al ki kell választani a 0-1 bitet és azt vizsga rsbcounter esetén
; initkor berakni a megfelelő biteket
; bsz-t megkérdezni, mitől fagy le a loader-e


                LDA .rsbcounter
                TAX
                AND #$20
                CMP #$20
                BEQ amigaMouse          ; ha amiga mouse van az initkor
                TXA
                AND #$40
                CMP #$40
                BEQ c1351MouseJSR       ; ha c1351 mouse van az initkor
                JMP skipSid ;countingbuttons

;                LDA .SidMouseTypeChk
;                AND #$10                ; 0f
;                CMP #$10                ; 0f
;                BEQ amigaMouse          ; SID AMIGA mouse handler
c1351MouseJSR   JSR c1351Mouse          ; 1351 mouse handling



skipSid         CLC                     ; Mindenképp ugrás 
                BCC countingbuttons

amigaMouse      JSR sidmou              ; SID AMIGA mouse handler

countingbuttons JSR countOtherRes       ; Other resolution coordinates (like multicolor and char modes)
                JSR handleClick         ; handle the pushed buttons in command mode
                JSR fillLastMouSta      ; Fill last mouse states        ; tölteni az old field-eket a változáskövetésekhez
                RTS

;interruptContin JMP intecon

; # RS-232 MOUSE HANDLE

;# PUFFER Functions

        ; Fill rs mouse registers from puffer
rsmFillFromPuffer               
                LDY #$00                ; search the firt element that is a first mouse byte
pufNext         INY
                CPY #$09                ; pufferlength
                BEQ pufProcessedRTS
                LDA .pufferstart,y
                AND #$40
                CMP #$40
                BNE pufNext             ; yeah, we found it
                TYA                     ; so check the starus to other 2 bites too.. We got it or not
                CLC
                ADC #$01                ; 2nek lell lenie mert az egérből 2 plusz bájt jön a starter után  
                CMP .pufferstart        ; 
                BMI pufHasData          ; BCC; yeah, there are the 3 byte in the puffer.. ;  (ha nagyobb vagy =
pufProcessedRTS RTS    

pufHasData      JSR shiftFroPuffer      ; drop possible broken bytes, and set   ; eldobjuk a lehetséges törött bájtokat, és beállíjuk
                TAX                     ; pointer to mouse start byte           ; a mutatót az egér első bájtjára
                AND #$40
                CMP #$40
                BEQ rsFirstByte         ; that is the first byte                ; ez az első bájt
                BNE pufHasData          ; jmp

rsFirstByte     TXA
                STA .rsb1               ; fill 1. byte

                LDA .pufferstart+1
                AND #$40
                CMP #$40
                BEQ skipread

                LDA .pufferstart+2
                AND #$40
                CMP #$40
                BEQ skipread

                JSR shiftFroPuffer
                STA .oldPositionX ; .rsb2               ; fill 2. byte
                JSR shiftFroPuffer
                STA .oldPositionY ; .rsb3               ; fill 3. byte
        ;----------
bckCnt          LDA .rsbcounter
                AND #$F0
                ORA #$02
;                LDA #$02                ; beállítjuk a számlálót $02-re hogy kezeljünk egy render ciklust, úgy is folytononsan, ha nem érkezik meg 3 bájt az egértől
                STA .rsbcounter         ; set the counter to $02 to handle one render event without to get new 3 byte from the mouse
                RTS

skipread        ; nullázzuk a poikat
                LDA .rsb1
                AND #$70
                STA .rsb1
                LDA #$00
                STA .oldPositionX ; .rsb2
                STA .oldPositionY ; .rsb3
                JMP bckCnt

        ; shift one byte from FIFO buffer
shiftFroPuffer
                LDY #$01
                LDA .pufferstart,y      ; load 1.st byte from puffer            
                PHA                     ; save the first byte to return         

                LDY #$02                ; "from"
                LDX #$01                ; "to"
pufferMove      LDA .pufferstart,y      ; load from
                STA .pufferstart,x      ; save to
                INY
                INX
                CPY #$0A                ; pufferlength +1
                BNE pufferMove          ; ugrás ha nem = 
                DEC .pufferstart

                PLA 
                RTS
                
        ; add to FIFO puffer -- NOT USED -- raszterből fut, nek mülön hívásként
;rsmouAddPuffer  LDA .aciastatus
;                AND #$08        ; 
;                CMP #$08
;                BEQ addPuffer
;                rts
;addPuffer
;                LDA .aciadata           ; ACIA INCOMING BYTE
;                LDY .pufferstart
;                CpY #$06 
;                BPL addPufferRts        ; ha kisebb 9nél, vagy egyenlő akkor nem tesszük le
;                INY
;                STY .pufferstart
;                STA .pufferstart,y      ; save to puffer
;addPufferRts    RTS

        ; INIT ACIA - NEED SEI
aciaInit        LDA #$00                ; Init the acia chip for serial mosuse 7bit + 1stopbit, incoming
                STA .aciastatus
                LDA #$01                ; 05 volt régen, de az akkor kell, ha küldünk is
                STA .aciacommand
                LDA #$38
                STA .aciacontrol
                RTS

        ; CLEAR ACIA temp bytes                 ; ACIA ideiglenes bájtjainak törlése
aciaRsbClear
                LDY .rsb1
                TYA
                PHA
                LDA #$00
                LDX #$00
aciacikx        INX
                STA .rsbcounter,X       ; clear the rsbcounter too!
                CPX #$04                ; 4 bájt, hosszú az egér kordinata tárolo
                BEQ aciaCikExit         ; NEED SIMPLIFY BY BNE (bne, ha nem 0)
                LDY #$00
                BEQ aciacikx
aciaCikExit
                PLA
                AND #$F0
                STA .rsb1
                RTS

;aciaRsbClearS1  LDA #$00
;                LDX #$00
;aciacik         INX
;                STA .rsbcounter,X       ; clear the rsbcounter too!
;                CPX #$04
;                BEQ aciartsx             ; NEED SIMPLIFY BY BNE (bne, ha nem 0)
;                LDY #$00
;                BEQ aciacikx
;aciartsx        RTS


;intecon
;;                DEC $ff19
;                STA $ff3E       ; to ROM
;                JMP .jmpToRom
;                ;JMP (.pointerForRtsLo)  ; We handle the interrupt routin with a pointer, not just (CE0E)

        ; Collect the bytes                     ; A byte-ok begyüjtése
rsmcountpos     LDA .rsbcounter
        ; --------------
                AND #$0f
;                ORA #$02

                CMP #$02        ; counter is 2, that means
                BEQ regularProc ;       regular processing
                CMP #$01        ; counter is 1, that means 
                BEQ keepBtnProc ;       have to keep the last button states 
                CMP #$00        ; counter is 0, that means 
                BEQ keepBtnProc;regularProc ;       regular processing that made a clear
                RTS
        ; have to keep the last button, but delete the coordinates to handle a missing values 
        ; that is come up because of async acia and sync cordinate counting
keepBtnProc     LDA .rsb1
                AND #$70;E0
                STA .rsb1
                LDA #$00
                STA .oldPositionX ; .rsb2
                STA .oldPositionY ; .rsb3
        ; ------------
                LDA .rsbcounter
                AND #$F0

                STA .rsbcounter

regularProc     LDA .rsb1       ; handle the buttons from serial mouse
                AND #$30
                ASL
                ASL
                ROL
                PHP
                LSR
                PLP
                ROR
                ORA .MerLimBtn
                STA .MerLimBtn ;.Rs2Btn     ; Acc: BTNs

                ;LDY #$07        ; X N eed to countpos function (X move byte .baseAddr,y)

                LDA .rsb1       ; from first byte
                AND #$03        ; get the X move upper 2 bits
                ASL
                ASL
                ASL
                ASL
                ASL
                ASL
                CLC
                ADC .oldPositionX ; .rsb2       ; add the 2 byte (7 bit + előjel)
                ; Acc: X delay
rsmcountposX    
                ;PHA
                ;JSR countpos    ; counting serial mouse x coordinate 
                ;PLA
                
                ;PHA
                ;LDY #$01        ; #$01
                ;JSR countpos    ; counting merge mouse x coordinate
                ;PLA

                PHA
                JSR countpos320 ; counting merge 320 mouse x coordinate
                PLA

                ;LDY #$08        ; Y Need to countpos function (y move byte .baseAddr,y)

                LDA .rsb1       ; from first byte
                AND #$0C        ; get the Y move upper 2 bits
                ASL
                ASL
                ASL
                ASL
                CLC
                ADC .oldPositionY ; .rsb3       ; add the 2 bytes (7 bit + előjel)
                ; Acc: Y delay
rsmcountposY    
                ;PHA
                ;JSR countpos    ; counting serial mouse y coordinate 
                ;PLA

                ;PHA
                ;LDY #$02        ; #$02
                ;JSR countpos    ; counting merge mouse y coordinate
                ;PLA

                PHA
                JSR countpos200 ; counting merge 200 mouse y coordinate
                PLA

                LDA .rsbcounter
        ; -----
                AND #$0F
;                ORA #$02



                CMP #$00
                BNE decRsb
                JSR aciaRsbClear
                RTS

decRsb          DEC .rsbcounter
rRTS            RTS
; # RS-232 MOUSE HANDLE


; ### FUNCTIONS
; --- TODO BE KELL épíTENI ----------------------------
chkSidChip      LDX #$00
chkSidChipInx   INX
                LDA $FD40
                CMP $FD40
                BNE thereIsNoSid
                CPX #$4F
                BEQ thereIsSid
                JMP chkSidChipInx
thereIsSid      LDA #$01
                RTS
thereIsNoSid    LDA #$00
                RTS


; counting the position - the move is in the acc
;countpos        CMP #$00                ; if the move (displacement)
;                BEQ rsmcountpos_othermouse ; jump if no move 
;                BPL rsmpozitiv          ; If the direction is positive (right)
;                BMI rsmneagtiv          ; else negative (left)
;                ; handle the neagtiv move
;rsmneagtiv      EOR #$FF                ; to negate move 
;                CLC                     ; Carry = 0
;                ADC #$01                ; add 1
;                STA .tmpbyte            ; put the move to tempbyte
;                LDA .baseAddr,y         ; 
;                SEC                     ; 
;                SBC .tmpbyte            ; negate the move
;                BCC rsmcountpos_zer     ; if less than zero, then jump 
;                STA .baseAddr,y         ; put the result to the mouse cordinate (RS-232 MOUSE 0-255 X/Y)
;                RTS
;                ; handle the positive move
;rsmpozitiv      CLC
;                ADC .baseAddr,y         ; RS-232 MOUSE 0-255
;                BCS rsmcountpos_max     ; if overflow (carry)
;                STA .baseAddr,y         ; put the result to the mouse cordinate (RS-232 MOUSE 0-255 X/Y)
;                RTS
;                ; handle the neagtiv result
;rsmcountpos_zer LDA #0                  ; Let the result 0
;                STA .baseAddr,y         ; put the result to the mouse cordinate (RS-232 MOUSE 0-255 X/Y)
;                RTS
;                ; handle the overflow result
;rsmcountpos_max LDA #255                ; Let the result 255
;                STA .baseAddr,y         ; put the result to the mouse cordinate (RS-232 MOUSE 0-255 X/Y)
;rsmcountpos_othermouse RTS






; 320 limit hires X - the move is in the acc
countpos320     CMP #$00 
                BEQ countpos320rts      ; no move
                BPL countpos320pos      ; if positive (right)
                BMI countpos320neg      ; if negative (left) - todo don't need.. else :)
                ; handle the neagtiv move
countpos320neg  EOR #$FF                ; to negate move 
                CLC                     ; Carry = 0
                ADC #$01                ; add 1
                STA .tmpbyte            ; put the move to tempbyte

                LDA .MerLimX
                SEC
                SBC .tmpbyte
                STA .MerLimX
                LDA .MerLimXHi
                SBC #$00
                STA .MerLimXHi
                BCC countpos320_zer
countpos320rts  RTS
                ; handle the positive move
countpos320pos  CLC
                ADC .MerLimX
                STA .MerLimX
                LDA #$00
                ADC .MerLimXHi
                STA .MerLimXHi
                CMP #$01
                BCS countpos320chk      ; If Hi byte 1 that checks the 40 in low 
                RTS
countpos320chk  LDA .MerLimX 
                CMP #$40
                BCS countpos320_max
                RTS
                ; handle the neagtiv result
countpos320_zer LDA #$00                ; the result let 0
                STA .MerLimX            ; set Rs2X 
                STA .MerLimXHi          ; handle upper byte
                RTS
                ; handle the overflow result
countpos320_max LDA #$3F                ; the result let 299 (0-299)
                STA .MerLimX            ; set Rs2X
                LDA #$01
                STA  .MerLimXHi         ; handle upper byte
                RTS

; 200 limit hires y - the move is in the acc
countpos200     CMP #$00 
                BEQ countposrts200      ; no move               ; ha nem mozdultunk
                BPL pozitiv200          ; if positive (right)   ; ha pozitív, tehát jobbra
                BMI neagtiv200          ; if negative (left)    ; tehát balra
neagtiv200      EOR #$FF                ; to negate move        ; negálni az elmozdulást
                CLC                     ; Carry = 0
                ADC #$01                ; add 1
                STA .tmpbyte            ; save move to the tempbyte

                LDA .MerLimY            ; 
                SEC                     ; 
                SBC .tmpbyte            ; to negate move        ; kivonni az elmozdulást
                BCC countpos200_zer     ; if underflow jump zero; ha alulcsordulás lett, akkor ugrás
                STA .MerLimY            ; save the result       ; berakni az eredményt RS-232 MOUSE 0-255 X-be
                RTS
pozitiv200      CLC
                ADC .MerLimY            ; MOUSE 0-255
                CMP #$C7                ; compare to max 200    ; Limitálni 200-ban
                BCS countpos200_max     ; if over jump to max   ; ha felül (carry)
                STA .MerLimY            ; save the result       ; berakni az MOUSE 0-255 X-be
                RTS

countpos200_zer LDA #$00                ; let the result 0      ; Az eredmény legyen min 0
                STA .MerLimY            ; set y                 ; y értékének beállítása
                RTS

countpos200_max LDA #$C7                ; let the result 199    ; Az eredmény legyen max 199 (0-199)
                STA .MerLimY            ; set y                 ; y értékének beállítása
countposrts200  RTS     


; calculates the coordinates of lower resolutions               ; kiszámolja az alacsonyabb felbontások kordinátáit
countOtherRes   LDA #$FF
                CLC
                ADC .MerLimXHi          ; HiRes upper to carry  ; felső bájt a carry-be
                LDA .MerLimX            ; HiRes lower           ; alsó
                ROR
                STA .MerHiColX          ; HiCol (180)
                LSR
                LSR
                STA .MerCharX           ; CharX (40)

                LDA .MerLimY            ; HiRes (200)
                LSR
                LSR
                LSR
                STA .MerCharY           ; CharY (20)
                RTS



; ### FUNCTIONS


; ## SID mouse handler -- (info: NEED SEI)
sidInit         ; NEED TO DETECT SID CARD!!


; TODO - valahol szar a detektálás F0 lesz az rsbcounter-ben $0429 ... és fordítva van az Y a CAE-n mint a YAPE-n

                JSR chkSidChip
                CMP #$00
                BEQ mouseInitRts ; skipSid

                LDA #$00
                STA .oldPositionX
                STA .oldPositionY
                LDA .soldersX           ; Check the SID analogue port
                CMP #$FF                ; If there is not c1351 mouse                           ; ha nincs commodore egér az analóg porton
                BNE commodoreMouse; mouseInitRts        ; handles the digital amiga mouse                       ; Akkor Amiga egeret kezelünk digitális módban
                ; DIGITAL MODE ON (for AMIGA MOUSE)
                ; This two rows set the port on card to DIGITAL amiga mouse
amigaMouseInit  LDA #$A1                ; Switch to digital mode                                ; ha van, akkor amiga digitális egér
                STA $FD8D               ; NST AUD EXT COFIG
                LDA .rsbcounter
                AND #$F0
                ORA #$20
                STA .rsbcounter

mouseInitRts    RTS                     ; else we remain in analog mode

commodoreMouse  LDA .rsbcounter
                AND #$F0
                ORA #$40
                STA .rsbcounter
                RTS

!ifdef ENABLE_PRG {
differenceCheck ;:
    ;LDA a          ; a értékének betöltése az A regiszterbe
    SEC            ; carry flag beállítása az összeadáshoz
    SBC .tmpbyte ; b          ; b értékének levonása az A regiszterből
    CMP #3         ; A regiszter összehasonlítása 3-mal
    BCC notDifferent ; Ha a különbség kisebb, mint 3, ugorj a notDifferent címre
    LDA #1         ; 1 betöltése az A regiszterbe (különbség nagyobb, mint 3)
    RTS            ; visszatérés a hívó kódhoz
notDifferent
    LDA #0         ; 0 betöltése az A regiszterbe (különbség kisebb, mint 3)
    RTS            ; visszatérés a hívó kódhoz
}


sidmou          JSR handleSidBtn
                
                LDX .SidMouseX          ; new SID mouse X position to X register                ; új SID egér X pozíció az X regiszterbe
                LDY #$00                ; It differs by zero bytes from the X coordinate storage (because it is                                         ; Nulla bájttal tér el az X cordináta tárhelyétől (mert az)
                JSR SidMouseCorCoun     ; X Sid Mouse Cordinata Counter                         ; X Sid egér Cordinata számláló

                LDX .SidMouseY          ; new SID mouse Y position to X register                ; új SID egér Y pozíció az X regiszterbe
                LDY #$01                ; it differs by one byte from the storage location of X cord because this is the location of y in memory        ; egy bájttal tér el az X cord tárhelyétől mert ez az y helye a memóriában
                JSR SidMouseCorCoun     ; Y Sid Mouse Cordinata Counter                         ; Y Sid egér Cordinata számláló
                RTS

        ; $FD8E B5: "Mouse type" flag: 0: "Amiga", 1: "Atari ST" (V1.4, V1.5+ versions only, others: 0)
        ; $FD8E B4: "Mouse mode" flag: 0: "analog", 1: "digital"
handleSidBtn    LDA #$00
                STA .tmpbyte            ; .SidBtn
                LDA .SidMouseTypeChk    ; checking whether it is digital (SID settings)         ; csekkolás, hogy digital-e (SID settings)
                AND #$10
                CMP #$10
                BNE sidanam             ; if zero jump to analog (there is just left button) LeftB ; ugrás ha nulla -> analóg (just bal gomb van) LeftB

siddigm         LDA .SidMouseBtn        ; sid digital mouse, need 6, 5 bit -> MidB és RigB
                EOR #$FF
                AND #$60
                STA .tmpbyte            ; save the 5 and 6 bit to tempbyte                      ; eltesszük a kész 6, 5 biten levő adatot

sidanam         LDA .SidMouseBtn        ; sid analog mouse, 5th bit forward and invert          ; sid analóg egér, 5. bitet előre, és invert
                EOR #$FF
                AND #$10
                ASL                     ; to left                                               ; balra toljuk 
                ASL
                ASL                     ; there is the 7. bit that is need                      ; Itt már megvan az 7. biten ami kell
                CLC
                ADC .tmpbyte

                ORA .MerLimBtn
                STA .MerLimBtn ;.SidBtn
                RTS

        ; This calculates the sign distribution from the old position and the newly scanned one         ; Ez számítja ki a régi pozi, és az újonnan beolvasottból a előjeles emlozdulást
SidMouseCorCoun TXA
                STA .tmpbyte
; INNEN lett módosítva

; prellegés kiküszöbölése
                CMP .oldPositionX,y     ; indexed for x or y 
                BEQ noSidMove
                BCS moveBigger          ; ugrás ha az Acc a nagyobb
                LDA .oldPositionX,y
                SEC                     ; carry flag beállítása az összeadáshoz
                SBC .tmpbyte            
                CMP #03                 ; A regiszter összehasonlítása 3-mal
                BCC noSidMove           ; Ha a különbség kisebb, mint 3, ugorj
                JMP directionChk
moveBigger                              ; az A a nagyobb, így simán a kivonás
                SEC                     ; carry flag beállítása az összeadáshoz
                SBC  .oldPositionX,y    
                CMP #03                 ; A regiszter összehasonlítása 3-mal
                BCC noSidMove           ; Ha a különbség kisebb, mint 3, ugorj a notDifferent címre
                JMP directionChk
; prellegés kiküszöbölése END

directionChk
                TXA
                STA .tmpbyte

                CMP .oldPositionX,y     ; indexed fot x or y
;                BEQ noSidMove           ; no move                                               ; nincs elmozdulás
                BCC kisebbNewPozi       ; left                                                  ; balra mozgás
                BCS nagyobbNewPozi      ; right                                                 ; jobbra mozgás

kisebbNewPozi   SEC
                SBC .oldPositionX,y     ; 
        ; here is the right move in the ACC                                             ; itt az ACC ba van a jobbra elmozdulás
!ifdef ENABLE_PRG {
                CLC
                ADC #$02                ; prellegés kiküszöbölése
}
                JMP countposPre

nagyobbNewPozi  LDA .oldPositionX,y     ; 
                SEC
                SBC .tmpbyte            ; 
                EOR #$FF
                ADC #$01                ; I don't know what this is for, but that's how it works; Hogy ez ide minek kell, azt nem tudom, de így működik
!ifdef ENABLE_PRG {
                SBC #$01                ; ; prellegés kiküszöbölése
}

countposPre     JSR c1351EndPosHand     ; c1351-es egér end position handling

                ; a 0-255ig levő poziletevést kiszedtem.
                ;INY
                ;PHA
                ;JSR countpos            ; merge mouse handling (Y = #$01)
                ;PLA
                ;INY
                ;INY
                ;INY
                ;PHA
                ;JSR countpos            ; SID mouse handling (Y = #$04)
                ;PLA
                ;DEY
                ;DEY
                ;DEY
                ;DEY

                PHA
                CPY #$01
                BEQ SidMouNext1
                JSR countpos320         ; the limitation of 320 for the X coordinate (HiRes)    ; a 320-as limitáció az X kordinátához (HiRes)
SidMouNext1     PLA

                PHA
                CPY #$00
                BEQ SidMouNext2
                JSR countpos200         ; Limit 200 to y                                        ; 200-as  limitáció az Y kordinátához (HiRes)
SidMouNext2     PLA
                JMP vegeSid             ; TODO - don't need

vegeSid         TXA                     ; save the new result to the old one                    ; Elmentjük az új értéket a régi érték helyére
                STA .oldPositionX,y     ; 

noSidMove       RTS



; ## solder's SIDcard 1351 mouse handler
; that uses this two address for hacky jump in the analogue coordinates 
; .oldMoveX  x move for SID 1351 hacky overflow
; .oldMoveY  y move for SID 1351 hacky overflow
c1351Mouse      NOP
                LDX .soldersX           ; new SID c1351 mouse X position to X register          ; új SID c1351 egér X pozíció az X regiszterbe

                LDY #$00                ; It differs by zero bytes from the X coordinate storage (because it is                                         ; Nulla bájttal tér el az X cordináta tárhelyétől (mert az)
                JSR SidMouseCorCoun     ; X Sid Mouse Cordinata Counter                         ; X Sid egér Cordinata számláló

                LDX .soldersY           ; new SID c1351 mouse Y position to X register           ; új SID c1351 egér Y pozíció az X regiszterbe
                LDY #$01                ; it differs by one byte from the storage location of X cord because this is the location of y in memory        ; egy bájttal tér el az X cord tárhelyétől mert ez az y helye a memóriában
                JSR SidMouseCorCoun     ; Y Sid Mouse Cordinata Counter                         ; Y Sid egér Cordinata számláló

handleC31Btn    LDA #$00
                STA .tmpbyte            ; .SidBtn

c1351right      LDA .soldersBtn         ; .SidMouseBtn        ; sid digital mouse, need 0, 4 bit -> RigB és LefB
                EOR #$FF
                AND #$01
                ASL                     ; to left                                               ; balra toljuk 
                ASL                     ; to left                                               ; balra toljuk 
                ASL                     ; to left                                               ; balra toljuk 
                ASL                     ; to left                                               ; balra toljuk 
                ASL                     ; to left                                               ; balra toljuk 
                STA .tmpbyte            ; save the 0 bit to tempbyte                            ; eltesszük a kész a 0 biten levő adatot

c1351left       LDA .soldersBtn         ; .SidMouseBtn        ; sid analog mouse, 5th bit forward and invert          ; sid analóg egér, 5. bitet előre, és invert
                EOR #$FF
                AND #$10
                ASL                     ; to left                                               ; balra toljuk 
                ASL
                ASL                     ; there is the 7. bit that is need                      ; Itt már megvan az 7. biten ami kell
                CLC
                ADC .tmpbyte

                ORA .MerLimBtn
                STA .MerLimBtn ;.SidBtn
                RTS

; ## solder SIDCard 1351 mouse handler (unique side with position)
c1351EndPosHand JSR c1351Yreverse       ; Change the move sign if it is an 1351, and Y          ;Y fordítása, ha ez 1351, és Y
                STA .tmpbyte
                BPL c1351HandleJump     ; if the displacement is positive, it is a jump         ; ha az elmozdulás pozitív, akkor ugrás
                EOR #$FF                ; if minus then sign change                             ; ha mínusz akkor előjelváltás
                CLC
                ADC #$01
c1351HandleJump CMP #$64                ; if the jump is smaller, than 100                      ; Ha 100 -nál kisebb az ugrás,
                BCC c1351normalmove     ; than just move                                        ; akkor sima mozgás
                LDA .oldMoveX,y         ; then end position                                     ; akkor végpzició
                RTS
c1351normalmove LDA .tmpbyte            ; if it's smaller, then nothing                         ; ha kisebb akkor semmi para
                STA .oldMoveX,y
                RTS

c1351Yreverse   PHA


; For real machine good direction - START
                LDA .rsbcounter
                AND #$40
                CMP #$40
                BEQ needReverse
; For real machine good direction - END


; For YAPE wrong direction - START
; Have to need check the version text too
;                LDA .SidMouseTypeChk
;                AND #$10
;                CMP #$10
;                BNE needReverse
; For YAPE wrong direction - END


                ;LDA .soldersX           ; if this is a 1351 mouse                               ; ha ez 1351-es egér
                ;CMP #$FF
                ;BNE needReverse         ; if you have a commodore mouse on the analog port      ; ha van commodore egér az analóg porton
                PLA
                RTS
needReverse     CPY #$01 ; Ide #$01 kell, de ha yape, akkor kéne invertálni, akkor #$00, de csak ha Y akkor kéne. :(
                BEQ needYReverse        ; if this is the Y                                      ; ha ez az Y kordináta
                PLA
                RTS
needYReverse    PLA
                EOR #$FF                ;then sign change                                       ; akkor előjelváltás
                CLC
                ADC #$01
                RTS

; ## SID mouse handler



; ### DISPLAY           ; Megjelenítők

;----------------------------------------------------------------------------------------------------------------------

countGraCursorAddr
!ifndef ENABLE_PRG {
        LDA .zeroPageLo         ; elbűvészkedjük a cuccot innen, aztán a végén majd visszatesszük
        PHA
        LDA .zeroPageHi
        PHA
}

                LDY .MerLimX
                LDX .MerLimY

                ; y első 5 bitje -> szorzom 40*8ccal és hozzáadom


                LDA #$00
                STA .zeroPageHi

                CLC
                TXA
                LSR
                LSR
                LSR
                ASL
                ASL
                ASL
!ifndef ENABLE_PRG {
                STA .tmpbyte
}
                STA .zeroPageLo

                ROL .zeroPageLo
                ROL .zeroPageHi
;                CLC    ; az ASL az ugyanaz
;                ROL .zeroPageLo
                ASL .zeroPageLo
                ROL .zeroPageHi

                CLC
!ifdef ENABLE_PRG {
;                TXA


                TXA
                LSR
                LSR
                LSR
                ASL
                ASL
                ASL
} else {
                LDA .tmpbyte
}
                ADC .zeroPageLo
                STA .zeroPageLo
                LDA #$00
                ADC .zeroPageHi
                STA .zeroPageHi

;                CLC             ; Ez lehetne asl és rol, és akko rnem kell a CLC
;                ROL .zeroPageLo ; Ez lehetne asl és rol, és akko rnem kell a CLC
                ASL .zeroPageLo ; 8cal szorozzuk
                ROL .zeroPageHi
                CLC
                ROL .zeroPageLo
                ROL .zeroPageHi
                CLC
                ROL .zeroPageLo
                ROL .zeroPageHi
        ; -- itt vagyunk meg a sor kezdetekkel

        ; x első 5 bitje -> egyel növelem a címeket
                CLC             ; 
                TYA
                AND #$F8

                CLC
                ADC .zeroPageLo
                STA .zeroPageLo
                LDA #$00
                ADC .zeroPageHi
                STA .zeroPageHi

                SEC
                LDA .MerLimXHi
                BEQ nextXXX

                CLC
                LDA #$01
                ADC .zeroPageHi
                STA .zeroPageHi
nextXXX NOP
        ; itt vagyunk meg a sorral.  Itt már a kockában leszünk

        ; y utcsó 3 bitje -> simáhn hozzáadom 

                CLC
                TXA
                AND #$07
                CLC
                ADC .zeroPageLo
                STA .zeroPageLo
                LDA #$00
                ADC .zeroPageHi
                STA .zeroPageHi

        ; betoljuk 2000-re
                CLC
                LDA #$20
                ADC .zeroPageHi
                STA .zeroPageHi

        ; Elrakjuk megtekintésre
                LDA .zeroPageLo
                STA .pointerGraCurLo    ;.zeroPageLo
                LDA .zeroPageHi
                STA .pointerGraCurHi    ;.zeroPageHi

; x utcsó 3 bitje -> adat meghatrozás

;;$83 marker
;;0 - 0 0000 - char
;;1 - 2 0010 - hires
;;2 - 6 0110 - hires - osztott
;;3 - a 1010 - multi 
;;4 - e 1110 - multi - osztott

;;osztott-e az $40
;;multi-e   az $80
;;char      az $00

                TYA
                AND #$07
                TAX
                LDA #$80
                JMP chkXX
nxtInx          LSR
                DEX
chkXX           CPX #$00
                BNE nxtInx

                ; If multicolor 
                LDX #$83        ; csekkoljuk hogy multi-e
                BIT $80
                BPL saveGraCur  ; nem multi

                TAX
                AND #$55
                sta .tmpbyte
                TXA
                AND #$AA
                LSR
                ORA .tmpbyte

saveGraCur
;                TAX
;                LDA .rsbcounter
;                AND #$80
;                CMP #$80
;                BNE skipDisplayCursor
;                TXA
                STA .graCurCont

!ifndef ENABLE_PRG {
        PLA
        STA .zeroPageHi
        PLA
        STA .zeroPageLo
}

                RTS
        ; ************** VÉGE *********************
                



        ; Set zero page address by x and y char cordinates
        ; ez beállítja a zero page cím-mutatót  az X és Y (koordinatat-t tartalmazó) regiszterek alapján (y-ben vagy az Y és Y -basn az X koordinata az indexelés miatt)
setZPPoiXY08    LDA #$00
                STA .zeroPageHi

                CLC
                TXA
                ASL
                ASL
                ASL
!ifndef ENABLE_PRG {
                STA .tmpbyte
}
                STA .zeroPageLo

                ROL .zeroPageLo
                ROL .zeroPageHi
                CLC
                ROL .zeroPageLo
                ROL .zeroPageHi

                CLC
!ifdef ENABLE_PRG {
                TXA
                ASL
                ASL
                ASL
} else {
                LDA .tmpbyte
}
                ADC .zeroPageLo
                STA .zeroPageLo
                LDA #$00
                ADC .zeroPageHi
                STA .zeroPageHi

                CLC
                LDA #<.colorMemory ; #$00 
                ADC .zeroPageLo
                STA .zeroPageLo
                LDA #>.colorMemory ; #$08
                ADC .zeroPageHi
                STA .zeroPageHi

                RTS


        ; set pointers to raster indexing
setCharPointer
                LDX .MerCharY           ; (X-ben van az Y kordinata, és Y -basn az X koordinata !!)
                LDY .MerCharX

                JSR setZPPoiXY08        ; beállítja a zero page cím-mutatót

                LDA .zeroPageLo         ; kitöltjük a karakteres kurzor pozícióját tároló helyre is.
                STA .pointerCharCurLo
                LDA .zeroPageHi
                STA .pointerCharCurHi

                RTS
        ; átváltja a mutatót, hogy Karakteres területre mutasson
changeToCharMo  CLC                     ;2 ;18- change the pointer to char address    ; a pointer karakter térképre mutasson
                LDA .zeroPageHi         ;4
                ADC #$04                ;2
                STA .zeroPageHi         ;4
                RTS                     ;6

        ; átváltja a mutatót, hogy Szín memória területre mutasson
changeToColorMo
                SEC                     ; change the pointer to char address    ; a pointer színtérképre mutasson
                LDA .zeroPageHi
                SBC #$04
                STA .zeroPageHi
                RTS


;----------------------------------------------------------------------------------------------------------------------------------------

; ### HANDLE EVENTS
handleClick     
                LDA $81         ; if it is a progam mode, the program needs to handle the buttons 
                CMP #$80        ; ha program mód, kezelje le a program a klikket
                BNE handleClickCont
                RTS

handleClickCont LDA .MerLimBtn  ; Buttons 7-es bit bal, 6-middle, 5-right, 
                ; #$A0 -> double button, But need a timer too 
                ; #$A0 -> középső gomb (illetve mindkét gomb egyszerre) de annak kezeléséhez kell egy időzítő

                CMP #$80        ; just left button                      ; ha csak a bal gomb volt lenyomva
                BEQ handleLeft  ; is not pushed, then continue          ; ha nem volt gomb lenyomva, akkor tovább...
                CMP #$20        ; just right button                     ; ha csak a jobb gomb volt lenyomva
                BEQ handleRight ; is not pushed, then continue          ; ha nem volt gomb lenyomva, akkor tovább...
                JMP handleClickRts

handleRight     LDY .MerCharX                                           ; (X-ben van az Y kordinata, és Y -basn az X koordinata !!)
                LDX .MerCharY
                JSR setZPPoiXY08                                        ; beállítja a zero page cím-mutatót
                ;JSR invertChar


                JSR changeToCharMo      ; Át a karakteres memóriára
                LDA #$20; A0            ; space-t
                STA (.zeroPageLo),y     ; a helyére tenni
                JSR changeToColorMo     ; vissza a szÍn memóriára (elvileg ezt nem kéne, rakjunk magunk mögött rendet)
handleRightEnd  JMP handleClickRts

handleLeft      

        ; if pushed the btn-commodore
                LDX #$7f
                STX $FD30
                STX $FF08
                LDX $FF08
                TXA
                ORA #$DF
                CMP #$DF                ; check the commodore button
                BNE moveCursor          ; no commodore, jump to RTS
        ; commodore pushed
                LDA .MerLimBtn
                AND #$80
                CMP #$80
                BNE handleLeftRts ; nincs lenyomva
        ; with left click
                LDA .MerCharY
                BEQ handleLeftRts      ; If it is a row 0 don§t do anything    ; ha a 0. sor akkor nem csináljuk
                ASL
                ASL
                ASL
                STA splitScreen
handleLeftRts   RTS                     ; handleClickRts

        ; NOT pushed the btn-commodore 
moveCursor      LDA .lastMerLimBtn
                AND #$80                ; Prevent multiple runs                 ; Megelőzzük a többszöri futást
                CMP #$00                ; if the previous was pushed too        ; ha az előző státusz is lenyomott volt
                BNE handleRightEnd      ; then next (rts)                       ; akkor tovább
        ; counting the pointer adresses
                LDA #$00
                STA .zeroPageHi
                LDA #$00
                STA .zeroPageLo

                LDY .MerCharX   
                LDX .MerCharY
                JSR setZPPoiXY08

                CLC
                LDA .MerCharX
                ADC .zeroPageLo
                STA .zeroPageLo
                LDA #$00
                ADC .zeroPageHi
                STA .zeroPageHi
        ; Bájtok TED be beírása, ez még csak a TED-en a kurzor kinézetét teszi oda, nem a valósat :S
                LDA .zeroPageLo
                STA $ff0d
                LDA .zeroPageHi
                STA $ff0c



; TODO ezt long jump-ra kell cserélni a rom változatban..  - for future plany


;        LDA $05F4
;        PHA
;        LDA $05F3 
;        PHA
;        LDA $05f0
;        PHA
;        LDA $05f1
;        PHA
;        LDA $FCFA
;        PHA
;        ; kurzor odarakás
;                LDA #$00        
;                STA $05F4       ; státusz regiszter
;                LDY .MerCharX
;                LDX .MerCharY
;                STX $05F3       ; X regiszter
;                LDA #$39        
;                STA $05f0       ; LONG JUMP LO
;                LDA #$D8        
;                STA $05f1       ; LONG JUMP HI
;                JSR $FCFA       ; Go to long jump


;         ; folytatósor ellenőrzés a későbbi helyes feldolgozás miatt
;                LDA #$00        ; státusz regiszter
;                STA $05F4
;                LDY .MerCharX
;                LDX .MerCharY
;                STX $05F3       ; X regiszter
;                LDA #$03        
;                STA $05f0       ; LONG JUMP LO
;                LDA #$DD        
;                STA $05f1       ; LONG JUMP HI
;                JSR $FCFA       ; Go to long jump
;        PLA
;        STA $FCFA
;        PLA
;        STA $05f1
;        PLA
;        STA $05f0
;        PLA
;        STA $05F3 
;        PLA
;        STA $05F4
; TODO - Ebbe bele kell nyúlni, ha 8000 fölé kerül a driver 



        ; here we set the dursor real side to screen            ; itt tesszük le a valós kurzor poziciót
        ; set the Y cursor cordinata
                LDX .MerCharY
                STX $CD
        ; set the X cursor cordinata
                LDY .MerCharX
                STY $CA
        ; set the X command coordinata
                LDY $07E7 ;#$00
                STY $C5
        ; set the Y command coordinata
!ifdef ENABLE_PRG {


                PHA
                LDA #<commandrowFirstCharCounting ; #$87
                STA .addrRomCall+4
                LDA #>commandrowFirstCharCounting ; #$dF
                STA .addrRomCall+5
                PLA
                JSR .addrRomCall        ; Call the Esc+J routin third row to check the double rows
} else {
;                PHA
;                LDA #$87
;                STA $05F0 ; address of subroutine to execute
;                LDA #$dF
;                STA $05F1
;                LDA #$00
;                STA $05F4 ; status register for subroutine call
;                PLA
;                STA $05F2 ; value of A for subroutine call
;                STX $05F3 ; value of X for subroutine call
;                        LDX #$00        
;                        LDA #$01
;                JSR $05F0

        JSR $df87
 }

                LDA $CD                 ; copy the Y cursor cordinata to command coordinata
                STA $C4
                LDX .MerCharY           
                STX $CD                 ; Set the Y cursor cordinata again ; cd-t újra a lerakotthoz
        ; counting the addresses again ($df87 contains it)
!ifdef ENABLE_PRG {
                PHA
                LDA #<commandrowActualCharCounting ; #$A8
                STA .addrRomCall+4
                LDA #>commandrowActualCharCounting ; #$d8
                STA .addrRomCall+5
                PLA
                JSR .addrRomCall
} else {
;                PHA
;                LDA #$A8
;                STA $05F0 ; address of subroutine to execute
;                LDA #$d8
;                STA $05F1
;                LDA #$00
;                sta $05F4 ; status register for subroutine call
;                PLA
;                sta $05F2 ; value of A for subroutine call
;                stx $05F3 ; value of X for subroutine call
;                        LDX #$00        
;                        LDA #$01
;                JSR $05F0

        JSR $d8a8
}


handleClickRts  RTS
; ### HANDLE EVENTS



; ### FUNCTIONS-2
fillLastMouSta  LDA .MerLimBtn                                  ; tölteni az old field-eket a változáskövetésekhez
                STA .lastMerLimBtn                              ; most már csak a gombokat töltöm, hogy a változást lehessen elkapni
                RTS


; ### FUNCTIONS-2

        ; ----------- keyMouse - nem elég csak a $fd30-ra írni, mert akkor nem működik :/
keyMouse        LDX #$7f
                STX $FD30
                STX $FF08
                LDX $FF08
                TXA
                ORA #$FB
                CMP #$FB                ; check the control button
                BNE keyMouseRTS         ; no control, jump to RTS
                TXA
                ORA #$EB
                CMP #$EB                ; left click - space
                BNE chkVerticalU
        ; left button handle
                LDA #$80
                ORA .MerLimBtn
                STA .MerLimBtn ;
        ; vertical check
chkVerticalU    LDX #$DF
                STX $FD30
                STX $FF08
                LDX $FF08
                TXA
                ORA #$FE
                CMP #$FE                ; down 
                BNE kMouHVerticalD
        ; down handle
                LDA #$01
                JSR countpos200
                JMP endVertical
kMouHVerticalD
                TXA
                ORA #$F7
                CMP #$F7                ; up 
                BNE endVertical
        ; up handle
                LDA #$ff
                JSR countpos200
        ; end vertical handling
endVertical
        ; horizontal check
chkHhorizontalL LDX #$Bf
                STX $FD30
                STX $FF08
                LDX $FF08
                TXA
                ORA #$FE
                CMP #$FE                ; left 
                BNE kMouHHhorizontalR
        ; left handle
                LDA #$ff
                JSR countpos320
                JMP endHhorizontal
kMouHHhorizontalR
                TXA
                ORA #$F7
                CMP #$F7                ; right 
                BNE endHhorizontal
        ; right handle
                LDA #$01
                JSR countpos320
        ; end Horizontal handling
endHhorizontal  LDX #$FE
                STX $FD30
                STX $FF08
                LDX $FF08
                TXA
                ORA #$FD
                CMP #$FD                ; right click - enter
                BNE keyMouseRTS
                LDA #$20
                ORA .MerLimBtn
                STA .MerLimBtn ;
keyMouseRTS     RTS  




        ; ----------- Off feature
keyExit         LDX #$7f
                STX $FD30
                STX $FF08
                LDX $FF08
                TXA
                ORA #$FB
                CMP #$FB                ; check the control button
                BNE keyExitRTS          ; no control, jump to RTS

                LDX #$FE
                STX $FD30
                STX $FF08
                LDX $FF08

                TXA
                ORA #$EF
                CMP #$FF                ; Checks btnF1
                BEQ keyExitRTS          ; no button, jump to RTS
        ; exit
!ifndef ENABLE_PRG {
; drop out this feature becouse need some space to sei and cli in routins
                LDA .pointerForRtsLo    ; restore the interrupt pointer
                STA $0314
                LDA .pointerForRtsHi
                STA $0315
} else {
                LDA #$0E                ; restore the interrupt pointer
                STA $0314
                LDA #$CE
                STA $0315
}

; // ide kell egy ACIA deinit

keyExitRTS      RTS




continue        JSR initInterrupt
                JMP .addrBackToRom
