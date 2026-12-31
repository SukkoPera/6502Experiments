; 1.2-ben az actualRaster nincs ürítve!!!!!

; Mouse extension 1.2 ROM + BOOT
; author: Bencsik Szilveszter

 ; nem lesz meg - lehessen disable-lni - kell a setting bájt
; FaF8-nál be kell fejezni
; FB00
;  legyen faf0 a vége


;6070 - 68ce = 85E
;faf0 - 85E = F292 ->  f270


; - Be kell SET-elni a basic végét
;$37 $38
; Tehát $f270-től indulunk
;        LDA #$70
;        STA $37
;        LDA #$F2
;        STA $38






; TODO :
; - shift+TAB
; - kell egy setting bájt
; +- KEll a lehúzós split cucc
; +- beüzemelni a basic mouse pointer cache-t
; +- kell a kikapcs CTRL+F1 OR CTRL+INSTDEL
; +- KEll a kurzor mozgatós
; +- FC és FD -t nem használni megszak között, merr a lodad elb...sza
; +- javítani a hires számolót
; N- meg kell nézni a 0312 0313 -at, és ha nem $ce42 van benne, akkor behívni a mbig inte végén






; ezek a rom címnek hívódnak
;JSR $CE6e               ; To char mode
;JSR $CE9c               ; to graphical mode
;
;JMP $fcbe
;
;JSR $CFBF       ; magnó kezelés
;JSR $CECD       ; hang beállítása
;JSR $DB11       ; bill lekérdezés
;
;JSR $d839       ; push the real cursor          ; kurzor odarakás
;JSR $DD03       ; continue row check            ; folytatósor ellenőrzés a későbbi helyes feldolgozás miatt


;... a kereten double clock módban (=default) pl. 109...
;ha van DMA az adott sorban akkor még akár 22+3 CPU ciklusod is lehet,
;ha a DMA indulása előtti három "stop cycle"-re író utasítás esik.
;Emellett van még a sima "nemkeretnemDMA" sor, ami 65 CPU clock
;(megintcsak double clock módban). A DMA az alapesetben az aktuális
;karaktersor első és az azelőtti sor utolsó (8.) rasztersora.



; The documentation
; https://bencsikszilveszter.hu/plus4/plus4/eger.htm


; # VARIABLES in Memory

!addr {

.zeroPageLo     =$FC ; Address Lo
.zeroPageHi     =$FD ; Address Hi

routins         = $03f7

.pufferstart     =$07cd         ; 10 bájt (1 index, 9 data) marad 07d7-07d8 - 2 bájt NEM HASZNÁLHATÓ míg a default megszak van!
.tmpbyte         =$07d7         ; a Temperatory Byte for counting               ; Átmeneti tárhely a kódhoz (possible cursor color in ROM version)
actualRaster     =$07d8

; For ram version ideas
;.counterForAction=$0414
;.moveUnderActionX=$0415
;.moveUnderActionY=$0416

.lastMerLimBtn   =$0416 ; 0428 ; **** $0414 ;$0412 ; Buttons 7-es bit bal, 6-middle, 5-right,

.pointerCharCurLo=$0417 ; Karakteres kurzor pointer address Lo
.pointerCharCurHi=$0418 ; Karakteres kurzor pointer address Hi
.pointerGraCurLo =$0419 ; Grafikus kurzor pointer address Lo
.pointerGraCurHi =$041a ; Grafikus kurzor pointer address Hi
.graCurCont      =$041b ; Grafikus kurzor tartalmi bájt

; Old move for SID 1351 hacky overflow
.oldMoveX        =$041c ; **** $041b ; x move for SID 1351 hacky overflow
.oldMoveY        =$041d ; **** $041c ; y move for SID 1351 hacky overflow

; the actualRaster is moved to -> $07d8
mouseRaster      =$041e ; **** $341c ; $03f8

splitScreen      =$041f ; ** FIX ** $042f ; row of split screen
; ## POINTER TO STORE MERGED MOUSE ROUTIN
.jmpStoreBasicSI =$0420 ; SEI place ** FIX ** $041d ; (Jmp code) This address is not fixed yet. But it is a kind of fixes :)
.jmpStoreBasic   =$0421 ; 20** FIX ** $041d ; (Jmp code) This address is not fixed yet. But it is a kind of fixes :)
.jmpStoreBasicLo =$0422 ; 23** FIX ** $041e ; Address Lo
.jmpStoreBasicHi =$0423 ; 22** FIX ** $041f ; Address Hi
; ## POINTER TO STORE MERGED MOUSE ROUTIN

; Here 3 byte is empty for code
; 4 bites .. sei

.pointerForRtsLo =$0427 ; 0426**** $0412;0412;07d7 ;0416 ; pointer For RTI Lo - Earlier interrupt address (erre kell ugranunk ha befejeztük a sajátunkat)
.pointerForRtsHi =$0428 ; 0427 **** $0413;0413;07d8 ;0417 ; pointer For RTI Hi

