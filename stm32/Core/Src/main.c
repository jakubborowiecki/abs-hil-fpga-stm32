/* USER CODE BEGIN Header */
/**
  ******************************************************************************
  * @file           : main.c
  * @brief          : Main program body
  ******************************************************************************
  * @attention
  *
  * Copyright (c) 2026 STMicroelectronics.
  * All rights reserved.
  *
  * This software is licensed under terms that can be found in the LICENSE file
  * in the root directory of this software component.
  * If no LICENSE file comes with this software, it is provided AS-IS.
  *
  ******************************************************************************
  */
/* USER CODE END Header */
/* Includes ------------------------------------------------------------------*/
#include "main.h"
#include "usart.h"
#include "spi.h"
#include "tim.h"
#include "gpio.h"

/* Private includes ----------------------------------------------------------*/
/* USER CODE BEGIN Includes */
#include <stdio.h>
#include <string.h>
#include <math.h>
#include "solo_reg_hil.h"
#include "tim.h"                                    // TIM2: tick 1024 Hz (krok regulatora = 2^-10 s)
/* USER CODE END Includes */

/* Private typedef -----------------------------------------------------------*/
/* USER CODE BEGIN PTD */

/* USER CODE END PTD */

/* Private define ------------------------------------------------------------*/
/* USER CODE BEGIN PD */

/* USER CODE END PD */

/* Private macro -------------------------------------------------------------*/
/* USER CODE BEGIN PM */

/* USER CODE END PM */

/* Private variables ---------------------------------------------------------*/

/* USER CODE BEGIN PV */
static uint8_t  tx[16];
static uint8_t  rx[16];
static uint8_t  seq = 0;
static uint32_t ok = 0, bad = 0;					// liczniki odebranych porpawnych i blednch ramek
static float    tb_f_cmd = 0.0f;					// moment obrotwy do wyslania w nastepnej transmisji
static float    tb_r_cmd = 0.0f;
static uint8_t  running = 0;                        // 1 = regulator pracuje
static float    v_prev = 0.0f;                      // poprzednia poprawnie odebrana predkosc (wykrywanie restartu obiektu)
static volatile uint32_t tick_cnt = 0;              // licznik tickow TIM2 (zwiekszany w przerwaniu co 2^-10 s)
static uint32_t last_cnt = 0;                       // ostatnio obsluzony tick
static uint32_t overrun = 0;                        // ile razy petla nie zdazyla w jednym okresie (pominiety tick)
static uint32_t t_log = 0;
static char     logbuf[200];						// tresc loga
#define REC_MAX 25000                               // dlugosc nagrania [krokow, po 2^-10 s] po starcie regulatora
static uint8_t  binbuf[24];                         // rekord binarny: C3 3C | nr kroku (mod 256) | 12 B payload MISO | tb_f | tb_r (float LE) | crc8
static uint16_t rec_n = REC_MAX;                    // ile rekordow wyslano od restartu (REC_MAX = nagrywanie wylaczone)
static uint32_t st_max = 0, lp_max = 0, cnt = 0;    // czasy w cyklach procesora: maksimum i liczba pomiarow
static uint64_t st_sum = 0, lp_sum = 0;             // sumy do sredniej (step i cala iteracja)
static uint32_t t_step = 0;
/* USER CODE END PV */

/* Private function prototypes -----------------------------------------------*/
void SystemClock_Config(void);
/* USER CODE BEGIN PFP */

/* USER CODE END PFP */

/* Private user code ---------------------------------------------------------*/
/* USER CODE BEGIN 0 */
static uint8_t crc8(const uint8_t *d, int n)
{
    uint8_t c = 0;
    while (n--) {
        c ^= *d++;
        for (int k = 0; k < 8; k++)
            c = (c & 0x80) ? (uint8_t)((c << 1) ^ 0x07) : (uint8_t)(c << 1);
    }
    return c;
}
//jeśli najstarszy bit c to 1 (c & 0x80), przesuwa c o jeden bit w lewo i robi XOR z 0x07,
//jeśli to 0, tylko przesuwa w lewo.

static uint16_t be16(const uint8_t *p) { return (uint16_t)(((uint16_t)p[0] << 8) | p[1]); }

// TB [N*m] -> ufix16_En3 (x8), obciete do 0 ... 8191,875

