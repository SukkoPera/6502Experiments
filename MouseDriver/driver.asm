    ; Mouse extension 1.1 - Prg version
    
; author: Bencsik Szilveszter
; This build is harder than the crt-s
; need a loader, and
	; baseInit         = $6000  -> ezt kell $f270-re tenni, és úgy készíteni kódot,
	; és azt másolni vissza előre monitorban T $f270 1xxx, majd kiegészíteni egy
	; basic sorral (külön progi), meg egy loaderrel (másik külön progi), ami a kódot
	; visszamásolja $f270-re, hogy nnan indítsa el
	; ebbe már benen van a lapozás is, hogy ne csak rövid basic program legyen
	; írható $1000-a $1800-ig a grafikus tárig, hanem egészen $f270-ig nyúlhasson
	; a basic
	; szóval ezt majd.... :)
	
; =>
; baseInit = $6000 — this needs to be set to $f270-re. The code should be prepared accordingly,
; then copied back to the target location using the monitor command `T $f270 1xxx`.
; Afterward, it needs to be supplemented with a BASIC line (a separate program)
; and a loader (another separate program) that copies the code back to $f270
; to launch it from there.
; This also incorporates memory banking, ensuring that the BASIC program isn't
; restricted to the space between $1000 and $1800 (before the graphics memory);
; instead, the BASIC program can extend all the way up to $f270.
; So, I'll get to this later... :)




;this pointer points to the position after the final '00' of the last row—specifically to the first of the two extra '00's (resulting in a total of three '00's)
;ez a pointer az utolsó sor 00 zárója utánira.. a két extra 00 elsőjére muatat (így lesz 3 Db 00)

;--- Nem ettől szar, mert ezeket átírtam, és akkor is ugyanúgy fagyott:
;.zeroPageLo     =$FC ; Address Lo
;.zeroPageHi
;.tmpbyte         =$07d7         ; a Temperatory Byte for counting       ; Átmeneti tárhely a kódhoz (possible cursor color in ROM version)
;;actualRaster     =$041e ; **** $341d ; $03f9
;actualRaster     =$07d8
;-----------
;beraktam a rasztercsíkokat, és nem lett több raszter, mikor megfagyott




 ; nem lesz meg - lehessen disable-lni - kell a setting bájt
; FaF8-nál be kell fejezni
; FB00
;  legyen faf0 a vége


;6070 - 68ce = 85E
;faf0 - 85E = F292 ->  f270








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

; PC ACIA MOUSE:
; https://bencsikszilveszter.hu/plus4/pc/pcegerdoc.htm

; SID CARD MOUSE
; http://bsz.amigaspirit.hu/nae/CAE_NAE_SIDcard-20210926-Hu.pdf


; # VARIABLES in Memory

!addr {

.zeroPageLo     =$FC ; Address Lo
.zeroPageHi     =$FD ; Address Hi
.index2Lo       = $24   ; index 2 pointer Lo
.index2Hi       = $25   ; index 2 pointer Hi

routins         = $03f7


;.pufferstart     =$07cd         ; 10 bájt (1 index, 9 data) marad 07d7-07d8 - 2 bájt NEM HASZNÁLHATÓ míg a default megszak van!
;.tmpbyte         =$07d7         ; a Temperatory Byte for counting               ; Átmeneti tárhely a kódhoz (possible cursor color in ROM version)
;actualRaster     =$07d8

.tmpbyte        = $FD ;$7000 ; ; 07d7         ; a Temperatory Byte for counting               ; Átmeneti tárhely a kódhoz (possible cursor color in ROM version)


; Ettől

;init *= $03f7

; For ram version ideas
;.counterForAction=$0414
;.moveUnderActionX=$0415
;.moveUnderActionY=$0416

.pointerCharCurLo=$0419;7 ; Karakteres kurzor pointer address Lo
.pointerCharCurHi=$041a;8 ; Karakteres kurzor pointer address Hi
.pointerGraCurLo =$041b;9 ; Grafikus kurzor pointer address Lo
.pointerGraCurHi =$041c;a ; Grafikus kurzor pointer address Hi

; Old move for SID 1351 hacky overflow
.oldMoveX        =$041d;c ; **** $041b ; x move for SID 1351 hacky overflow
.oldMoveY        =$041e;d ; **** $041c ; y move for SID 1351 hacky overflow

;.pointerCharCurLo=$0417 ; Karakteres kurzor pointer address Lo
;.pointerCharCurHi=$0418 ; Karakteres kurzor pointer address Hi
;.pointerGraCurLo =$0419 ; Grafikus kurzor pointer address Lo
;.pointerGraCurHi =$041a ; Grafikus kurzor pointer address Hi
;.graCurCont      =$041b ; Grafikus kurzor tartalmi bájt

;; Old move for SID 1351 hacky overflow
;.oldMoveX        =$041c ; **** $041b ; x move for SID 1351 hacky overflow
;.oldMoveY        =$041d ; **** $041c ; y move for SID 1351 hacky overflow

; the actualRaster is moved to -> $07d8
; mouseRaster    --> 07d7  =$041e ; **** $341c ; $03f8
; .graCurCont    --> 0427  =$041b ; Grafikus kurzor tartalmi bájt

splitScreen      =$041f ; ** FIX ** $042f ; row of split screen
; ## POINTER TO STORE MERGED MOUSE ROUTIN
.jmpStoreBasicSI =$0420 ; SEI place ** FIX ** $041d ; (Jmp code) This address is not fixed yet. But it is a kind of fixes :)
.jmpStoreBasic   =$0421;0 ; ** FIX ** $041d ; (Jmp code) This address is not fixed yet. But it is a kind of fixes :)
.jmpStoreBasicLo =$0422;1 ; ** FIX ** $041e ; Address Lo
.jmpStoreBasicHi =$0423;2 ; ** FIX ** $041f ; Address Hi
; ## POINTER TO STORE MERGED MOUSE ROUTIN