; ACIA - Incoming bytes and bytecounter
.rsbcounter      =$0429 ; RS232 counter Nr of byte
.rsb1            =$042a ; RS232 Byte 1 - Temporary containers for the driver
; # VARIABLES in Memory

; Old move for SID mouse
.oldPositionX    =$042b ; **** $0419 ; x position SID limiterhez Merge -- Csak a merge-t limitáljuk! basic alá nem kell 2 egér. úgy se tudja megjeleníteni
.oldPositionY    =$042c ; **** $041a ; y position SID limiterhez Merge

; ## USER SOFTWARE POINTERS
; MERGED 180-as cursor - Same pointer for the two type mouse
.MerHiColX       =$042d ; x 180 merge
; MERGED CHAR MOUSE POINTER
.MerCharX        =$042e ; X 80 - for Char mode
.MerCharY        =$042f ; Y 40 - for Char mode
; MERGED MOUSE POINTER - Limitalt MERGED 320-as kurzor
.MerLimBtn       =$0430 ; Buttons 7-es bit bal, 6-middle, 5-right,
.MerLimXHi       =$0431 ; x mergeHI
.MerLimX         =$0432 ; x merge
.MerLimY         =$0433 ; y merge
; STORED FOR BASIC - MERGED MOUSE POINTER
.MerLimXHiStor   =$0434 ; x mergeHI stored
.MerLimXStor     =$0435 ; x merge stored
.MerLimYStor     =$0436 ; y merge stored
; ## USER SOFTWARE POINTERS

; ### FIX adresses - later doesn't change


; # OTHERS - constants
.colorMemory = $0800
.sceenMemory = $0c00

.toRAM           =$ff3f ; ROM -ra kapcsolás
.toROM           =$ff3e ; RAM -ra kapcsolás

.toBasicKernal   =$fdd0 ; BASIC ROM -ra kapcsolás

; $8000 - $bfff
; ROM config a buildeléshez. Mindkettőt kell módosítani                                         ; ROM config number for build - need to modify both
.romkonfig       = $02  ; romkonfig $01, vagy $02                                               ; You cn set the id of rom bank here
.toIncl1Kernal   =$fdd2 ; includeROM+Kernal - ROM -ra kapcsolás -- fdd0 +.romkonfig            ; You cn set the id of rom bank here

; # OTHERS - constants



; from $1000 to $1070 is the basic sys command. - in another file
;.basic           =$6001

baseInit         =$8000; f270;6070      ; baseInit progi belépési pontja
}


; ### A PROGRAM
* = baseInit ; $1070 ;$6070


                JMP start
                JMP continue	; start ;
                !byte $0D ;1 ;  device / module number (empty = 0, autostart = 1, other = module number)
                !byte $43
                !byte $42
                !byte $4D

;verText         !byte $22,$4d,$4f,$55,$53,$45,$20,$45,$58,$54,$45,$4e,$53,$49,$4f,$4e,$20,$56,$31,$2e,$30

;hworldme        text 'MOUSE EXTENSION V1.0'
                !byte 0



;hworld  text 'CBM' ;"CBM" signature
;hworld  text 'mouse extension v1.0' ;""

;        !byte 0


; Start
;adrX000         JMP start               ; start address                         ; indításkori első belépési pont
adrX003         JMP store_for_basic     ; start address +3 byte                 ; rutin, ami kitölti a HiRes basichez tartozó storag egérpozíciót
adrX006         JMP interruptHandle     ; start address +6 byte                 ; megszakítás belépése (lehetősége)
adrX009         JMP continue            ; start address +9 byte                 ; billentyűkombinációval való kilpés utáni újraindítás

!ifdef ENABLE_BOOT {
                JMP startLoaTodBoot     ; do the boot
} else {
                RTS     ; empty place for jmp to boot handling (not implemented here)
                RTS
                RTS
}
; esetleges üres hely ugrótáblához



;                NOP
;                NOP
;                RTS

        ; indításkori első belépési pont
;_start_
;                LDX #$00
;loadCharText    LDA verText,x
;                BEQ continueSetText
;                JSR $ffd2
;                INX
;                BNE loadCharText
;continueSetText
start           ; SEI az egész megszak tiltásban fut
                LDA #$80
                STA .rsbcounter
                ;nop
                ;nop
                ;nop
                ;SEI

                JSR aciaRsbClear        ; ACIA ideiglenes bájtjainak törlése
                JSR fillJmpStoreBasic
        ;nop
        ;SEI
        ;nop
        ;CLI
                LDA #$A0 ; 60 A0
                STA splitScreen
;        LDA #$01
;        STA $d0


;                STA $fdd1
;                STA $FDD4




;                NOP
;
;                CLC
;                LDA actualRaster
;                ADC #$16
;handRaChChrCik0 CMP $FF1D
;                BCS handRaChChrCik0


; init * = $1110
; routins (03f7) copy to 03f7 to have a function that can call basic subroutine


; init * = .baseInit1 ; amúgy is ide fordítja,.. amiatt cím, hogy előtte ki tudjak kommentezni hívást

        ; dataTransfer to 03f7 - begin
                LDX #$FF