static uint16_t tb_to_raw(float tb)
{
    if (!(tb > 0.0f)) return 0;                     // tez NaN -> 0
    if (tb > 8191.875f) tb = 8191.875f;
    return (uint16_t)(tb * 8.0f + 0.5f);
}


/* USER CODE END 0 */

/**
  * @brief  The application entry point.
  * @retval int
  */
int main(void)
{

  /* USER CODE BEGIN 1 */

  /* USER CODE END 1 */

  /* MCU Configuration--------------------------------------------------------*/

  /* Reset of all peripherals, Initializes the Flash interface and the Systick. */
  HAL_Init();

  /* USER CODE BEGIN Init */

  /* USER CODE END Init */

  /* Configure the system clock */
  SystemClock_Config();

  /* USER CODE BEGIN SysInit */
  /* USER CODE END SysInit */

  /* Initialize all configured peripherals */
  MX_GPIO_Init();
  MX_LPUART1_UART_Init();
  MX_SPI1_Init();
  MX_TIM2_Init();
  /* USER CODE BEGIN 2 */
  HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, GPIO_PIN_SET);   // CS na start wysoki (CubeMX ustawil niski)
  solo_reg_hil_initialize();                             // stan poczatkowy regulatora
  last_cnt = tick_cnt;
  HAL_TIM_Base_Start_IT(&htim2);                         // od teraz tick co 2^-10 s (976,5625 us)
  /* USER CODE END 2 */

  /* Infinite loop */
  /* USER CODE BEGIN WHILE */
  CoreDebug->DEMCR |= CoreDebug_DEMCR_TRCENA_Msk;        // licznik cykli DWT do pomiaru czasu
  DWT->CYCCNT = 0;
  DWT->CTRL |= DWT_CTRL_CYCCNTENA_Msk;
  while (1)
  {
    /* USER CODE END WHILE */

    /* USER CODE BEGIN 3 */
    uint32_t k = tick_cnt;                          // numer ticku TIM2 (jeden krok petli na tick, 1024 Hz)
    if (k == last_cnt) continue;
    uint32_t t_loop = DWT->CYCCNT;                  // poczatek iteracji
    if (k - last_cnt > 1) overrun++;                // pominiety tick = petla nie zmiescila sie w 976 us
    last_cnt = k;
    uint32_t now = HAL_GetTick();                   // ms, tylko do rzadkiego logu tekstowego

    // 1) ramka MOSI: moment policzony w poprzednim kroku
    uint16_t rf = tb_to_raw(tb_f_cmd);				//zamiana momentu z liczby na dane do wyslania
    uint16_t rr = tb_to_raw(tb_r_cmd);
    memset(tx, 0, sizeof tx);
    tx[0] = 0xA5;
    tx[1] = seq++; 		// numer sekwencji ramki (0-255): pozwala odbiorcy wykryc zgubione lub powtorzone ramki
    tx[2] = (uint8_t)(rf >> 8);
    tx[3] = (uint8_t)(rf & 0xFF);
    tx[4] = (uint8_t)(rr >> 8);
    tx[5] = (uint8_t)(rr & 0xFF);
    tx[6] = crc8(tx, 6);

    HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, GPIO_PIN_RESET);          // CS niski
    for (volatile int i = 0; i < 200; i++) { }                      // ok. 1-2 us: FPGA ma zlapac CS
    HAL_SPI_TransmitReceive(&hspi1, tx, rx, 16, 10);
    for (volatile int i = 0; i < 200; i++) { }
    HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, GPIO_PIN_SET);            // CS wysoki

    // 2) odbior: poprawna ramka -> nowe wejscia regulatora
    if (rx[0] == 0x5A && rx[14] == crc8(rx, 14)) {
        ok++;
        solo_reg_hil_U.car_acceleration = (float)(int16_t)be16(&rx[2])  * (1.0f / 2048.0f);
        solo_reg_hil_U.car_velocity     = (float)be16(&rx[4])           * (1.0f / 1024.0f);
        solo_reg_hil_U.w_f              = (float)be16(&rx[6])           * (1.0f / 256.0f);
        solo_reg_hil_U.mu_f             = (float)(int16_t)be16(&rx[8])  * (1.0f / 16384.0f);
        solo_reg_hil_U.w_r              = (float)be16(&rx[10])          * (1.0f / 256.0f);
        solo_reg_hil_U.mu_r             = (float)(int16_t)be16(&rx[12]) * (1.0f / 16384.0f);

        // restart regulatora, gdy obiekt wystartowal od nowa (predkosc skoczyla z malej do ok. 40 m/s)
        if (solo_reg_hil_U.car_velocity > 39.0f && v_prev < 30.0f) {
            // solo_reg_hil_initialize() jest puste (stan zerowany tylko przy starcie programu), wiec zerujemy stan recznie:
            // maszyna stanow (faza L1/L2/L3/Control, licznik 410 krokow), mu_1, mu_2, stan filtra i lambda_d
            memset(&solo_reg_hil_DW, 0, sizeof solo_reg_hil_DW);
            memset(&solo_reg_hil_B, 0, sizeof solo_reg_hil_B);
            solo_reg_hil_initialize();
            running = 1;
            rec_n = 0;                              // start nagrania
        }
        v_prev = solo_reg_hil_U.car_velocity;
    } else { // naglowek lub suma crc8 sie nie zgadzala
        bad++;                                      // wejscia zostaja z poprzedniego kroku
    }

    // 3) krok regulatora (tylko po starcie) i zapamietanie momentu do nastepnej transakcji
    if (running) {
        t_step = DWT->CYCCNT;
        solo_reg_hil_step();
        t_step = DWT->CYCCNT - t_step;              // czas samego step [cykle]
        tb_f_cmd = solo_reg_hil_Y.tb_f;
        tb_r_cmd = solo_reg_hil_Y.tb_r;
    } else {
        tb_f_cmd = 0.0f;
        tb_r_cmd = 0.0f;
    }

    // nagranie: przez REC_MAX krokow po starcie regulatora wysylamy co krok rekord binarny (wejscia + TB po kroku regulatora)
    if (running && rec_n < REC_MAX && solo_reg_hil_U.car_velocity > 0.05f) {
        if (hlpuart1.gState == HAL_UART_STATE_READY) {
            binbuf[0] = 0xC3;
            binbuf[1] = 0x3C;
            binbuf[2] = rx[1];                      // licznik probek obiektu z FPGA (mod 256, ok. +8 na krok): czas = suma przyrostow / 8192 s
            if (rx[0] == 0x5A) memcpy(&binbuf[3], &rx[2], 12); else memset(&binbuf[3], 0, 12);
            memcpy(&binbuf[15], &solo_reg_hil_Y.tb_f, 4);
            memcpy(&binbuf[19], &solo_reg_hil_Y.tb_r, 4);
            binbuf[23] = crc8(binbuf, 23);
            HAL_UART_Transmit_IT(&hlpuart1, binbuf, 24);
            rec_n++;
        }
    }
    // log tekstowy co 500 ms: nieblokujacy, na przerwaniu LPUART1 (HAL_UART_Transmit_IT), tylko poza nagraniem
    else if (now - t_log >= 500 && hlpuart1.gState == HAL_UART_STATE_READY) { //sprawdzenie stanu zeby nie zapelnic bufora uarta
        t_log = now;
        unsigned v100 = (unsigned)(solo_reg_hil_U.car_velocity * 100.0f);
        uint32_t mhz = SystemCoreClock / 1000000U;  // cykle -> mikrosekundy
        uint32_t c = cnt ? cnt : 1;
        int n = snprintf(logbuf, sizeof logbuf,
                         "ok=%lu bad=%lu ovr=%lu run=%u v=%u.%02u tbf=%u tbr=%u "
                         "step_avg=%lu step_max=%lu loop_avg=%lu loop_max=%lu [us]\r\n",
                         (unsigned long)ok, (unsigned long)bad, (unsigned long)overrun, (unsigned)running,
                         v100 / 100, v100 % 100,
                         (unsigned)tb_f_cmd, (unsigned)tb_r_cmd,
                         (unsigned long)(st_sum / c / mhz), (unsigned long)(st_max / mhz),
                         (unsigned long)(lp_sum / c / mhz), (unsigned long)(lp_max / mhz));
        if (n > 0 && n < (int)sizeof logbuf) HAL_UART_Transmit_IT(&hlpuart1, (uint8_t *)logbuf, (uint16_t)n);
    }

    // 4) statystyki czasu (tylko w czasie hamowania)
    if (running && solo_reg_hil_U.car_velocity > 1.5f) {
        uint32_t t_all = DWT->CYCCNT - t_loop;
        if (t_step > st_max) st_max = t_step;
        if (t_all  > lp_max) lp_max = t_all;
        st_sum += t_step;  lp_sum += t_all;  cnt++;
    }
  }
  /* USER CODE END 3 */
}