; Here 3 byte is empty for code

.graCurCont      =$0427 ;041b ; Grafikus kurzor tartalmi bájt

; drop out this feature becouse need some space to sei and cli in routins
;.pointerForRtsLo =$0426 ; **** $0412;0412;07d7 ;0416 ; pointer For RTI Lo - Earlier interrupt address (erre kell ugranunk ha befejeztük a sajátunkat)
;.pointerForRtsHi =$0427 ; **** $0413;0413;07d8 ;0417 ; pointer For RTI Hi
.lastMerLimBtn   =$0428 ; **** $0414 ;$0412 ; Buttons 7-es bit bal, 6-middle, 5-right,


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

.pufferstart     =$07cd         ; 10 bájt (1 index, 9 data) marad 07d7-07d8 - 2 bájt NEM HASZNÁLHATÓ míg a default megszak van!
mouseRaster      =$07d7         ;
actualRaster     =$07d8

.sidpufferstart  =$ff39         ; 5 bájt (1 index, 4 data)  ------ 9 bájt (1 index, 8 data)

; # OTHERS - constants
.colorMemory = $0800
.sceenMemory = $0c00

.toRAM           =$ff3f ; ROM -ra kapcsolás
.toROM           =$ff3e ; RAM -ra kapcsolás
; # OTHERS - constants


; végleges hely: f270
; from $1000 to $1070 is the basic sys command. - in another file
;.basic           =$6001
; írd át a fillJmpStoreBasic kezdőcímét is!
;~ baseInit         = $6000 ; $f270  ; $6070; f270;6070      ; baseInit progi belépési pontja
baseInit         = $f270
;.baseInit1       = baseInit+$43 ;$60B3
; .addrCpFnFrom    = baseInit+$51 ;$60c1; f2c1;60c1      ; address Copy Functions From.          ; ettől a címtől helyezkednek majd el az ugró/ lapozó függvények
;.baseInit2       = baseInit+$72 ;$60E2; f2e2; 60E2;    ; baseInit +106 $6A  - end of function code territory
;.baseInit3       = baseInit+$B0 ;$6120; f320;6120;     ; baseInit +160 $A0 +$10 (+egy kicsi)  - interruptHandle közvetlen belépés.. gyorsabb vágrehajtás miatt

;.baseInit        =$6070; f270;6070      ; .baseInit progi belépési pontja
;.addrCpFnFrom    =$60c1; f2c1;60c1      ; address Copy Functions From.          ; ettől a címtől helyezkednek majd el az ugró/ lapozó függvények
;.baseInit2       =$60E2; f2e2; 60E2;    ; .baseInit +106 $6A  - end of function code territory
;.baseInit3       =$6120; f320;6120;     ; .baseInit +160 $A0 +$10 (+egy kicsi)  - interruptHandle közvetlen belépés.. gyorsabb vágrehajtás miatt

}


;-----------------------------------------------------------------------------------------------------------------------
; BASIC launcher (2025 SYS xxxx)
;-----------------------------------------------------------------------------------------------------------------------
	* = $1001

	!word nextln						; Pointer to next line
	!word 2026     						; Line number
	!byte $9e          					; SYS
	!pet "4182"        					; Address (in string format)
	!byte 0           					; End of instruction
