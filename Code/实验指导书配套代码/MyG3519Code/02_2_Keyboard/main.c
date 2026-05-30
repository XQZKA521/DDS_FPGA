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



char get_keyboard_value(void)
{
    int h_arr[4] = {Keyboard_H1_PIN, Keyboard_H2_PIN, Keyboard_H3_PIN, Keyboard_H4_PIN};
    int v_arr[4] = {Keyboard_V1_PIN, Keyboard_V2_PIN, Keyboard_V3_PIN, Keyboard_V4_PIN};
	char board[16]={'1','4','7','*','2','5','8','0','3','6','9','#','A','B','C','D'};

    int i = 0;
		int j = 0;
    int Keyboard_value = 0;
    for (i = 0; i < 4; i++)
    {
        DL_GPIO_clearPins((i>1) ? GPIOB:GPIOB, h_arr[i]);
        DL_GPIO_setPins(((i+1)%4>1) ? GPIOB:GPIOB, h_arr[(i + 1) % 4]);
        DL_GPIO_setPins(((i+2)%4>1) ? GPIOB:GPIOB, h_arr[(i + 2) % 4]);
        DL_GPIO_setPins(((i+3)%4>1) ? GPIOB:GPIOB, h_arr[(i + 3) % 4]);

        delay_cycles(5);

        for (j = 0; j < 4; j++)
        {
            if (DL_GPIO_readPins(Keyboard_PORT, v_arr[j]) == 0)
            {
                Keyboard_value = j * 4 + i + 1;
            }
        }

    }
	switch(Keyboard_value)
	{
//		case 1: set_led_buzzer(466,50,50);break;
//		case 2: set_led_buzzer(630,50,50);break;
//		case 3: set_led_buzzer(880,50,50);break;
//		case 5: set_led_buzzer(523,50,50);break;
//		case 6: set_led_buzzer(698,50,50);break;
//		case 9: set_led_buzzer(587,50,50);break;
//		case 10: set_led_buzzer(784,50,50);break;
//		default ://set_led_buzzer(400,50,0);
	}
    return board[Keyboard_value-1]; 
}



int main(void)
{
    SYSCFG_DL_init();

    while (1) {
		

    }
}