/**
  * @brief System Clock Configuration
  * @retval None
  */
void SystemClock_Config(void)
{
  RCC_OscInitTypeDef RCC_OscInitStruct = {0};
  RCC_ClkInitTypeDef RCC_ClkInitStruct = {0};

  /** Configure the main internal regulator output voltage
  */
  HAL_PWREx_ControlVoltageScaling(PWR_REGULATOR_VOLTAGE_SCALE1_BOOST);

  /** Initializes the RCC Oscillators according to the specified parameters
  * in the RCC_OscInitTypeDef structure.
  */
  RCC_OscInitStruct.OscillatorType = RCC_OSCILLATORTYPE_HSI;
  RCC_OscInitStruct.HSIState = RCC_HSI_ON;
  RCC_OscInitStruct.HSICalibrationValue = RCC_HSICALIBRATION_DEFAULT;
  RCC_OscInitStruct.PLL.PLLState = RCC_PLL_ON;
  RCC_OscInitStruct.PLL.PLLSource = RCC_PLLSOURCE_HSI;
  RCC_OscInitStruct.PLL.PLLM = RCC_PLLM_DIV4;
  RCC_OscInitStruct.PLL.PLLN = 85;
  RCC_OscInitStruct.PLL.PLLP = RCC_PLLP_DIV2;
  RCC_OscInitStruct.PLL.PLLQ = RCC_PLLQ_DIV2;
  RCC_OscInitStruct.PLL.PLLR = RCC_PLLR_DIV2;
  if (HAL_RCC_OscConfig(&RCC_OscInitStruct) != HAL_OK)
  {
    Error_Handler();
  }

  /** Initializes the CPU, AHB and APB buses clocks
  */
  RCC_ClkInitStruct.ClockType = RCC_CLOCKTYPE_HCLK|RCC_CLOCKTYPE_SYSCLK
                              |RCC_CLOCKTYPE_PCLK1|RCC_CLOCKTYPE_PCLK2;
  RCC_ClkInitStruct.SYSCLKSource = RCC_SYSCLKSOURCE_PLLCLK;
  RCC_ClkInitStruct.AHBCLKDivider = RCC_SYSCLK_DIV1;
  RCC_ClkInitStruct.APB1CLKDivider = RCC_HCLK_DIV1;
  RCC_ClkInitStruct.APB2CLKDivider = RCC_HCLK_DIV1;

  if (HAL_RCC_ClockConfig(&RCC_ClkInitStruct, FLASH_LATENCY_4) != HAL_OK)
  {
    Error_Handler();
  }
}