nextln:
	!byte 0, 0         					; End of program

* = $1050
.from:
	!word maincode_start
.to:
	!word maincode_end
.goal:
	!word baseInit

.startCop        = $1056
* = .startCop
        SEI
        LDA .zeroPageLo
        PHA
        LDA .zeroPageHi
        PHA



        ; Set Basic end
        LDA #$6f; 6f ; a 70 elé kell pozicionálni
        STA $37
        LDA #$F2
        STA $38

                LDA .from
                STA .zeroPageLo
                LDA .from + 1
                STA .zeroPageHi

                LDA .goal
                STA .index2Lo
                LDA .goal + 1
                STA .index2Hi

copSta          LDY #$00
copCyc          
                LDA (.zeroPageLo),y
                STA (.index2Lo),y

                ; ha a hi bájt egyezik, akkor kell megnézni, hogy a y és a lo egyezik-e ha igen, kilép
                LDA .zeroPageHi
                CMP .to + 1
                BNE nextByte; folytatjuk a maso megnézni az ynnal
                CPY .to
                BEQ copyEnd

nextByte        INY
                BNE copCyc

                CLC
                LDA #$01
                ADC .index2Hi
                STA .index2Hi

                CLC
                LDA #$01 
                ADC .zeroPageHi
                STA .zeroPageHi

                JMP copSta

copyEnd         STA $FF3F
;        NOP
;        NOP
;        NOP

        ; place of jsr that run
                JSR $f270
                STA $FF3E
        NOP
;        NOP
;        NOP
;        RTS
        ;SEI

        PLA
        STA .zeroPageHi
        PLA
        STA .zeroPageLo
        CLI
                JMP $800a











; ### A PROGRAM
;~ * = baseInit ; $1070 ;$6000
maincode_start = *