copyCycle       INX
                LDA laprutinok_start,x
                STA routins,x ; $03f7,x
                CPX #$20        ;#$26 ; Length of routin to trasfer
                BNE copyCycle
; todo - talán majd egyszer beüzemeljük.
;                SEI

;; ez volt egy teszt:
;                LDX $fb
;                TXA
;                PHA

;;                TXA
;                LSR
;                LSR
;                CLC
;                ADC #$D0
;                STA routins+2
;                STA routins+8
;                ;STA .tmpbyte ; tmpbájtban az a konfig ami kell
;                TAX

;                ;LDX #$01 ; itt ne szegeljem a 01-et mert ha máshol van akkor nem jó
;                STX $FB
;                STA $fdd0,x
;
;                JSR txtWrite
;                PLA
;                TAX
;                STX $FB

;                STA $FDD0,x
;; ez volt egy teszt:





                LDX $fb
                TXA
                PHA
                LDX #.romkonfig ; #$02  ; #$01 vagy 02 rom konfig ; itt van beszegelve a konfig, +kell a rutinok módosítása is
                STX $FB
                STA $fdd0,x

                JSR txtWrite
                PLA
                TAX
                STX $FB

                STA $FDD0,x


;; persze, mertt ha 05 akkor 01, ha 0a akkr 02 és ha 0f akkor 03
;05->01
;0a->02
;0f->03


;0 0000 0 00
;5 0101 1 01
;a 1010 2 10
;f 1111 3 11
        ; ez még mindig nem működik
;                LDX $FDD0
;                TXA
;                LSR
;                LSR
;                CLC
;                ADC #$D0
;                STA routins+2
;                STA routins+8


;                LDA #$D0
;                CLC
;                ADC $FB
;                STA routins+2
;                STA routins+8



!ifdef ENABLE_BOOT {
                LDX $fb
                TXA
                PHA
                LDX #.romkonfig ; #$02  ; #$01 vagy 02 rom konfig ; itt van beszegelve a konfig, +kell a rutinok módosítása is
                STX $FB
                STA $fdd0,x

      JSR handleCardStart

                PLA
                TAX
                STX $FB

                STA $FDD0,x
} else {
                JSR aciaInit
                JSR sidInit
                JSR initInterrupt
}

                ; CLI TODO Ez nem kell!!!

                RTS
        ; dataTransfer to 03f7 - end




; .addrCpFnFrom -re be kell állítani az itteni kezdetet  ; !!!!!!!!!!!!!                 cím javításkor ezt is kell írni                 !!!!!!!!!!!!!
;addrCpFnFrom
laprutinok_start


        ; POINT restart - begin (after exit)
;restart = $03f7 (routins)
                SEI
                STA .toIncl1Kernal ; $FDD1 vayg $fdd2 ; .toRAM       ; RAM-ra
                JMP baseInit+3
        ; restart - end


        ; POINT interrupthandle - begin
.jmpInterrupt = * - laprutinok_start + routins        ;Kiszámolja a ".jmpInterrupt" rutin valós címét, ... - ;.jmpInterrupt= $03FD
                STA .toIncl1Kernal ; $FDD1 vayg $fdd2 .toRAM       ; to RAM
                JMP interruptHandle
        ; interrupthandle - end


        ; POINT return from interrupthandle - begin
.jmpToRom = * - laprutinok_start + routins        ;Kiszámolja a ".jmpToRom" rutin valós címét, ...  - ;.jmpToRom = $0403
                STA $FDD0 ; .toROM       ; to ROM
;.addrRetFromIn = $0406
                JMP $fcbe
        ; return from interrupthandle - end


; TODO Nem használjuk a ROMos változatban




;        ; POINT function call from ROM - begin
;.addrRomCall = * - laprutinok_start + routins        ;Kiszámolja a ".addrRomCall" rutin valós címét, ... - ;.addrRomCall = $0409
;                STA $FDD0 ; .toROM      ; ROM-ra
;                JSR $04a1       ; Mindegy, mert úgy is felülcsapjuk használat előtt - $04a1 (ram olvasó rutin RTS-e) $0401 és $0402 lesz a két cím bájt
;                STA $FDD1 ; .toRAM      ; RAM-ra
;                RTS
;        ; function call from ROM - end


        ; POINT come back from ram to ROM
.addrBackToRom = * - laprutinok_start + routins        ;Kiszámolja a ".addrBackToRom" rutin valós címét, ... - ;.addrBackToRom = $0413 ;
                STA $FDD0 ; .toROM       ; to ROM
                CLI
                RTS
        ; come back from ram to ROM - end


        ; It has to be end because of other bytes
        ; the last statement must fall into $041d

;init * = .baseInit2 ; $10DA

; ### FUNCTIONS

