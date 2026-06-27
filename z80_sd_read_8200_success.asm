;============================================================
;  Z80 -> Arduino Mega SD DISK CONTROLLER
;  READ TEST PROGRAM
;
;  目的:
;    Arduino Mega側SDカード上の CPMDISK.BIN から
;    Track 50 / Sector 21 を読み出し、
;    Z80のRAM 9000H へ128バイト格納する。
;
;  実行アドレス:
;    8200H
;
;  使用メモリ:
;    9000H - 907FH : 読み込みデータ
;    9100H         : エラー表示用
;
;  8255接続:
;    Port A : Arduino -> Z80 データ入力
;    Port B : Z80 -> Arduino データ出力
;    Port C : ハンドシェイク信号
;
;============================================================

        ORG     8200H

;------------------------------------------------------------
; 8255 I/O address
;------------------------------------------------------------
PPI_A   EQU     80H     ; Arduino -> Z80 data
PPI_B   EQU     81H     ; Z80 -> Arduino data
PPI_C   EQU     82H     ; control port
PPI_CTL EQU     83H     ; control word port

;------------------------------------------------------------
; Port C bit assignment
;------------------------------------------------------------
ACK_BIT    EQU  01H     ; PC0 Z80 -> Arduino
CMD_READY  EQU  02H     ; PC1 Z80 -> Arduino
DATA_READY EQU  10H     ; PC4 Arduino -> Z80
CMD_ACK    EQU  20H     ; PC5 Arduino -> Z80

;------------------------------------------------------------
; Command
;------------------------------------------------------------
CMD_READ   EQU  01H

START:
        LD      SP,0F000H

;------------------------------------------------------------
; 8255初期化
; PA=input, PB=output, PC upper=input, PC lower=output
;------------------------------------------------------------
        LD      A,98H
        OUT     (PPI_CTL),A

;------------------------------------------------------------
; ACK=0, CMD_READY=0
;------------------------------------------------------------
        XOR     A
        OUT     (PPI_C),A

;------------------------------------------------------------
; Arduinoへ READ コマンドを送る
;------------------------------------------------------------
        LD      A,CMD_READ
        CALL    SEND_CMD_BYTE

;------------------------------------------------------------
; Track番号送信
;------------------------------------------------------------
        LD      A,50
        CALL    SEND_CMD_BYTE

;------------------------------------------------------------
; Sector番号送信
;------------------------------------------------------------
        LD      A,21
        CALL    SEND_CMD_BYTE

;------------------------------------------------------------
; Arduinoからステータス受信
; 00H以外ならエラー
;------------------------------------------------------------
        CALL    RECV_BYTE
        CP      00H
        JP      NZ,ERROR

;------------------------------------------------------------
; 128バイトを9000Hへ受信
;------------------------------------------------------------
        LD      HL,9000H
        LD      B,128

READ_LOOP:
        CALL    RECV_BYTE
        LD      (HL),A
        INC     HL
        DJNZ    READ_LOOP

OK:
        JP      OK

ERROR:
        LD      HL,9100H
        LD      (HL),0EEH
        JP      ERROR


;============================================================
; SEND_CMD_BYTE
;
; Z80からArduinoへ1バイト送信する。
; READコマンド、Track番号、Sector番号の送信に使う。
;============================================================
SEND_CMD_BYTE:
        OUT     (PPI_B),A

        LD      A,CMD_READY
        OUT     (PPI_C),A

WAIT_CMD_ACK_H:
        IN      A,(PPI_C)
        AND     CMD_ACK
        JP      Z,WAIT_CMD_ACK_H

        XOR     A
        OUT     (PPI_C),A

WAIT_CMD_ACK_L:
        IN      A,(PPI_C)
        AND     CMD_ACK
        JP      NZ,WAIT_CMD_ACK_L

        RET


;============================================================
; RECV_BYTE
;
; ArduinoからZ80へ1バイト受信する。
; READ時のステータス受信と128バイトデータ受信に使う。
;============================================================
RECV_BYTE:
WAIT_DR:
        IN      A,(PPI_C)
        AND     DATA_READY
        JP      Z,WAIT_DR

        IN      A,(PPI_A)
        PUSH    AF

        LD      A,ACK_BIT
        OUT     (PPI_C),A

WAIT_DROP:
        IN      A,(PPI_C)
        AND     DATA_READY
        JP      NZ,WAIT_DROP

        XOR     A
        OUT     (PPI_C),A

        POP     AF
        RET

        END