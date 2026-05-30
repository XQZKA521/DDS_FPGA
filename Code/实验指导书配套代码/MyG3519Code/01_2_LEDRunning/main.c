/*
 * Copyright (c) 2021, Texas Instruments Incorporated
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions
 * are met:
 *
 * *  Redistributions of source code must retain the above copyright
 *    notice, this list of conditions and the following disclaimer.
 *
 * *  Redistributions in binary form must reproduce the above copyright
 *    notice, this list of conditions and the following disclaimer in the
 *    documentation and/or other materials provided with the distribution.
 *
 * *  Neither the name of Texas Instruments Incorporated nor the names of
 *    its contributors may be used to endorse or promote products derived
 *    from this software without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
 * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO,
 * THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
 * PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR
 * CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
 * EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
 * PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS;
 * OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
 * WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR
 * OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE,
 * EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 */

#include "ti_msp_dl_config.h"


void delay_ms(uint32_t ms)
{
    delay_cycles(32000 * ms);
}


/*--- 1. 定义LED物理连接映射表 ---*/
typedef struct {
    GPIO_Regs *port;  // GPIO端口
    uint32_t pin;      // 引脚号
} LED_Mapping_t;

const LED_Mapping_t LED_Map[8] = {
    {LED_L1_PORT, LED_L1_PIN},  
    {LED_L2_PORT, LED_L2_PIN},  
    {LED_L3_PORT, LED_L3_PIN},  
    {LED_L4_PORT, LED_L4_PIN},  
    {LED_L5_PORT, LED_L5_PIN},  
    {LED_L6_PORT, LED_L6_PIN},  
    {LED_L7_PORT, LED_L7_PIN},  
    {LED_L8_PORT, LED_L8_PIN},  
};

/*--- 2. LED控制函数 ---*/
// 点亮单个LED
void LED_On(uint8_t led_index) {
    if(led_index < 8) {
        DL_GPIO_clearPins(LED_Map[led_index].port, LED_Map[led_index].pin);
    }
}

// 熄灭单个LED  
void LED_Off(uint8_t led_index) {
    if(led_index < 8) {
        DL_GPIO_setPins(LED_Map[led_index].port, LED_Map[led_index].pin);
    }
}

// 熄灭所有LED
void LED_AllOff(void) {
    for(int i = 0; i < 8; i++) {
        DL_GPIO_setPins(LED_Map[i].port, LED_Map[i].pin);
    }
}



int main(void)
{
	
    SYSCFG_DL_init();
    LED_AllOff();       // 初始熄灭所有LED
    while (1) {
        // 正向流水：LED1→LED8
        for(int i = 0; i < 8; i++) {
            LED_On(i);           // 点亮当前LED
            delay_ms(100);       // 延时
            LED_Off(i);          // 熄灭当前LED
        }
    }
}