; rutin, ami kitölti a HiRes basichez tartozó storag egérpozíciót
store_for_basic LDA .MerLimXHi
                STA .MerLimXHiStor
                LDA .MerLimX
                STA .MerLimXStor
                LDA .MerLimY
                STA .MerLimYStor
                JMP .addrBackToRom

        ; Ez legyártja azt a ramváltást, és ugrást ami annak a függvénynek a meghívásához kell, ami fixálja a hires címeket a basic számára
fillJmpStoreBasic
        ; need switch to RAM
                LDA #$78
                STA .jmpStoreBasicSI ; toBasicKernal toIncl1Kernal
                LDA #$8D
                STA .jmpStoreBasic ; toBasicKernal toIncl1Kernal

                LDA #<.toIncl1Kernal ; #$3F ; mindig 000$ff3F -> ROM ; !!!!!!!!!!!!!          RAM-ROM javításkor   ezt is kell írni                 !!!!!!!!!!!!!
                STA .jmpStoreBasicLo
                LDA #>.toIncl1Kernal; #$FF ; mindig $ff3e
                STA .jmpStoreBasicHi
        ; jump
                LDA #$4c
                STA .jmpStoreBasic+3
                LDA #<store_for_basic;baseInit+3       ;#$73 ; 03           ; !!!!!!!!!!!!!                 cím javításkor ezt is kell írni                 !!!!!!!!!!!!!
                STA .jmpStoreBasicLo+3
                LDA #>store_for_basic;baseInit         ;#$60; F2; 60 ; 60           ; !!!!!!!!!!!!!                 cím javításkor ezt is kell írni                 !!!!!!!!!!!!!
                STA .jmpStoreBasicHi+3

        ; NEED TO TEST it!
                RTS


        ; SET mousehandling INTERRUPT | Azért kell kétszer, hogy lecsekkoljuk hogy mi vagyunk-e ott, mert ha igen, akkor nem módosítjuk
        ; (többszöri indítás ne rontsa el a másik modult -> kompatibilitás)
initInterrupt   LDA $0314
                CMP #<.jmpInterrupt ; #$FD                ; jmpInterrupt Lo
                BEQ initInterruptn1
                STA .pointerForRtsLo    ; LO

initInterruptn1 LDA $0315
                CMP #>.jmpInterrupt ; #$03                ; jmpInterrupt Hi
                BEQ initInterruptn2
                STA .pointerForRtsHi    ; HI

initInterruptn2 LDA #<.jmpInterrupt ; #$FD                ; jmpInterrupt Lo
                STA $0314               ; LO
                LDA #>.jmpInterrupt ; #$03                ; jmpInterrupt Hi
                STA $0315               ; HI
                ;CLI

                RTS

;-----------------------------------------------------------------------------------------------------------------------
; Main code
;-----------------------------------------------------------------------------------------------------------------------
!source "main.asm"

;-----------------------------------------------------------------------------------------------------------------------
; Version Banner
;-----------------------------------------------------------------------------------------------------------------------
txtWrite        
                LDX #$00
loadCharText    LDA verText,x
                BEQ continueSetText
                JSR $ffd2
                INX
                BNE loadCharText

continueSetText ;LDA $D8
                ;CLC
                ;ADC #$31
                ;JSR $ffd2
                LDA #$0D        ; enter
                JSR $FFD2

txtWriteRTS     RTS


; For real machine version - START
verText			!pet " mouse extension 1.2b", $00
; For real machine version - END

; For yape version - START
;~ verText			!pet " mouse extension v1.1y", $00			 ; 1.1Y mint 1.1 yape
; For yape version - END

;-----------------------------------------------------------------------------------------------------------------------
; Boot Code
;-----------------------------------------------------------------------------------------------------------------------

