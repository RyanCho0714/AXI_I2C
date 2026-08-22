# AXI I2C Peripheral (MicroBlaze SoC)

AXI4-Lite 인터페이스를 갖는 커스텀 I2C 마스터 IP를 설계하고, Xilinx MicroBlaze 기반 SoC(Basys-3 보드)에 GPIO/UART/Timer/SPI 등 다른 AXI 페리페럴과 함께 통합한 프로젝트입니다. bare-metal C 드라이버로 I2C LCD(PCF8574 백팩, 1602 CLCD)를 직접 제어해 동작을 검증했습니다.

## 구성

```
rtl/        커스텀 AXI4-Lite I2C IP (Verilog)
bd/         Vivado Block Design 소스 (design_1.bd, IP 커스터마이징 .xci)
constrs/    보드 제약 파일 (Basys-3)
sw/         MicroBlaze bare-metal C 드라이버/애플리케이션
docs/       발표자료, 완료보고서, AXI 템플릿 분석 문서, 동작 영상
```

### rtl/ — 커스텀 AXI4-Lite I2C IP

| 파일 | 설명 |
|---|---|
| `I2C_v1_0_S00_AXI.v` | Xilinx AXI4-Lite 슬레이브 템플릿에 I2C 제어 레지스터를 추가한 래퍼 |
| `I2C_v1_0.v` | I2C 프로토콜 엔진 (start/stop/read/write 커맨드 처리, ack 처리) |

**레지스터 맵** (`I2C_v1_0_S00_AXI.v` 기준, offset은 워드 단위)

| 오프셋 | 레지스터 | 필드 |
|---|---|---|
| `0x0` | CR (제어) | `[7:0]` address, `[8]` cmd_start, `[9]` cmd_stop, `[10]` cmd_read, `[11]` cmd_write, `[12]` ack_in |
| `0x4` | SR (상태, RO) | `[0]` ack_out, `[1]` busy, `[2]` done |
| `0x8` | DR (데이터, TX) | `[7:0]` tx_data |
| `0xC` | DR (데이터, RX, RO) | `[7:0]` rx_data |

### bd/ — Block Design

`design_1.bd`는 MicroBlaze + LMB(명령/데이터 로컬 메모리 버스) + AXI Interconnect + 커스텀 I2C IP + `axi_uartlite` + clocking/reset IP로 구성된 SoC입니다. `ip/`에는 각 IP의 Vivado 커스터마이징 설정(`.xci`)이 들어 있습니다.

### sw/ — bare-metal C 드라이버

Xilinx SDK(Vitis) 스타일의 계층 구조입니다.

```
sw/inc, sw/src
├── Driver/   GPIO, I2C, SPI, TIM, UART — 레지스터 레벨 드라이버
├── App/      BUTTON(디바운스), CLCD1602(I2C LCD 문자 출력)
├── Common/   Interrupt 설정
└── main.c    각 페리페럴을 순서대로 초기화하며 CLCD에 성공 메시지 출력, SPI로 광센서 값 읽어 표시
```

`i2c.c`는 `CR`에 `EN|START|STOP|READ|WRITE|ACK` 비트를 조합해 쓰고 `SR.DONE`을 폴링하는 방식으로 IP를 제어하며, `clcd1602.c`는 이 I2C 드라이버 위에서 PCF8574 I2C 백팩을 4비트 모드로 구동해 1602 LCD에 문자를 출력합니다.

## 동작 흐름 (main.c)

1. I2C 초기화 → LCD에 `"I2C AXI4-Lite Success!!"` 출력
2. UART 초기화 → LCD/UART에 성공 메시지
3. FND(7-세그먼트) 초기화 → 점멸 테스트
4. GPIO(스위치/LED/버튼) 초기화 → LED 토글 테스트
5. Timer(1ms, 5Hz) 인터럽트 시작
6. SPI로 광센서 값 1회 읽어 UART 출력
7. 메인 루프에서 광센서 값 갱신 → LCD/UART 출력, FND 카운터 증가, 버튼 입력 시 LED 토글

## 문서

- [발표자료](docs/발표자료.pptx)
- [완료보고서](docs/완료보고서.docx)
- [Xilinx AXI Template slave 모듈 분석](docs/Xilinx_AXI_Template_slave_모듈_분석.docx) — AXI4-Lite 슬레이브 템플릿 코드 분석
- [AXI Lite 시뮬레이션 파형](docs/AXI_LITE_SIMUL.jpg)
- [동작 영상](docs/videos/동작영상.mp4)