!pseudopc baseInit {

; Start
adrX000         JMP start               ; start address                         ; indításkori első belépési pont
adrX003         JMP store_for_basic     ; start address +3 byte                 ; rutin, ami kitölti a HiRes basichez tartozó storag egérpozíciót
adrX006         JMP interruptHandle     ; start address +6 byte                 ; megszakítás belépése (lehetősége)
adrX009         JMP continue            ; start address +9 byte                 ; billentyűkombinációval való kilpés utáni újraindítás

         ; rutin, ami kitölti a HiRes basichez tartozó storag egérpozíciót
store_for_basic LDA .MerLimXHi
                STA .MerLimXHiStor
                LDA .MerLimX
                STA .MerLimXStor
                LDA .MerLimY
                STA .MerLimYStor

                JMP .addrBackToRom
;                NOP
;                NOP
;                RTS

        ; indításkori első belépési pont
start           LDA #$80
                STA .rsbcounter
        NOP ; SEI    ; Not needed because the loader set it
                JSR aciaRsbClear        ; ACIA ideiglenes bájtjainak törlése
                JSR fillJmpStoreBasic
                ;JSR aciaInit
;                JSR sidInit
;                JSR initInterrupt
;                CLI
                LDA #$A0 ; 60 A0
                STA splitScreen
;                NOP

                JSR setEndOfBasic

;
;                CLC
;                LDA actualRaster
;                ADC #$16
;handRaChChrCik0 CMP $FF1D
;                BCS handRaChChrCik0


; init * = $1110
; (03f7) copy to 03f7 to have a function that can call basic subroutine
; MINDENT sta ff3f-fel kell befejezni.. hogy RoM legye a default

        ; dataTransfer to 03f7 - begin
                LDX #$FF
copyCycle       INX
                LDA laprutinok_start,x
                STA $03f7,x
                CPX #$21;#$26 ; Length of routin to trasfer
                BNE copyCycle
                JSR aciaInit
                JSR sidInit
                JSR initInterrupt
        NOP ; CLI    ; Not needed because the loader clear it

                RTS
        ; dataTransfer to 03f7 - end




; .addrCpFnFrom -re be kell állítani az itteni kezdetet  ; !!!!!!!!!!!!!                 cím javításkor ezt is kell írni                 !!!!!!!!!!!!!



laprutinok_start


        ; POINT restart - begin (after exit)
;restart = $03f7 (routins)
        SEI ;  NEED THIS!!
                STA .toRAM       ; RAM-ra
                JMP baseInit+9
        ; restart - end


        ; POINT interrupthandle - begin
.jmpInterrupt = * - laprutinok_start + routins        ;Kiszámolja a ".jmpInterrupt" rutin valós címét, ... - ;.jmpInterrupt= $03FD
                STA .toRAM       ; to RAM
                JMP interruptHandle
        ; interrupthandle - end


        ; POINT return from interrupthandle - begin
.jmpToRom = * - laprutinok_start + routins        ;Kiszámolja a ".jmpToRom" rutin valós címét, ...  - ;.jmpToRom = $0403
                STA .toROM       ; to ROM
;.addrRetFromIn = $0406
                JMP $fcbe
        ; return from interrupthandle - end



        ; POINT function call from ROM - begin
.addrRomCall = * - laprutinok_start + routins        ;Kiszámolja a ".addrRomCall" rutin valós címét, ... - ;.addrRomCall = $0409
                STA .toROM      ; ROM-ra
                JSR $04a1       ; Mindegy, mert úgy is felülcsapjuk használat előtt - $04a1 (ram olvasó rutin RTS-e) $0401 és $0402 lesz a két cím bájt
                STA .toRAM      ; RAM-ra
                RTS
        ; function call from ROM - end


        ; POINT come back from ram to ROM
.addrBackToRom = * - laprutinok_start + routins        ;Kiszámolja a ".addrBackToRom" rutin valós címét, ... - ;.addrBackToRom = $0413 ;
                STA .toROM       ; to ROM
        CLI ;  NEED THIS!!
                RTS
        ; come back from ram to ROM - end


        ; It has to be end because of other bytes
        ; the last statement must fall into $041d

;init * = .baseInit2 ; $10DA
; ### FUNCTIONS
        ; Ez legyártja azt a ramváltást, és ugrást ami annak a függvénynek a meghívásához kell, ami fixálja a hires címeket a basic számára
fillJmpStoreBasic
        ; need switch to RAM
                LDA #$78
                STA .jmpStoreBasicSI ; toBasicKernal toIncl1Kernal
                LDA #$8D
                STA .jmpStoreBasic
                LDA #<.toRAM ; #$3F ; mindig 000$ff3F -> ROM ; !!!!!!!!!!!!!          RAM-ROM javításkor   ezt is kell írni                 !!!!!!!!!!!!!
                STA .jmpStoreBasicLo
                LDA #>.toRAM; #$FF ; mindig $ff3e
                STA .jmpStoreBasicHi
        ; jump
                LDA #$4c
                STA .jmpStoreBasic+3
                LDA #<baseInit+3       ;#$73 ; 03           ; !!!!!!!!!!!!!                 cím javításkor ezt is kell írni                 !!!!!!!!!!!!!
                STA .jmpStoreBasicLo+3
                LDA #>baseInit         ;#$60; F2; 60 ; 60           ; !!!!!!!!!!!!!                 cím javításkor ezt is kell írni                 !!!!!!!!!!!!!
                STA .jmpStoreBasicHi+3










; TODO ez nincs benne a versionban
; TODO ez maradt ki

        RTS ; NEED TO UPDATE THE PRG VERSION









; drop out this feature becouse need some space to sei and cli in routins
        ; SET mousehandling INTERRUPT | Azért kell kétszer, hogy lecsekkoljuk hogy mi vagyunk-e ott, mert ha igen, akkor nem módosítjuk
        ; (többszöri indítás ne rontsa el a másik modult -> kompatibilitás)
;initInterrupt   LDA $0314
;                CMP #<.jmpInterrupt ; #$FD                ; jmpInterrupt Lo
;                BEQ initInterruptn1
;                STA .pointerForRtsLo    ; LO

;initInterruptn1 LDA $0315
;                CMP #>.jmpInterrupt ; #$03                ; jmpInterrupt Hi
;                BEQ initInterruptn2
;                STA .pointerForRtsHi    ; HI

;initInterruptn2
initInterrupt   LDA #<.jmpInterrupt ; #$FD                ; jmpInterrupt Lo
                STA $0314               ; LO
                LDA #>.jmpInterrupt ; #$03                ; jmpInterrupt Hi
                STA $0315               ; HI
                ;CLI

                RTS

;-----------------------------------------------------------------------------------------------------------------------
; Main code
;-----------------------------------------------------------------------------------------------------------------------
!source "main.asm"

; We need to SET the end of basic
setEndOfBasic ; Tehát $f270-től indulunk
                LDA #<baseInit
                STA $37
                STA $0533

                LDA #>baseInit
                STA $38
                STA $0534
                RTS
}	; !pseudopc

maincode_end = *
maincode_len = maincode_end - maincode_start

!if baseInit + maincode_len > $fbff {
	!error "Mouse driver exceeds $fbff, please move baseInit back"
}
