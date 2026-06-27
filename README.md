# Arduino Mega SD Disk Controller for Z80 CP/M

本リポジトリは、書籍「番外編 Arduino MegaによるSDディスクコントローラ」で使用した実験用ソースコードです。

## 内容

- Arduino Mega用 SDディスクコントローラ
- Z80側 WRITEテストプログラム
- Z80側 READテストプログラム
- CP/M BIOS組み込み用サンプルコード
- 8255との接続メモ

## ディスクイメージ

SDカード上に `CPMDISK.BIN` を作成します。

サイズは以下です。

```text
80 tracks × 26 sectors × 128 bytes = 266240 bytes
