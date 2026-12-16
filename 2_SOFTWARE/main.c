#include <stdio.h>
#include "xparameters.h"
#include "xil_io.h"
#include "xuartps_hw.h"
#include "sleep.h"

#ifndef XPAR_AXI_DAC_CTRL_0_S00_AXI_BASEADDR
#define XPAR_AXI_DAC_CTRL_0_S00_AXI_BASEADDR 0x43C00000U
#endif

#ifndef XPAR_AXI_ADC_CTRL_0_S00_AXI_BASEADDR
#define XPAR_AXI_ADC_CTRL_0_S00_AXI_BASEADDR 0x43C10000U
#endif

#ifndef XPAR_AXI_DSP_PROC_0_S00_AXI_BASEADDR
#define XPAR_AXI_DSP_PROC_0_S00_AXI_BASEADDR 0x43C20000U
#endif

#ifndef STDIN_BASEADDRESS
#define STDIN_BASEADDRESS 0xE0001000U
#endif

#define DAC_BASE_ADDR   XPAR_AXI_DAC_CTRL_0_S00_AXI_BASEADDR
#define ADC_BASE_ADDR   XPAR_AXI_ADC_CTRL_0_S00_AXI_BASEADDR
#define DSP_BASE_ADDR   XPAR_AXI_DSP_PROC_0_S00_AXI_BASEADDR

// Registros DAC
#define REG_WR_ENA      (DAC_BASE_ADDR + 0x00)
#define REG_DATA_IN     (DAC_BASE_ADDR + 0x04)
#define REG_ADDR_WR     (DAC_BASE_ADDR + 0x08)
#define REG_AXI_START   (DAC_BASE_ADDR + 0x0C)

// Registros ADC
#define ADC_CTRL        (ADC_BASE_ADDR + 0x00)
#define ADC_DATA        (ADC_BASE_ADDR + 0x04)
#define ADC_STATUS      (ADC_BASE_ADDR + 0x08)

// Registros DSP
#define DSP_CTRL        (DSP_BASE_ADDR + 0x00)
#define DSP_MAV         (DSP_BASE_ADDR + 0x04)
#define DSP_FREQ_HZ     (DSP_BASE_ADDR + 0x08)
#define DSP_STATUS      (DSP_BASE_ADDR + 0x0C)

#define RAM_DEPTH       16384
#define NUM_MUESTRAS    256

static const u16 sine_lut64[64] = {
    2048, 2248, 2447, 2642, 2831, 3013, 3185, 3346,
    3495, 3630, 3750, 3853, 3939, 4007, 4056, 4085,
    4095, 4085, 4056, 4007, 3939, 3853, 3750, 3630,
    3495, 3346, 3185, 3013, 2831, 2642, 2447, 2248,
    2048, 1847, 1648, 1453, 1264, 1082,  910,  749,
     600,  465,  345,  242,  156,   88,   39,   10,
       0,   10,   39,   88,  156,  242,  345,  465,
     600,  749,  910, 1082, 1264, 1453, 1648, 1847
};

static const u32 tabla_ciclos[4] = { 8, 16, 32, 64 };
static u16 muestras[NUM_MUESTRAS];

void cargar_onda_ram(u8 onda, u8 amp_level, u8 freq_idx) {
    if (amp_level < 1) amp_level = 1;
    if (amp_level > 16) amp_level = 16;
    if (freq_idx > 3) freq_idx = 3;

    u32 ciclos = tabla_ciclos[freq_idx];
    int amp_peak = (2047 * (int)amp_level) / 16;

    for (u32 addr = 0; addr < RAM_DEPTH; addr++) {
        u32 phase = ((addr * ciclos * 512U) / RAM_DEPTH) & 0x1FFU;
        int delta = 0;

        if (onda == 0) {
            u32 idx  = (phase >> 3) & 0x3F;
            u32 frac = phase & 0x07;
            int y0   = (int)sine_lut64[idx];
            int y1   = (int)sine_lut64[(idx + 1U) & 0x3F];
            int raw  = y0 + (((y1 - y0) * (int)frac) >> 3);
            delta    = ((raw - 2048) * amp_peak) / 2047;
        } else if (onda == 1) {
            delta = (phase < 256U) ? amp_peak : -amp_peak;
        } else if (onda == 2) {
            if (phase < 256U) {
                delta = -amp_peak + (((int)phase * 2 * amp_peak) / 256);
            } else {
                delta = amp_peak - (((int)(phase - 256U) * 2 * amp_peak) / 256);
            }
        } else {
            delta = -amp_peak + (((int)phase * 2 * amp_peak) / 512);
        }

        int val = 2048 + delta;
        if (val < 0) val = 0;
        if (val > 4095) val = 4095;

        Xil_Out32(REG_ADDR_WR, addr);
        Xil_Out32(REG_DATA_IN, (u32)val & 0x0FFF);
        Xil_Out32(REG_WR_ENA, 1);
        Xil_Out32(REG_WR_ENA, 0);
    }

    Xil_Out32(DSP_CTRL, 0x02);
    usleep(10);
    Xil_Out32(DSP_CTRL, 0x01);
    usleep(15000);
}