/* USER CODE BEGIN 4 */
// przerwanie TIM2 co 2^-10 s: tylko zwieksza licznik, cala praca (SPI, regulator, log) jest w petli main
void HAL_TIM_PeriodElapsedCallback(TIM_HandleTypeDef *htim)
{
    if (htim->Instance == TIM2) tick_cnt++;
}
/* USER CODE END 4 */

/**
  * @brief  This function is executed in case of error occurrence.
  * @retval None
  */
void Error_Handler(void)
{
  /* USER CODE BEGIN Error_Handler_Debug */
  /* User can add his own implementation to report the HAL error return state */
  __disable_irq();
  while (1)
  {
  }
  /* USER CODE END Error_Handler_Debug */
}
#ifdef USE_FULL_ASSERT
/**
  * @brief  Reports the name of the source file and the source line number
  *         where the assert_param error has occurred.
  * @param  file: pointer to the source file name
  * @param  line: assert_param error line source number
  * @retval None
  */
void assert_failed(uint8_t *file, uint32_t line)
{
  /* USER CODE BEGIN 6 */
  /* User can add his own implementation to report the file name and line number,
     ex: printf("Wrong parameters value: file %s on line %d\r\n", file, line) */
  /* USER CODE END 6 */
}
#endif /* USE_FULL_ASSERT */