!ifdef ENABLE_BOOT {

txtWriteCoded
                LDX #$00
loadCharTextC   LDA codedTxtNick,x
                BEQ continueSetText
                JSR $ffd2
                INX
                BNE loadCharTextC
                RTS ; jmp continueSetText
codedTxtNick  !byte $42,$53,$5a,$47,$47,$47,$20,$32,$30,$32,$24,$20,$42,0 ;bszggg 2024


txtWriteBootIn
                LDX #$00
loadCharTextB   LDA bootInTxt,x
                BEQ continueSetText
                JSR $ffd2
                INX
                BNE loadCharTextB
                RTS ; jmp continueSetText
bootInTxt  !byte $20,$42,$4f,$4f,$54,$20,$49,$4e,$20,$58,$20,$53,$45,$43,0 ; boot in 

txtWriteBootIng
                LDX #$00
loadCharTextG   LDA bootIngTxtg,x
                BEQ continueSetText
                JSR $ffd2
                INX
                BNE loadCharTextG
                RTS ; jmp continueSetText
bootIngTxtg  !byte $20,$42,$4f,$4f,$54,$49,$4e,$47,$2e,$2e,$2e,$20,$20,$20,0 ; boot in 




txtWriteStopped
                LDX #$00
loadCharTextS   LDA stoppedTxt,x
                BEQ continueSetText
                JSR $ffd2
                INX
                BNE loadCharTextS
                RTS ; jmp continueSetText
stoppedTxt  !byte $20,$42,$4f,$4f,$54,$20,$53,$54,$4f,$50,$50,$45,$44,$20,0 ; boot in 

txtWriteprepareBootIng
                LDX #$00
loadCharTextPG  LDA bootIngPTxtg,x
                BEQ continueSetText2
                JSR $ffd2
                INX
                BNE loadCharTextPG
                RTS ; jmp continueSetText
bootIngPTxtg  !byte $20,$50,$52,$45,$50,$41,$52,$45,  $20,$42,$4f,$4f,$54,$49,$4e,$47,$2e,$2e,$2e,$20,$20,$20,0 ; boot in 

continueSetText2
                JMP continueSetText

; -- relevant addresses here


; $0527-$0530
; $EF hogy hány karakter
KbdPuf          = $0527
KbdPufLen       = $EF
scnKey          = $ff9f ; bill olvasása megszak-ból  használ xya-t  ha nincs akkor $ff egyéb lenyonoaa asci kód a-ban kapom

scnKeyStop      TXA
                PHA
                TYA
                PHA
                JSR scnKey
                STA .tmpbyte
                PLA
                TAY
                PLA
                TAX
                LDA .tmpbyte
                RTS

addLoadboot
        ; TODO - boot ram load in plus4 out cartreidge fix:
        ; SOLUTION!!!   képernyőmemóriára kell írni!!, majd feltölteni a keyboardot a run-nal, amit enterrel kezdek!
        ; load"boot",8,1
        ;4c,4f,41,44, 22 ,42,4f,4f,54, 22 ,2c,38,2c,31

                RTS

addRun          

; TODO meg ez: a ready eltüntire
                LDA #$91        ; Up
                STA KbdPuf+0
                LDA #$1b        ; ESC + D
                STA KbdPuf+1
                LDA #$44
                STA KbdPuf+2


                
                LDA #$52        ; RUN
                STA KbdPuf+3
                LDA #$55
                STA KbdPuf+4
                LDA #$4e
                STA KbdPuf+5
                LDA #$0D        ; Enter
                STA KbdPuf+6



;;crsUpp $91
;;esc1b
;;k


;                LDA #$05
;                STA KbdPuf+4
;                
;                LDA #$52
;                STA KbdPuf+5
;                LDA #$55
;                STA KbdPuf+6
;                LDA #$4e
;                STA KbdPuf+7
;;                LDA #$3a
;;                STA KbdPuf+4

;;                LDA #$20
;;                STA KbdPuf+5

;                LDA #$90
;                STA KbdPuf+8
;                LDA #$0d
;                STA KbdPuf+9


;  ;              LDA #$91
;;                STA KbdPuf+8
;;                LDA #$1d
;;                STA KbdPuf+9
;;                LDA #$44
;;                STA KbdPuf+10



;;                LDA #$0D
;;                STA KbdPuf+6
;;                LDA #$39
;;                STA KbdPuf+7
;;                LDA #$0D
;;                STA KbdPuf+8



                LDA #$07;a;b;8;9 ; 06
                STA KbdPufLen


                RTS

parallelPort    = $FD10






; TODO vissza kell hackizni
;driveNumForLoad = mouseRaster
driveNumForLoad = $6000;





handleCardStart

                LDA #$08
                STA driveNumForLoad

                LDA parallelPort
                STA .tmpbyte
                LDA parallelPort
                TAX
                CMP .tmpbyte
                BNE bootcheckEnd ; Nincs userport, nem vizsgálunk

handleBoot      

               ; LDX #$FF;7f ; CF ;parallelPort
                TXA

                ORA #$Bf
                CMP #$Bf
                BEQ disableBoot ;  tehát át kell ugrai a boot részt
;                BEQ disableBoot ;  tehát át kell ugrai a boot részt

                TXA
                ASL
                ASL
                LSR
                LSR
                LSR
                LSR
                LSR
                LSR
                EOR #$03
                STA .tmpbyte
                CLC
                ADC #$08
                STA driveNumForLoad ;  temporary sdtored drive ID


                
                TXA
                PHA
;                LDA #$08
;                STA driveNumForLoad
                JSR makeBoot
                PLA ;TXA
                TAX

disableBoot     TXA

        ; TODO -- ez itt szar

                ORA #$7f
                CMP #$7f
                BEQ disableMouse
                JSR aciaInit
                JSR sidInit
                JSR initInterrupt
disableMouse    ;TXA
                
                ;TXA

        LDA #$00
        STA driveNumForLoad

                 RTS
        
           
                
bootcheckEnd                
                JSR makeBoot
                JSR aciaInit
                JSR sidInit
                JSR initInterrupt

        LDA #$00
        STA driveNumForLoad
                RTS



                

setlfs = $FFBA
setnam = $ffBD
load = $ffD5

escD = $DEA0
st = $90

print = $FF4C
talk = $FFB4
tksa = $FF96
acptr = $FFA5
readst = $FFB7
untlk = $FFAB
setbasstart = $8AF1
baschaining = $8818
basrun = $8BBE

crsrUp    = $DD0D
crsrDown  = $DD00
crsLeft   = $DD1c
escJ      = $DF82
escK      = $DF95
crsRight  = $DCFA

makeBoot
        JSR txtWriteBootIn
        JSR crsrUp
        JSR escK
        JSR crsLeft
        JSR crsLeft
        JSR crsLeft
        JSR crsLeft

        LDA #$33
        STA .MerLimXStor
      
        PHA
        JSR print       ; STA $0C01
        PLA

resRas  LDX #$50        ; 1 sec
        LDY #$50
chkRas  
        CPX $FF1D       ; rasterből dolgozunk
        BNE chkRas      ; egy kép

        JSR scnKeyStop
        CMP #$03        ; run/stop
        BEQ doStopBoot

        DEY
        DEX
        CPY #$00
        BNE chkRas      ; ha nem telt le vissza
doStopBoot
        LDA .MerLimXStor
        SEC
        SBC #$01
        STA .MerLimXStor

        STA .MerLimYStor

        JSR scnKeyStop
        CMP #$03        ; run/stop
        BNE noStopBoot

        JSR escJ
        JSR txtWriteStopped
        JMP backRTS

noStopBoot
        LDA #$9d        ; csr left
        JSR print
        LDA .MerLimYStor ; 0 kiírása
        JSR print       
; STA $0C01

        LDA .MerLimYStor

        CMP #$30        ; ha még nem 1
        BNE resRas      ; vissza


        JSR escJ
        ;JSR txtWriteBootIng
        JSR txtWriteprepareBootIng

     ;   LDA #$0D        ; enter kiirása
;        JSR print

basBuf    = $200


        ; ide kéne egy nem betöltő, csak egy load-os kiírás

; a screen-re kell kiírni a megfelelő helyre , és odapozizni, majd enter

; 04 0c 0f 01 04 22 02 0f 0f 14 22 3a 12 15 0e 
;dL"mo":run
;.colorMemory = $0800m
;.sceenMemory = $0c00

;// --- eleje

;-
;
;txtWriteSysStart
;                LDX #$00
;loadCharTextST  LDA sysStartTxtg,x
;                BEQ continueSetTextSys
;                STA .sceenMemory,x
;                LDA #$71
;                STA .colorMemory+1,x
;                INX
;                BNE loadCharTextST
;                RTS ; jmp continueSetText
;sysStartTxtg  byte $20,$13,$19,$13,$33,$30,$37,$32,0 ; sys $0c00
;
;continueSetTextSys
;                LDA #$01        ;b
;                STA .sceenMemory+360
;
;
;                LDA #$13        ; home
;                STA KbdPuf+0
;
;                LDA #$0d        ; Enter
;                STA KbdPuf+1
;                LDA #$02;a;b;8;9 ; 06
;                STA KbdPufLen
;-
;// --- vege

;                LDA #$11        ; crsr down
;                JSR $FFD2
;                LDA #$11        ; crsr down
;                JSR $FFD2

;dload"boot",u8
;run
;        JSR $FF4F
;        byte $44,$4c,$4f,$41,$44,$22,$42,$4f,$4f,$54,$22,0
;        byte $04,$0c,$0f,$01,$04,$22,$02,$0f,$0f,$04,$22,0

; vagy 3 sorral lejjebb írm ki, és utána 2db entert nyomok.
; VAGY 
; képernyőablak beállítása, teteje kizárás, majd oda írni a dloadot.
; pufferbe meg: 

; képernyőtörlés, 1
; Ewsc+mittomén ablaktörlés 2
; up 1
; enter 1
; r 1
; Shift + U 1
; enter 1


;                LDA #$20        ;spc
;                STA .sceenMemory+0
;                LDA #$04        ;d
;                STA .sceenMemory+1
;                LDA #$0c        ;l
;                STA .sceenMemory+2
;                LDA #$0f        ;o
;                STA .sceenMemory+3
;                LDA #$01        ;a
;                STA .sceenMemory+4
;                LDA #$04        ;d
;                STA .sceenMemory+5
;                LDA #$22        ;"
;                STA .sceenMemory+6
;                LDA #$02        ;b
;                STA .sceenMemory+7
;                LDA #$0f        ;o
;                STA .sceenMemory+8
;                LDA #$0f        ;o
;                STA .sceenMemory+9
;                LDA #$14        ;t
;                STA .sceenMemory+10
;                LDA #$22        ;"
;                STA .sceenMemory+11
;                LDA #$3a        ;:
;                STA .sceenMemory+12
;                LDA #$12        ;r
;                STA .sceenMemory+13
;                LDA #$15        ;u
;                STA .sceenMemory+14
;                LDA #$0e        ;n
;                STA .sceenMemory+15


;                LDA #$20        ;spc
;                STA .sceenMemory+240

-
;                LDA #$02        ;b
;                STA .sceenMemory+241
;                LDA #$0f        ;o
;                STA .sceenMemory+242
;                LDA #$0f        ;o
;                STA .sceenMemory+243
;                LDA #$14        ;t
;                STA .sceenMemory+244
;                LDA #$09        ;i
;                STA .sceenMemory+245
;                LDA #$0e        ;n
;                STA .sceenMemory+246
;                LDA #$07        ;g
;                STA .sceenMemory+247
;                LDA #$2e        ;.
;                STA .sceenMemory+248
;                LDA #$2e        ;.
;                STA .sceenMemory+249
;                LDA #$2e        ;.
;                STA .sceenMemory+250
;
;                LDA #$20        ;spc
;                STA .sceenMemory+280
;                LDA #$04        ;d
;                STA .sceenMemory+281
;                LDA #$0c        ;l
;                STA .sceenMemory+282
;                LDA #$0f        ;o
;                STA .sceenMemory+283
;                LDA #$01        ;a
;                STA .sceenMemory+284
;                LDA #$04        ;d
;                STA .sceenMemory+285
;                LDA #$22        ;"
;                STA .sceenMemory+286
;                LDA #$02        ;b
;                STA .sceenMemory+287
;                LDA #$0f        ;o
;                STA .sceenMemory+288
;                LDA #$0f        ;o
;                STA .sceenMemory+289
;                LDA #$14        ;t
;                STA .sceenMemory+290
;                LDA #$22        ;"
;                STA .sceenMemory+291
;                LDA #$3a        ;:
;                STA .sceenMemory+292
;                LDA #$12        ;r
;                STA .sceenMemory+293
;                LDA #$15        ;u
;                STA .sceenMemory+294
;                LDA #$0e        ;n
;                STA .sceenMemory+295
;
;-

                LDA #$04        ;d
                STA .sceenMemory+0
                LDA #$0c        ;l
                STA .sceenMemory+1
                LDA #$0f        ;o
                STA .sceenMemory+2
                LDA #$01        ;a
                STA .sceenMemory+3
                LDA #$04        ;d
                STA .sceenMemory+4
                LDA #$22        ;"
                STA .sceenMemory+5
                LDA #$02        ;b
                STA .sceenMemory+6
                LDA #$0f        ;o
                STA .sceenMemory+7
                LDA #$0f        ;o
                STA .sceenMemory+8
                LDA #$14        ;t
                STA .sceenMemory+9
                LDA #$22        ;"
                STA .sceenMemory+10
;                LDA #$3a        ;:
;                STA .sceenMemory+11


        LDA #$01
        STA $07e6

        LDX #$00
fillruncommand
        LDA runcommandtext,x
        BEQ runcommandtextafter
        STA KbdPuf,x
        INX
        STX KbdPufLen
        jmp fillruncommand
runcommandtext
;        !byte $0d,$3a,$12,$15,$0d,0
        !byte $93,$13,$13,$0d,$52,$55,$4e,$0d,0
runcommandtextafter


;home
;le
;le
;kpernyőablak teteje -2
;clear
;ablak törlés -2
;home 
;enter
;home 
;enter

;r
;shiftU
;enter            
;dL"b""E
;rUE
;





; 
;                LDA #$44
;                STA KbdPuf+0
;                LDA #$cc        ; HOME
;                STA KbdPuf+1
;                LDA #$22        ; Enter
;                STA KbdPuf+2
;                LDA #$42        ; RUN
;                STA KbdPuf+3
;                LDA #$22
;                STA KbdPuf+4
;                LDA #$0d        ; Enter
;                STA KbdPuf+5
;                LDA #$52        
;                STA KbdPuf+6
;                LDA #$d5        
;                STA KbdPuf+7
;                LDA #$0d        ; Enter
;                STA KbdPuf+8
;                LDA #$09 ;a;b;8;9 ; 06
;                STA KbdPufLen




;                LDA #$20 ; 93        ; CLR
;                STA KbdPuf+0
;                LDA #$13        ; HOME
;                STA KbdPuf+1
;                LDA #$0D        ; Enter
;                STA KbdPuf+2
;                LDA #$52        ; RUN
;                STA KbdPuf+3
;                LDA #$55
;                STA KbdPuf+4
;                LDA #$4e
;                STA KbdPuf+5
;                LDA #$0D        ; Enter
;                STA KbdPuf+6
;                LDA #$07 ;a;b;8;9 ; 06
;                STA KbdPufLen


;                jsr theLoad


;                LDA #$91        ; Up
;                STA KbdPuf+0
;                LDA #$1b        ; ESC + D
;                STA KbdPuf+1
;                LDA #$44
;                STA KbdPuf+2

;                
;                LDA #$52        ; RUN
;                STA KbdPuf+3
;                LDA #$55
;                STA KbdPuf+4
;                LDA #$4e
;                STA KbdPuf+5
;                LDA #$0D        ; Enter
;                STA KbdPuf+6


;        jsr addRun
        rts

startLoaTodBoot


;;                LDA driveNumForLoad
;;                PHA

;;handleCardStart2 

;                

;                LDA #$08
;                STA driveNumForLoad

;                LDA parallelPort
;                STA .tmpbyte
;                LDA parallelPort
;                TAX
;                CMP .tmpbyte
;                BNE bootcheckEnd2 ; Nincs userport, nem vizsgálunk

;;handleBoot      

;               ; LDX #$FF;7f ; CF ;parallelPort
;                TXA
;; itt már tudjuk hogy kell-e
;;                ORA #$Bf
;;                CMP #$Bf
;;                BEQ disableBoot ;  tehát át kell ugrai a boot részt
;;;                BEQ disableBoot ;  tehát át kell ugrai a boot részt

;                TXA
;                ASL
;                ASL
;                LSR
;                LSR
;                LSR
;                LSR
;                LSR
;                LSR
;                EOR #$03
;                STA .tmpbyte
;                CLC
;                ADC #$08
;                STA driveNumForLoad ;  temporary sdtored drive ID


;                
;;                TXA
;;                PHA
;;;                LDA #$08
;;;                STA driveNumForLoad
;;                JSR makeBoot
;;                PLA ;TXA
;;                TAX

;;disableBoot     TXA

bootcheckEnd2

        rts



theLoad

        ; the load
        LDA #$01
        LDX #$08   ; driveNumForLoad ; #$08 ;  temporary sdtored drive ID
        LDY #$01
        JSR setlfs

        LDA #$42
        STA basBuf
        LDA #$4f
        STA basBuf+1
        LDA #$4f
        STA basBuf+2
        LDA #$54
        STA basBuf+3

; kell egy $00 a filename vég-nelók, nem?        

                                ;rts ;  ez után a loadkor
        nop
        nop
        nop
        nop
        nop
        nop





; TODO -         Itt hal be, és akkor, ha nincs drive vagy lemez, vagy drive not ready


; ----       LDX #>bootNam ;$1B
; ----       LDY #<bootNam ;$50
        LDA #$04
        LDX #<basBuf ;$1B
        LDY #>basBuf ;$50
        JSR setnam
        LDA #$00
        JSR load
        ; próba hogy a változók kezdete = töltés vége
        STX $2d
        STY $2e

        nop
        nop
        nop
        nop
        nop
        nop
        nop
        nop
                ;rts ;  ez előtt
                                



        JMP skpNam
bootNam !byte $42,$4f,$4f,$54
skpNam  
        ; JSR escD        ; monitoros sor törlése

        LDA #$0D        ; enter kiirása
        JSR print

        ;rts






        LDA #$00
        STA st
;        LDA #$0D        ; enter kiirása
;        JSR print

        LDA driveNumForLoad ;#$08
        JSR talk
        LDA #$6F
        JSR tksa

        LDA #$00
        STA .tmpbyte ; nincs run

        LDY #$00
rea     JSR acptr ; egy bájt beolvasása

        CPY #$00        
        BNE skipReChkZer ; ha min 2-vel növekedett, akkor már nem csekkoljuk
        ; első bájt vizsgálata
        CMP #$30
        BNE skipReChkZer
        PHA
        LDA #$01
        STA .tmpbyte ; kell Run
        PLA

skipReChkZer
        JSR print
        INY
        JSR readst
        BEQ rea
        LDA #$20
        JSR print
        JSR untlk


        ;JMP skipRun ; csak teszteléshez !! nem indítm, hogy itt-e a hoba ami breakot csináél, mert egyébként betölti


                LDA .tmpbyte ; dump, hogy kell-e run
        STA $0c01            ; dump, hogy kell-e run
                BEQ skipRun

;        JSR setbasstart
;setbasstart = $8AF1 ; >setbasstart = $8A 

        nop
        nop
        nop
        nop
        nop
        nop
        nop
       
                ;  ezek itt újraszámozzák a basic programokat. a kernalban is benne volt, enélkül hülyeségeket csinálnak a basic programok
;                SEI

                ; CRHGET mutató a basic elejére
;                PHA
                LDA #<setbasstart
                STA $05F0 ; address of subroutine to execute
                LDA #>setbasstart
                STA $05F1
                LDA #$00
                STA $05F4 ; status register for subroutine call
;                PLA
                STA $05F2
                TAX
                STX $05F3
                LDA $FB
                JSR $FCFA

;        JSR baschaining
;baschaining = $8818


                ; basic sorok láncolása - kb mint a renumber
;                PHA
                LDA #<baschaining
                STA $05F0 ; address of subroutine to execute
                LDA #>baschaining
                STA $05F1
                LDA #$00
                STA $05F4 ; status register for subroutine call
;                PLA
                STA $05F2
                TAX
                STX $05F3
                LDA $FB
                JSR $FCFA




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




;        LDA #$0d        ; enter
;        JSR print       




       JSR addRun ; JMP basrun ; ehelyett tölteni kell a bill pufferba egy "run:" -ot
skipRun
;                PLA
;                STA driveNumForLoad
        LDA #$31
        STA $0c00

backRTS RTS
}

;-----------------------------------------------------------------------------------------------------------------------
; END PADDING
;-----------------------------------------------------------------------------------------------------------------------
padding:
    !fill $bfff - * + 1, $ea
