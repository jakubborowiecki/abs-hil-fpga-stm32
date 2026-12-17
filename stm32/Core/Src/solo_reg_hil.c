/*
 * Academic License - for use in teaching, academic research, and meeting
 * course requirements at degree granting institutions only.  Not for
 * government, commercial, or other organizational use.
 *
 * File: solo_reg_hil.c
 *
 * Code generated for Simulink model 'solo_reg_hil'.
 *
 * Model version                  : 1.19
 * Simulink Coder version         : 25.2 (R2025b) 28-Jul-2025
 * C/C++ source code generated on : Sun Nov 15 14:50:59 2026
 *
 * Target selection: ert.tlc
 * Embedded hardware selection: ARM Compatible->ARM Cortex-M
 * Code generation objectives: Unspecified
 * Validation result: Not run
 */

#include "solo_reg_hil.h"
#include "rtwtypes.h"
#include "solo_reg_hil_private.h"
#include <math.h>
#include "rt_nonfinite.h"

/* Named constants for Chart: '<S1>/Chart' */
#define solo_reg_hil_IN_Control        ((uint8_T)1U)
#define solo_reg_hil_IN_L1_measure     ((uint8_T)2U)
#define solo_reg_hil_IN_L2_measure     ((uint8_T)3U)
#define solo_reg_hil_IN_L3_measure     ((uint8_T)4U)
#define solo_reg_hil_lambda1           (0.6F)
#define solo_reg_hil_lambda2           (0.5F)
#define solo_reg_hil_lambda3           (0.1F)

/* Block signals (default storage) */
B_solo_reg_hil_T solo_reg_hil_B;

/* Block states (default storage) */
DW_solo_reg_hil_T solo_reg_hil_DW;

/* External inputs (root inport signals with default storage) */
ExtU_solo_reg_hil_T solo_reg_hil_U;

/* External outputs (root outports fed by signals with default storage) */
ExtY_solo_reg_hil_T solo_reg_hil_Y;

/* Real-time model */
static RT_MODEL_solo_reg_hil_T solo_reg_hil_M_;
RT_MODEL_solo_reg_hil_T *const solo_reg_hil_M = &solo_reg_hil_M_;

/*
 * Output and update for atomic system:
 *    '<S1>/MATLAB Function'
 *    '<S1>/MATLAB Function1'
 */
void solo_reg_hil_MATLABFunction(real32_T rtu_S, real32_T rtu_phi, real32_T
  *rty_y)
{
  if (fabsf(rtu_S) > rtu_phi) {
    *rty_y = rtu_S;
    if (rtIsNaNF(*rty_y)) {
      *rty_y = (rtNaNF);
    } else if (*rty_y < 0.0F) {
      *rty_y = -1.0F;
    } else {
      *rty_y = (real32_T)(*rty_y > 0.0F);
    }
  } else {
    *rty_y = rtu_S / rtu_phi;
  }
}

/*
 * Output and update for atomic system:
 *    '<S1>/lambda_front'
 *    '<S1>/lambda_rear'
 */
void solo_reg_hil_lambda_front(real32_T rtu_v, real32_T rtu_w, real32_T rtu_r,
  real32_T *rty_lambda)
{
  *rty_lambda = 1.0F - rtu_w * rtu_r / rtu_v;
}