int main(void) {
    u8 onda = 0;
    u8 amp_level = 16;
    u8 freq_idx = 2;
    u8 auto_demo = 0;
    u32 tick_demo = 0;

    cargar_onda_ram(onda, amp_level, freq_idx);

    Xil_Out32(REG_AXI_START, 1);
    usleep(10);
    Xil_Out32(REG_AXI_START, 0);

    Xil_Out32(ADC_CTRL, 0x03);
    Xil_Out32(ADC_CTRL, 0x02);

    while (1) {
        u8 actualizar = 0;

        while (XUartPs_IsReceiveData(STDIN_BASEADDRESS)) {
            char cmd = (char)XUartPs_ReadReg(STDIN_BASEADDRESS, XUARTPS_FIFO_OFFSET);

            if (cmd >= '1' && cmd <= '4') {
                onda = (u8)(cmd - '1');
                auto_demo = 0;
                actualizar = 1;
            } else if (cmd >= 'A' && cmd <= 'P') {
                amp_level = (u8)((cmd - 'A') + 1);
                auto_demo = 0;
                actualizar = 1;
            } else if (cmd == 'q' || cmd == 'w' || cmd == 'e' || cmd == 'r') {
                if (cmd == 'q') freq_idx = 0;
                else if (cmd == 'w') freq_idx = 1;
                else if (cmd == 'e') freq_idx = 2;
                else freq_idx = 3;
                auto_demo = 0;
                actualizar = 1;
            } else if (cmd == '+') {
                if (amp_level < 16) amp_level++;
                auto_demo = 0;
                actualizar = 1;
            } else if (cmd == '-') {
                if (amp_level > 1) amp_level--;
                auto_demo = 0;
                actualizar = 1;
            } else if (cmd == 'f' || cmd == 'F') {
                freq_idx = (u8)((freq_idx + 1) & 0x03);
                auto_demo = 0;
                actualizar = 1;
            } else if (cmd == 'd' || cmd == 'D') {
                auto_demo = (u8)(!auto_demo);
                tick_demo = 0;
            }
        }

        if (auto_demo) {
            tick_demo++;
            if (tick_demo >= 16) {
                tick_demo = 0;
                onda = (u8)((onda + 1) & 0x03);
                if (onda == 0) {
                    freq_idx = (u8)((freq_idx + 1) & 0x03);
                    amp_level = (amp_level > 4) ? (u8)(amp_level - 4) : 16;
                }
                actualizar = 1;
            }
        }

        if (actualizar) {
            cargar_onda_ram(onda, amp_level, freq_idx);
        }

        u32 csum = 0;
        for (int i = 0; i < NUM_MUESTRAS; i++) {
            while ((Xil_In32(ADC_STATUS) & 0x01) == 0) {
            }
            u16 val = (u16)(Xil_In32(ADC_DATA) & 0x0FFF);
            muestras[i] = val;
            csum ^= (u32)val;
        }

        u32 mav_cnt    = Xil_In32(DSP_MAV) & 0x0FFF;
        u32 freq_hz    = Xil_In32(DSP_FREQ_HZ);
        u32 status_reg = Xil_In32(DSP_STATUS);
        u32 period_smp = (status_reg >> 16) & 0xFFFF;
        u32 valid_bits = status_reg & 0x03;

        csum ^= mav_cnt ^ freq_hz ^ period_smp ^ (u32)onda ^ (u32)amp_level ^ (u32)freq_idx;

        // Trama estructurada de 256 muestras con Checksum XOR
        printf("FRAME256\r\n");
        for (int i = 0; i < NUM_MUESTRAS; i++) {
            printf("%u\r\n", muestras[i]);
        }
        printf("DSP,%lu,%lu,%lu,%lu,%u,%u,%u,%u,%lu\r\n",
               mav_cnt, freq_hz, period_smp, valid_bits,
               onda, amp_level, freq_idx, auto_demo, csum);

        usleep(90000);
    }

    return 0;
}
