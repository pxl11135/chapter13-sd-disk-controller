# Arduino Mega SD Disk Controller for Z80 CP/M

**Modern SD card storage for a classic Z80 computer.**

実機のZ80 CP/MコンピューターにSDカードストレージを実装する。

![CPU](https://img.shields.io/badge/CPU-Z80-blue)
![MCU](https://img.shields.io/badge/MCU-Arduino%20Mega-00979D)
![Interface](https://img.shields.io/badge/Interface-8255%20PPI-purple)
![Storage](https://img.shields.io/badge/Storage-SD%20Card-green)
![OS](https://img.shields.io/badge/OS-CP%2FM%202.2-orange)

**Jun Watanabe / 渡辺 潤**

---

## Overview / 概要

Arduino Megaを使用した、自作Z80 CP/Mコンピューター用のSDディスクコントローラです。

Z80側の8255 PPIとArduino Megaを8ビットパラレルインターフェースで接続し、SDカード上のディスクイメージに対してセクタ単位の読み書きを行います。

従来のフロッピーディスクとは異なるストレージ方式を実現するための実験的なプロジェクトです。

This project implements an experimental SD disk controller for a real, homebuilt Z80 CP/M computer using an Arduino Mega.

The Z80 communicates with the Arduino through an 8255 programmable peripheral interface. Sector-level read and write operations are performed on a disk image stored on an SD card.

---

## System Architecture / システム構成

```text
+--------------------------+
|    Real Z80 Computer     |
|         CP/M 2.2         |
|       BIOS / DMA         |
+------------+-------------+
             |
             | Z80 System Bus
             v
+--------------------------+
|         8255 PPI         |
|                          |
| Port A : Data Input      |
| Port B : Data Output     |
| Port C : Handshake       |
+------------+-------------+
             |
             | 8-bit Parallel Interface
             | Hardware Handshake
             v
+--------------------------+
|       Arduino Mega       |
|                          |
| Command Processing       |
| 128-byte Sector Buffer   |
| Disk Image Management    |
| SdFat Library            |
+------------+-------------+
             |
             | SPI (4 MHz)
             v
+--------------------------+
|         SD Card          |
|                          |
|       CPMDISK.BIN        |
|         260 KiB          |
+--------------------------+
```

---

## Features / 主な機能

- Real Z80 hardware support / 実機Z80対応
- 8255 PPI parallel interface / 8255パラレルインターフェース
- Hardware handshaking / ハードウェアハンドシェイク
- 128-byte sector read and write / 128バイトセクタ読み書き
- Automatic disk image creation / ディスクイメージ自動生成
- Disk image size verification / ディスクイメージサイズ検証
- CP/M BIOS integration example / CP/M BIOS組み込み例
- Independent Z80 test programs / Z80単体試験プログラム
- Serial diagnostic output / シリアル診断出力

---

## Hardware Specifications / ハードウェア仕様

| Item / 項目 | Specification / 仕様 |
|---|---|
| Host CPU | Z80 |
| Parallel interface | 8255 PPI |
| Disk controller | Arduino Mega 2560 |
| Data bus | 8-bit parallel |
| Storage | SD Card |
| SD interface | SPI |
| SPI clock | 4 MHz |
| SD chip select | D53 |
| Debug serial | 115200 bps |

---

## Disk Geometry / ディスク仕様

| Parameter / 項目 | Value / 設定値 |
|---|---:|
| Tracks | 80 |
| Sectors per track | 26 |
| Bytes per sector | 128 |
| Total sectors | 2,080 |
| Disk image size | 266,240 bytes |
| Capacity | 260 KiB |
| Initial fill value | E5H |

```text
80 tracks x 26 sectors x 128 bytes
              =
         266,240 bytes
              =
           260 KiB
```

### Disk Image / ディスクイメージ

```text
CPMDISK.BIN
```

起動時にSDカード上のディスクイメージを確認します。

ファイルが存在しない場合は、全領域をE5Hで初期化したディスクイメージを自動生成します。

The controller checks for the disk image during startup. If the file does not exist, a new image is automatically created and filled with E5H.

---

## Communication Protocol / 通信プロトコル

### Commands / コマンド

| Command | Code | Description |
|---|---|---|
| READ | 01H | Read one sector |
| WRITE | 02H | Write one sector |

### READ Operation

```text
Z80 --> Arduino : READ command (01H)
Z80 --> Arduino : Track
Z80 --> Arduino : Sector
Z80 <-- Arduino : Status
Z80 <-- Arduino : 128 bytes of data
                  (on success)
```

### WRITE Operation

```text
Z80 --> Arduino : WRITE command (02H)
Z80 --> Arduino : Track
Z80 --> Arduino : Sector
Z80 --> Arduino : 128 bytes of data
Z80 <-- Arduino : Status
```

### Status Codes / ステータスコード

| Code | Description |
|---|---|
| 00H | Success / 正常終了 |
| FFH | Disk error / ディスクエラー |
| FEH | Unknown command / 未定義コマンド |

---

## 8255 Interface / 8255インターフェース

| Port | I/O Address | Function |
|---|---|---|
| Port A | 80H | Arduino to Z80 data |
| Port B | 81H | Z80 to Arduino data |
| Port C | 82H | Handshake signals |
| Control | 83H | PPI configuration |

### Handshake Signals / ハンドシェイク信号

| Signal | 8255 | Direction |
|---|---|---|
| ACK | PC0 | Z80 to Arduino |
| CMD_READY | PC1 | Z80 to Arduino |
| DATA_READY | PC4 | Arduino to Z80 |
| CMD_ACK | PC5 | Arduino to Z80 |

For detailed wiring, refer to the supplied interface connection PDF.

詳細な配線については、付属のインターフェース接続資料を参照してください。

---

## Getting Started / 使用方法

### Requirements / 必要な環境

- Z80 computer with 8255 PPI
- Arduino Mega 2560
- SD card module
- SD card
- Arduino IDE
- SdFat library
- Z80 assembler

### Arduino Setup / Arduino側の準備

1. Install the SdFat library using Arduino IDE Library Manager.
2. Open `sd_disk_controller_arduino_success.ino`.
3. Select Arduino Mega 2560.
4. Connect the SD card module and 8255 interface.
5. Compile and upload the firmware.
6. Open the serial monitor at 115200 bps.

Arduino IDEのライブラリマネージャーからSdFatライブラリをインストールし、Arduino Megaにファームウェアを書き込みます。

### Startup Messages / 起動メッセージ

```text
SD DISK CONTROLLER
------------------
SD OK
CPMDISK.BIN size=266240
WAIT COMMAND...
```

---

## Z80 Test Programs / Z80試験プログラム

Independent READ and WRITE test programs are included for hardware verification before BIOS integration.

BIOSへの組み込みに先立ち、ハードウェアと通信プロトコルを確認するための単体試験プログラムを収録しています。

| Item / 項目 | Address / アドレス |
|---|---|
| WRITE test entry | 8000H |
| READ test entry | 8200H |
| Data buffer | 9000H - 907FH |
| Error status | 9100H |

The test programs access Track 50, Sector 21.

試験プログラムはトラック50、セクタ21を対象として読み書きを行います。

**Warning:** The WRITE test overwrites the target sector. Use a test disk image or make a backup before running it.

**注意：** WRITE試験は対象セクタを上書きします。試験用ディスクイメージを使用するか、事前にバックアップしてください。

---

## CP/M BIOS Integration / CP/M BIOSへの組み込み

The supplied `BIOS_RD_WR.asm` provides example READ and WRITE routines for integration into a CP/M BIOS.

The routines transfer 128-byte sectors between the SD disk controller and the CP/M DMA buffer.

`BIOS_RD_WR.asm`には、CP/M BIOSへ組み込むためのREADおよびWRITEルーチンのサンプルを収録しています。

実際の組み込みには、既存BIOSのディスクパラメータ、I/Oアドレスおよびメモリ構成との整合が必要です。

---

## Repository Contents / ファイル構成

| File | Description / 内容 |
|---|---|
| `sd_disk_controller_arduino_success.ino` | Arduino Mega firmware / コントローラ本体 |
| `z80_sd_write_8000_success.asm` | Z80 WRITE test / 書き込み試験 |
| `z80_sd_read_8200_success.asm` | Z80 READ test / 読み込み試験 |
| `BIOS_RD_WR.asm` | CP/M BIOS integration example / BIOS組み込み例 |
| `SDカードIFの接続.pdf` | Interface wiring / 接続資料 |
| `README.md` | Project documentation / プロジェクト説明 |
| `LICENSE` | MIT License / MITライセンス |

---

## Related Projects / 関連プロジェクト

This project is part of a series of homebuilt retrocomputing systems.

本プロジェクトは、自作レトロコンピューター開発プロジェクトの一部です。

- [CP/M 2.2 Z80 FDD System](https://github.com/pxl11135/cpm22-z80-fdd) — BIOS, boot ROM and utilities
- [Raspberry Pi CP/M Terminal](https://github.com/pxl11135/raspi-cpm-terminal) — Python-based green-screen terminal
- [Tang Nano 9K FPGA CP/M Terminal](https://github.com/pxl11135/fpga-cpm-terminal) — Dedicated FPGA hardware terminal

---

## Book Companion Project / 書籍関連プロジェクト

本リポジトリは、自作CP/Mコンピューターの開発過程をまとめた書籍の番外編「Arduino MegaによるSDディスクコントローラ」に関連する技術資料です。

This repository contains companion source code and technical materials for a book documenting the development of a homebuilt CP/M computer.

---
## License / ライセンス

Copyright (c) 2026 Jun Watanabe

著者オリジナルのソースコードはMITライセンスで公開します。
詳細は [LICENSE](LICENSE) を参照してください。

第三者のソフトウェアやライブラリは、それぞれのライセンス条件に従います。

The author's original source code is released under the MIT License.
See [LICENSE](LICENSE) for details.

Third-party software and libraries remain subject to their respective license terms.

## AI Assistance / AIの活用

本プロジェクトでは、ソフトウェア開発、コードの検討および技術資料の整理に生成AI（ChatGPT）を補助ツールとして活用しています。

Generative AI (ChatGPT) has been used as an assistance tool for software development, code review and technical documentation.

---

**Classic hardware. Modern storage. Real CP/M.**
