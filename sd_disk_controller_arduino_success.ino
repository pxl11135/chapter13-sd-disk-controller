#include <SPI.h>
#include <SdFat.h>

/*
  SD DISK CONTROLLER for Z80 + 8255

  起動時:
    1. SDカード初期化
    2. CPMDISK.BIN の存在確認
    3. 無ければ E5H で初期化したディスクイメージを自動作成
    4. サイズが正しいか確認
    5. Z80からのREAD/WRITEコマンド待ち
*/

const uint8_t CS_PIN = 53;

SdFat SD;
FsFile f;

const char *DISK_FILE = "CPMDISK.BIN";

const uint16_t SECTOR_SIZE = 128;
const uint16_t SECTORS_PER_TRACK = 26;
const uint16_t TRACKS = 80;

const uint32_t DISK_SIZE =
  (uint32_t)TRACKS * SECTORS_PER_TRACK * SECTOR_SIZE;   // 266240 bytes

#define CMD_READ   0x01
#define CMD_WRITE  0x02

// Port L 制御線
#define ACK_BIT    0x01   // PL0 : Z80  -> Mega
#define CMD_READY  0x02   // PL1 : Z80  -> Mega
#define DATA_READY 0x10   // PL4 : Mega -> Z80
#define CMD_ACK    0x20   // PL5 : Mega -> Z80

uint8_t sectorBuf[SECTOR_SIZE];

/*
  CPMDISK.BIN が無い場合に作成する。
  CP/Mの未使用ディレクトリエントリに合わせて E5H で埋める。
*/
bool createDiskImage() {
  Serial.println("CPMDISK.BIN not found");
  Serial.println("Creating CPMDISK.BIN...");

  if (!f.open(DISK_FILE, O_CREAT | O_TRUNC | O_RDWR)) {
    Serial.println("CREATE NG");
    return false;
  }

  uint8_t fillBuf[SECTOR_SIZE];

  for (uint16_t i = 0; i < SECTOR_SIZE; i++) {
    fillBuf[i] = 0xE5;
  }

  uint32_t totalSectors = (uint32_t)TRACKS * SECTORS_PER_TRACK;

  for (uint32_t s = 0; s < totalSectors; s++) {
    if (f.write(fillBuf, SECTOR_SIZE) != SECTOR_SIZE) {
      Serial.println("CREATE WRITE NG");
      f.close();
      return false;
    }
  }

  f.sync();
  f.close();

  Serial.println("CREATE OK");
  return true;
}

/*
  CPMDISK.BIN の存在とサイズを確認する。
  無ければ自動作成する。
*/
bool prepareDiskImage() {
  if (!SD.exists(DISK_FILE)) {
    if (!createDiskImage()) {
      return false;
    }
  }

  if (!f.open(DISK_FILE, O_RDONLY)) {
    Serial.println("DISK OPEN CHECK NG");
    return false;
  }

  uint32_t sz = f.fileSize();
  f.close();

  Serial.print("CPMDISK.BIN size=");
  Serial.println(sz);

  if (sz != DISK_SIZE) {
    Serial.println("DISK SIZE NG");
    Serial.print("Expected=");
    Serial.println(DISK_SIZE);
    return false;
  }

  Serial.println("DISK IMAGE OK");
  return true;
}

/*
  Track/Sector を CPMDISK.BIN 内のバイト位置に変換する。
  sector は 1始まり。
*/
uint32_t sectorOffset(uint16_t track, uint16_t sector) {
  return ((uint32_t)track * SECTORS_PER_TRACK + (sector - 1)) * SECTOR_SIZE;
}

/*
  SDカードから1セクタ読む。
*/
bool readSector(uint16_t track, uint16_t sector, uint8_t *buf) {
  if (track >= TRACKS) {
    Serial.println("READ TRACK NG");
    return false;
  }

  if (sector < 1 || sector > SECTORS_PER_TRACK) {
    Serial.println("READ SECTOR NG");
    return false;
  }

  uint32_t off = sectorOffset(track, sector);

  Serial.print("READ T=");
  Serial.print(track);
  Serial.print(" S=");
  Serial.print(sector);
  Serial.print(" OFFSET=");
  Serial.println(off);

  if (!f.open(DISK_FILE, O_RDONLY)) {
    Serial.println("OPEN READ NG");
    return false;
  }

  if (!f.seekSet(off)) {
    Serial.println("SEEK READ NG");
    f.close();
    return false;
  }

  if (f.read(buf, SECTOR_SIZE) != SECTOR_SIZE) {
    Serial.println("SECTOR READ NG");
    f.close();
    return false;
  }

  f.close();
  Serial.println("SECTOR READ OK");
  return true;
}

