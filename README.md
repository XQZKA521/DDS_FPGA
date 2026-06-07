# FPGA DDS Signal Generator

基于 Cyclone IV FPGA 的 DDS 信号发生器，支持 CW、AM、FM、ASK、PSK 输出模式，通过 UART 串口实时控制参数。ASK/PSK 使用固定 100 kHz 载波和 10 kbps PRBS 二进制基带序列。

## Hardware

| Item | Model |
|------|-------|
| FPGA | Intel Cyclone IV E EP4CE6F17C8 |
| DAC | DAC904, 14-bit |
| System clock | 50 MHz |

## Features

- CW：正弦波输出，默认 2000 Hz，可由 MCU 设置频率。
- AM：载波频率、调制频率、调制深度可设置。
- FM：载波频率、调制频率、频偏可设置。
- ASK：固定 100 kHz 载波，10 kbps PRBS 基带，码元 1 输出载波，码元 0 输出 DAC 中点。
- PSK：固定 100 kHz 载波，10 kbps PRBS 基带，码元 0/1 相位相差 180 度。
- 全局输出幅度：通过寄存器 `0x08` 设置，所有模式最终输出都以 DAC 中点为中心缩放。
- `baseband_out`：输出当前 PRBS 基带码元，便于示波器或逻辑分析仪观察；当前未在 `DDS.qsf` 中绑定物理管脚。

## UART Protocol

Frame format:

```text
[data_hi] [data_lo] [addr] [0xFF] [0xFF] [0xFF]
```

Baud rate: `921600`, 8N1.

| Address | Register | Description |
|---------|----------|-------------|
| `0x01` | `dds_fre_c[15:0]` | Carrier frequency low 16 bits |
| `0x02` | `dds_fre_c[31:16]` | Carrier frequency high 16 bits |
| `0x03` | `dds_mod_type[2:0]` | `0`=CW, `1`=AM, `2`=FM, `3`=ASK, `4`=PSK |
| `0x04` | `dds_am_depth[15:0]` | AM depth, `0` to `32768` means 0% to 100% |
| `0x05` | `dds_fre_m[15:0]` | Modulation frequency low 16 bits |
| `0x06` | `dds_fre_m[31:16]` | Modulation frequency high 16 bits |
| `0x07` | `dds_fm_dev_hz[15:0]` | FM deviation in Hz, limited to 10000 Hz |
| `0x08` | `dds_output_amp[15:0]` | Global output amplitude, `0` to `32768` means 0% to 100% |

## Modules

| File | Description |
|------|-------------|
| `DDS.v` | Top module: UART frame decode, control registers, DAC and baseband outputs |
| `DDS_Modulation.v` | DDS modulation core for CW/AM/FM/ASK/PSK |
| `UartFrameRX.v` | 6-byte UART frame parser |
| `UartByteRX.v` | UART byte receiver |
| `rom_sin.v` | 4096 x 16-bit sine ROM |
| `Sin.mif` | Sine ROM initialization data |

## Pin Notes

Existing assigned pins:

| Signal | FPGA pin | Description |
|--------|----------|-------------|
| `clk_50M` | `PIN_E1` | 50 MHz clock |
| `rst_n` | `PIN_J14` | Active-low reset |
| `RX` | `PIN_B16` | UART RX |
| `dac904_clk` | `PIN_C6` | DAC clock |
| `dac904_data[13:0]` | see `DDS.qsf` | DAC data bus |

`baseband_out` is intentionally left without a location assignment. Bind it manually in Quartus when the target observation pin is chosen.

## Build

1. Open `DDS.qpf` in Quartus Prime 18.1 Standard Edition.
2. Start compilation.
3. Download the generated SOF through USB-Blaster.
4. Use the MCU firmware or a UART tool to send control frames.
