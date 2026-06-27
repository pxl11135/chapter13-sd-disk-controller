;============================================================
;  Z80 -> Arduino Mega SD DISK CONTROLLER
;  WRITE TEST PROGRAM
;
;  目的:
;    Z80のRAM 9000H から128バイトを読み出し、
;    Arduino Mega側SDカード上の CPMDISK.BIN の
;    Track 50 / Sector 21 へ書き込む。
;
;  実行アドレス:
;    8000H
;
;  使用メモリ:
;    9000H - 907FH : 書き込みデータ
;    9100H         : エラー表示用
;
;  8255接続:
;    Port A : Arduino -> Z80 データ入力
;    Port B : Z80 -> Arduino データ出力
;    Port C : ハンドシェイク信号
;
;  Port C bit:
;    PC0 : ACK        Z80 -> Arduino
;    PC1 : CMD_READY  Z80 -> Arduino
;    PC4 : DATA_READY Arduino -> Z80
;    PC5 : CMD_ACK    Arduino -> Z80
;
;============================================================

        ORG     8000H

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
CMD_WRITE  EQU  02H

START:
        LD      SP,0F000H

;------------------------------------------------------------
; 8255初期化
;
; Control word = 98H
;
; bit7 = 1 : mode set
; Group A mode 0
; Port A = input
; PC upper = input
; Group B mode 0
; Port B = output
; PC lower = output
;
; つまり:
;   PA       : Arduinoからのデータを読む
;   PB       : Arduinoへデータを送る
;   PC0,PC1  : Z80からArduinoへの制御出力
;   PC4,PC5  : ArduinoからZ80への制御入力
;------------------------------------------------------------
        LD      A,98H
        OUT     (PPI_CTL),A

;------------------------------------------------------------
; 制御線を初期状態へ
; ACK=0, CMD_READY=0
;------------------------------------------------------------
        XOR     A
        OUT     (PPI_C),A

;------------------------------------------------------------
; Arduinoへ WRITE コマンドを送る
;------------------------------------------------------------
        LD      A,CMD_WRITE
        CALL    SEND_CMD_BYTE

;------------------------------------------------------------
; Track番号を送る
; 今回は Track 50
;------------------------------------------------------------
        LD      A,50
        CALL    SEND_CMD_BYTE

;------------------------------------------------------------
; Sector番号を送る
; 今回は実験用に Sector 21
;------------------------------------------------------------
        LD      A,21
        CALL    SEND_CMD_BYTE

;------------------------------------------------------------
; 9000Hから128バイトをArduinoへ送る
;------------------------------------------------------------
        LD      HL,9000H
        LD      B,128

WRITE_LOOP:
        LD      A,(HL)
        CALL    SEND_CMD_BYTE
        INC     HL
        DJNZ    WRITE_LOOP

;------------------------------------------------------------
; Arduinoからステータスを受け取る
; 00H = 正常終了
; FFH = エラー
;------------------------------------------------------------
        CALL    RECV_BYTE
        CP      00H
        JP      NZ,ERROR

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
;
; 入力:
;   A = 送信データ
;
; 使用信号:
;   Port B    : データ
;   CMD_READY : Z80がデータを出したことを示す
;   CMD_ACK   : Arduinoが受け取ったことを示す
;
; 手順:
;   1. Port Bへデータ出力
;   2. CMD_READY=1
;   3. CMD_ACK=1を待つ
;   4. CMD_READY=0
;   5. CMD_ACK=0を待つ
;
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
;
; 出力:
;   A = 受信データ
;
; 使用信号:
;   Port A     : データ
;   DATA_READY : Arduinoがデータを出したことを示す
;   ACK        : Z80が受け取ったことを示す
;
; 手順:
;   1. DATA_READY=1を待つ
;   2. Port Aからデータ入力
;   3. ACK=1
;   4. DATA_READY=0を待つ
;   5. ACK=0
;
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