/*
  SDカードへ1セクタ書く。
*/
bool writeSector(uint16_t track, uint16_t sector, uint8_t *buf) {
  if (track >= TRACKS) {
    Serial.println("WRITE TRACK NG");
    return false;
  }

  if (sector < 1 || sector > SECTORS_PER_TRACK) {
    Serial.println("WRITE SECTOR NG");
    return false;
  }

  uint32_t off = sectorOffset(track, sector);

  Serial.print("WRITE T=");
  Serial.print(track);
  Serial.print(" S=");
  Serial.print(sector);
  Serial.print(" OFFSET=");
  Serial.println(off);

  if (!f.open(DISK_FILE, O_RDWR)) {
    Serial.println("OPEN WRITE NG");
    return false;
  }

  if (!f.seekSet(off)) {
    Serial.println("SEEK WRITE NG");
    f.close();
    return false;
  }

  if (f.write(buf, SECTOR_SIZE) != SECTOR_SIZE) {
    Serial.println("SECTOR WRITE NG");
    f.close();
    return false;
  }

  f.sync();
  f.close();

  Serial.println("SECTOR WRITE OK");
  return true;
}

/*
  Z80 -> Arduino 1バイト受信
*/
uint8_t recvByteFromZ80() {
  while ((PINL & CMD_READY) == 0) {
    ;
  }

  uint8_t v = PINC;

  PORTL |= CMD_ACK;

  while ((PINL & CMD_READY) != 0) {
    ;
  }

  PORTL &= ~CMD_ACK;

  return v;
}

/*
  Arduino -> Z80 1バイト送信
*/
void sendByteToZ80(uint8_t v) {
  PORTA = v;

  PORTL |= DATA_READY;

  while ((PINL & ACK_BIT) == 0) {
    ;
  }

  PORTL &= ~DATA_READY;

  while ((PINL & ACK_BIT) != 0) {
    ;
  }
}

void send128ToZ80(uint8_t *buf) {
  for (uint8_t i = 0; i < SECTOR_SIZE; i++) {
    sendByteToZ80(buf[i]);
  }
}

void recv128FromZ80(uint8_t *buf) {
  for (uint8_t i = 0; i < SECTOR_SIZE; i++) {
    buf[i] = recvByteFromZ80();
  }
}

void setup() {
  Serial.begin(115200);
  delay(1000);

  Serial.println();
  Serial.println("SD DISK CONTROLLER");
  Serial.println("------------------");

  // Mega PORTA(D22-D29) -> 8255 Port A
  DDRA = 0xFF;

  // Mega PORTC(D37-D30) <- 8255 Port B
  DDRC = 0x00;

  // PL4/PL5 output, PL0/PL1 input
  DDRL = DATA_READY | CMD_ACK;
  PORTL = 0x00;

  if (!SD.begin(CS_PIN, SD_SCK_MHZ(4))) {
    Serial.println("SD BEGIN NG");
    while (1);
  }

  Serial.println("SD OK");

  if (!prepareDiskImage()) {
    Serial.println("DISK IMAGE PREPARE NG");
    while (1);
  }

  Serial.println("WAIT COMMAND...");
}

void loop() {
  uint8_t cmd = recvByteFromZ80();
  uint8_t trk = recvByteFromZ80();
  uint8_t sec = recvByteFromZ80();

  if (cmd == CMD_READ) {
    if (readSector(trk, sec, sectorBuf)) {
      sendByteToZ80(0x00);
      send128ToZ80(sectorBuf);
    } else {
      sendByteToZ80(0xFF);
    }
  }

  else if (cmd == CMD_WRITE) {
    recv128FromZ80(sectorBuf);

    if (writeSector(trk, sec, sectorBuf)) {
      sendByteToZ80(0x00);
    } else {
      sendByteToZ80(0xFF);
    }
  }

  else {
    Serial.print("UNKNOWN CMD=");
    Serial.println(cmd, HEX);
    sendByteToZ80(0xFE);
  }
}