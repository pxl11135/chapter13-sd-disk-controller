;============================================================
; CP/M BIOS SD READ / WRITE skeleton
;
; 前提:
;   SETTRK で REQTRK にトラック番号保存済み
;   SETSEC で REQSEC にセクタ番号保存済み
;   SETDMA で DMAADR にDMAアドレス保存済み
;
; 戻り値:
;   A = 00H 正常
;   A = 01H エラー
;============================================================

CMD_READ   EQU     01H
CMD_WRITE  EQU     02H

;------------------------------------------------------------
; READ
; 指定された Track/Sector をSDから読み、
; DMAADR が指すメモリへ128バイト転送する
;------------------------------------------------------------
READ:
        LD      A,CMD_READ
        CALL    SEND_CMD_BYTE

        LD      A,(REQTRK)
        CALL    SEND_CMD_BYTE

        LD      A,(REQSEC)
        CALL    SEND_CMD_BYTE

        ; Arduinoからstatus受信
        CALL    RECV_BYTE
        OR      A
        JR      NZ,READ_ERR

        ; DMAADRへ128バイト受信
        LD      HL,(DMAADR)
        LD      B,128

READ_LOOP:
        CALL    RECV_BYTE
        LD      (HL),A
        INC     HL
        DJNZ    READ_LOOP

        XOR     A               ; A=0 正常
        RET

READ_ERR:
        LD      A,01H
        RET


;------------------------------------------------------------
; WRITE
; DMAADR が指す128バイトをSDへ書き込む
;------------------------------------------------------------
WRITE:
        LD      A,CMD_WRITE
        CALL    SEND_CMD_BYTE

        LD      A,(REQTRK)
        CALL    SEND_CMD_BYTE

        LD      A,(REQSEC)
        CALL    SEND_CMD_BYTE

        ; DMAADRから128バイト送信
        LD      HL,(DMAADR)
        LD      B,128

WRITE_LOOP:
        LD      A,(HL)
        CALL    SEND_CMD_BYTE
        INC     HL
        DJNZ    WRITE_LOOP

        ; Arduinoからstatus受信
        CALL    RECV_BYTE
        OR      A
        JR      NZ,WRITE_ERR

        XOR     A               ; A=0 正常
        RET

WRITE_ERR:
        LD      A,01H
        RET


;------------------------------------------------------------
; SETTRK
; BC = track
; 今回は80トラック程度なのでCだけ保存してもよい
;------------------------------------------------------------
SETTRK:
        LD      A,C
        LD      (REQTRK),A
        RET


;------------------------------------------------------------
; SETSEC
; BC = sector
; CP/Mから渡される論理セクタ番号を保存
;------------------------------------------------------------
SETSEC:
        LD      A,C
        LD      (REQSEC),A
        RET


;------------------------------------------------------------
; SETDMA
; BC = DMA address
;------------------------------------------------------------
SETDMA:
        LD      (DMAADR),BC
        RET


;------------------------------------------------------------
; 作業変数
;------------------------------------------------------------
REQTRK:
        DEFB    0

REQSEC:
        DEFB    1

DMAADR:
        DEFW    0080H




;以下のルーチンを下に置く

;============================================================
; SEND_CMD_BYTE
; A = Z80 -> Arduino 送信データ
;============================================================
SEND_CMD_BYTE:
        OUT     (PPI_B),A

        LD      A,CMD_READY
        OUT     (PPI_C),A

WAIT_CMD_ACK_H:
        IN      A,(PPI_C)
        AND     CMD_ACK
        JR      Z,WAIT_CMD_ACK_H

        XOR     A
        OUT     (PPI_C),A

WAIT_CMD_ACK_L:
        IN      A,(PPI_C)
        AND     CMD_ACK
        JR      NZ,WAIT_CMD_ACK_L

        RET


;============================================================
; RECV_BYTE
; A = Arduino -> Z80 受信データ
;============================================================
RECV_BYTE:
WAIT_DR:
        IN      A,(PPI_C)
        AND     DATA_READY
        JR      Z,WAIT_DR

        IN      A,(PPI_A)
        PUSH    AF

        LD      A,ACK_BIT
        OUT     (PPI_C),A

WAIT_DROP:
        IN      A,(PPI_C)
        AND     DATA_READY
        JR      NZ,WAIT_DROP

        XOR     A
        OUT     (PPI_C),A

        POP     AF
        RET