/* Model step function */
void solo_reg_hil_step(void)
{
  real32_T C1;
  real32_T C2;
  real32_T C3;
  real32_T rtb_v_safe;

  /* Saturate: '<S1>/Saturation' incorporates:
   *  Inport: '<Root>/car_velocity'
   */
  if (solo_reg_hil_U.car_velocity <= 0.5F) {
    rtb_v_safe = 0.5F;
  } else {
    rtb_v_safe = solo_reg_hil_U.car_velocity;
  }

  /* End of Saturate: '<S1>/Saturation' */

  /* MATLAB Function: '<S1>/lambda_front' incorporates:
   *  Constant: '<S1>/Constant'
   *  Inport: '<Root>/w_f'
   */
  solo_reg_hil_lambda_front(rtb_v_safe, solo_reg_hil_U.w_f, 0.326F,
    &solo_reg_hil_Y.tb_r);

  /* DiscreteTransferFcn: '<S1>/Discrete Transfer Fcn' */
  C2 = 0.0161443017F * solo_reg_hil_DW.DiscreteTransferFcn_states;

  /* Chart: '<S1>/Chart' incorporates:
   *  DiscreteTransferFcn: '<S1>/Discrete Transfer Fcn'
   */
  if (solo_reg_hil_DW.temporalCounter_i1 < 511) {
    solo_reg_hil_DW.temporalCounter_i1++;
  }

  if (solo_reg_hil_DW.is_active_c7_solo_reg_hil == 0) {
    solo_reg_hil_DW.is_active_c7_solo_reg_hil = 1U;
    solo_reg_hil_DW.temporalCounter_i1 = 0U;
    solo_reg_hil_DW.is_c7_solo_reg_hil = solo_reg_hil_IN_L1_measure;
    solo_reg_hil_B.lambda_d = solo_reg_hil_lambda1;
  } else {
    switch (solo_reg_hil_DW.is_c7_solo_reg_hil) {
     case solo_reg_hil_IN_Control:
      break;

     case solo_reg_hil_IN_L1_measure:
      if (solo_reg_hil_DW.temporalCounter_i1 >= 410) {
        solo_reg_hil_DW.temporalCounter_i1 = 0U;
        solo_reg_hil_DW.is_c7_solo_reg_hil = solo_reg_hil_IN_L2_measure;
        solo_reg_hil_DW.mu_1 = C2;
        solo_reg_hil_B.lambda_d = solo_reg_hil_lambda2;
      }
      break;

     case solo_reg_hil_IN_L2_measure:
      if (solo_reg_hil_DW.temporalCounter_i1 >= 410) {
        solo_reg_hil_DW.temporalCounter_i1 = 0U;
        solo_reg_hil_DW.is_c7_solo_reg_hil = solo_reg_hil_IN_L3_measure;
        solo_reg_hil_DW.mu_2 = C2;
        solo_reg_hil_B.lambda_d = solo_reg_hil_lambda3;
      }
      break;

     default:
      /* case IN_L3_measure: */
      if (solo_reg_hil_DW.temporalCounter_i1 >= 410) {
        solo_reg_hil_DW.is_c7_solo_reg_hil = solo_reg_hil_IN_Control;
        C1 = (solo_reg_hil_DW.mu_1 * solo_reg_hil_lambda2 - solo_reg_hil_DW.mu_2
              * solo_reg_hil_lambda1) / -0.100000024F;
        C3 = (solo_reg_hil_DW.mu_1 - solo_reg_hil_DW.mu_2) / -0.100000024F;
        C2 = logf(fmaxf(C1 / ((C1 - C2) - C3 * solo_reg_hil_lambda3), 0.0001F)) /
          solo_reg_hil_lambda3;
        solo_reg_hil_B.lambda_d = logf(fmaxf(C1 * C2 / C3, 0.0001F)) / C2;
      }
      break;
    }
  }

  /* End of Chart: '<S1>/Chart' */

  /* MATLAB Function: '<S1>/MATLAB Function' incorporates:
   *  Constant: '<S1>/Constant1'
   *  Sum: '<S1>/Add7'
   */
  solo_reg_hil_MATLABFunction(solo_reg_hil_Y.tb_r - solo_reg_hil_B.lambda_d,
    0.2F, &C2);

  /* Switch: '<S5>/Switch' incorporates:
   *  Inport: '<Root>/car_velocity'
   */
  if (solo_reg_hil_U.car_velocity > 1.5F) {
    /* Switch: '<S8>/Switch' incorporates:
     *  Constant: '<S5>/Constant11'
     *  Constant: '<S5>/Constant12'
     *  Constant: '<S5>/Constant13'
     *  Constant: '<S5>/Constant14'
     *  Constant: '<S5>/Constant15'
     *  Constant: '<S5>/Constant16'
     *  Constant: '<S5>/Constant17'
     *  Constant: '<S5>/Constant6'
     *  Inport: '<Root>/car_acceleration'
     *  Inport: '<Root>/mu_f'
     *  Inport: '<Root>/w_f'
     *  Product: '<S5>/Divide1'
     *  Product: '<S5>/Divide2'
     *  Product: '<S5>/Product11'
     *  Product: '<S5>/Product12'
     *  Product: '<S5>/Product13'
     *  Sum: '<S5>/Add10'
     *  Sum: '<S5>/Add9'
     */
    solo_reg_hil_Y.tb_r = ((solo_reg_hil_ConstB.Product10 - 341.857605F *
      solo_reg_hil_U.car_acceleration) * 0.326F * solo_reg_hil_U.mu_f -
      solo_reg_hil_U.car_acceleration / rtb_v_safe * solo_reg_hil_U.w_f * 2.0F *
      1.7F) - 3.4F * solo_reg_hil_U.car_velocity * 15.0F * C2 / 0.326F;
  } else {
    /* Switch: '<S8>/Switch' incorporates:
     *  Constant: '<S5>/Constant'
     *  Constant: '<S5>/Constant1'
     *  Constant: '<S5>/Constant2'
     *  Constant: '<S5>/Constant3'
     *  Constant: '<S5>/Constant4'
     *  Constant: '<S5>/Constant5'
     *  Inport: '<Root>/car_acceleration'
     *  Inport: '<Root>/mu_f'
     *  Inport: '<Root>/w_f'
     *  MATLAB Function: '<S5>/MATLAB Function'
     */
    solo_reg_hil_Y.tb_r = (solo_reg_hil_U.mu_f * 772.09491F * 0.326F * 9.8F -
      solo_reg_hil_U.mu_f * 341.857605F * 0.326F *
      solo_reg_hil_U.car_acceleration) + 2380.0F * solo_reg_hil_U.w_f;
  }

  /* End of Switch: '<S5>/Switch' */

  /* Saturate: '<S5>/Saturation3' */
  if (solo_reg_hil_Y.tb_r > 8000.0F) {
    /* Outport: '<Root>/tb_f' */
    solo_reg_hil_Y.tb_f = 8000.0F;
  } else if (solo_reg_hil_Y.tb_r < 0.0F) {
    /* Outport: '<Root>/tb_f' */
    solo_reg_hil_Y.tb_f = 0.0F;
  } else {
    /* Outport: '<Root>/tb_f' */
    solo_reg_hil_Y.tb_f = solo_reg_hil_Y.tb_r;
  }

  /* End of Saturate: '<S5>/Saturation3' */

  /* MATLAB Function: '<S1>/lambda_rear' incorporates:
   *  Constant: '<S1>/Constant3'
   *  Inport: '<Root>/w_r'
   */
  solo_reg_hil_lambda_front(rtb_v_safe, solo_reg_hil_U.w_r, 0.326F,
    &solo_reg_hil_Y.tb_r);

  /* MATLAB Function: '<S1>/MATLAB Function1' incorporates:
   *  Constant: '<S1>/Constant2'
   *  Sum: '<S1>/Add1'
   */
  solo_reg_hil_MATLABFunction(solo_reg_hil_Y.tb_r - solo_reg_hil_B.lambda_d,
    0.2F, &C2);

  /* Switch: '<S8>/Switch' incorporates:
   *  Inport: '<Root>/car_velocity'
   */
  if (solo_reg_hil_U.car_velocity > 1.5F) {
    /* Switch: '<S8>/Switch' incorporates:
     *  Constant: '<S8>/Constant19'
     *  Constant: '<S8>/Constant20'
     *  Constant: '<S8>/Constant21'
     *  Constant: '<S8>/Constant22'
     *  Constant: '<S8>/Constant23'
     *  Constant: '<S8>/Constant24'
     *  Constant: '<S8>/Constant25'
     *  Constant: '<S8>/Constant26'
     *  Inport: '<Root>/car_acceleration'
     *  Inport: '<Root>/mu_r'
     *  Inport: '<Root>/w_r'
     *  Product: '<S8>/Divide3'
     *  Product: '<S8>/Divide4'
     *  Product: '<S8>/Product15'
     *  Product: '<S8>/Product16'
     *  Product: '<S8>/Product17'
     *  Sum: '<S8>/Add11'
     *  Sum: '<S8>/Add12'
     */
    solo_reg_hil_Y.tb_r = ((341.857605F * solo_reg_hil_U.car_acceleration +
      solo_reg_hil_ConstB.Product14) * 0.326F * solo_reg_hil_U.mu_r -
      solo_reg_hil_U.car_acceleration / rtb_v_safe * solo_reg_hil_U.w_r * 2.0F *
      1.7F) - 3.4F * solo_reg_hil_U.car_velocity * 15.0F * C2 / 0.326F;
  } else {
    /* Switch: '<S8>/Switch' incorporates:
     *  Constant: '<S8>/Constant'
     *  Constant: '<S8>/Constant1'
     *  Constant: '<S8>/Constant2'
     *  Constant: '<S8>/Constant3'
     *  Constant: '<S8>/Constant4'
     *  Constant: '<S8>/Constant5'
     *  Inport: '<Root>/car_acceleration'
     *  Inport: '<Root>/mu_r'
     *  Inport: '<Root>/w_r'
     *  MATLAB Function: '<S8>/MATLAB Function'
     */
    solo_reg_hil_Y.tb_r = (solo_reg_hil_U.mu_r * 727.90509F * 0.326F * 9.8F +
      solo_reg_hil_U.mu_r * 341.857605F * 0.326F *
      solo_reg_hil_U.car_acceleration) + 2380.0F * solo_reg_hil_U.w_r;
  }

  /* End of Switch: '<S8>/Switch' */

  /* Saturate: '<S8>/Saturation2' */
  if (solo_reg_hil_Y.tb_r > 8000.0F) {
    /* Switch: '<S8>/Switch' incorporates:
     *  Outport: '<Root>/tb_r'
     */
    solo_reg_hil_Y.tb_r = 8000.0F;
  } else if (solo_reg_hil_Y.tb_r < 0.0F) {
    /* Switch: '<S8>/Switch' incorporates:
     *  Outport: '<Root>/tb_r'
     */
    solo_reg_hil_Y.tb_r = 0.0F;
  }

  /* End of Saturate: '<S8>/Saturation2' */

  /* Update for DiscreteTransferFcn: '<S1>/Discrete Transfer Fcn' incorporates:
   *  Inport: '<Root>/mu_f'
   */
  solo_reg_hil_DW.DiscreteTransferFcn_states = solo_reg_hil_U.mu_f -
    -0.983855724F * solo_reg_hil_DW.DiscreteTransferFcn_states;
}

/* Model initialize function */
void solo_reg_hil_initialize(void)
{
  /* (no initialization code required) */
}

/* Model terminate function */
void solo_reg_hil_terminate(void)
{
  /* (no terminate code required) */
}

/*
 * File trailer for generated code.
 *
 * [EOF]
 */
