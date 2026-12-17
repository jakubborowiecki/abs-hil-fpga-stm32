/*
 * Academic License - for use in teaching, academic research, and meeting
 * course requirements at degree granting institutions only.  Not for
 * government, commercial, or other organizational use.
 *
 * File: solo_reg_hil.h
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

#ifndef solo_reg_hil_h_
#define solo_reg_hil_h_
#ifndef solo_reg_hil_COMMON_INCLUDES_
#define solo_reg_hil_COMMON_INCLUDES_
#include "rtwtypes.h"
#include "rt_nonfinite.h"
#include "math.h"
#endif                                 /* solo_reg_hil_COMMON_INCLUDES_ */

#include "solo_reg_hil_types.h"
#include "rtGetNaN.h"
#include <stddef.h>


/* Macros for accessing real-time model data structure */
#ifndef rtmGetErrorStatus
#define rtmGetErrorStatus(rtm)         ((rtm)->errorStatus)
#endif

#ifndef rtmSetErrorStatus
#define rtmSetErrorStatus(rtm, val)    ((rtm)->errorStatus = (val))
#endif

/* Block signals (default storage) */
typedef struct {
  real32_T lambda_d;                   /* '<S1>/Chart' */
} B_solo_reg_hil_T;

/* Block states (default storage) for system '<Root>' */
typedef struct {
  real32_T DiscreteTransferFcn_states; /* '<S1>/Discrete Transfer Fcn' */
  real32_T mu_2;                       /* '<S1>/Chart' */
  real32_T mu_1;                       /* '<S1>/Chart' */
  uint16_T temporalCounter_i1;         /* '<S1>/Chart' */
  uint8_T is_active_c7_solo_reg_hil;   /* '<S1>/Chart' */
  uint8_T is_c7_solo_reg_hil;          /* '<S1>/Chart' */
} DW_solo_reg_hil_T;

/* Invariant block signals (default storage) */
typedef struct {
  const real32_T Product10;            /* '<S5>/Product10' */
  const real32_T Product14;            /* '<S8>/Product14' */
} ConstB_solo_reg_hil_T;

/* External inputs (root inport signals with default storage) */
typedef struct {
  real32_T car_acceleration;           /* '<Root>/car_acceleration' */
  real32_T car_velocity;               /* '<Root>/car_velocity' */
  real32_T w_f;                        /* '<Root>/w_f' */
  real32_T mu_f;                       /* '<Root>/mu_f' */
  real32_T w_r;                        /* '<Root>/w_r' */
  real32_T mu_r;                       /* '<Root>/mu_r' */
} ExtU_solo_reg_hil_T;

/* External outputs (root outports fed by signals with default storage) */
typedef struct {
  real32_T tb_f;                       /* '<Root>/tb_f' */
  real32_T tb_r;                       /* '<Root>/tb_r' */
} ExtY_solo_reg_hil_T;

/* Real-time Model Data Structure */
struct tag_RTM_solo_reg_hil_T {
  const char_T * volatile errorStatus;
};

/* Block signals (default storage) */
extern B_solo_reg_hil_T solo_reg_hil_B;

/* Block states (default storage) */
extern DW_solo_reg_hil_T solo_reg_hil_DW;

/* External inputs (root inport signals with default storage) */
extern ExtU_solo_reg_hil_T solo_reg_hil_U;

/* External outputs (root outports fed by signals with default storage) */
extern ExtY_solo_reg_hil_T solo_reg_hil_Y;
extern const ConstB_solo_reg_hil_T solo_reg_hil_ConstB;/* constant block i/o */

/* Model entry point functions */
extern void solo_reg_hil_initialize(void);
extern void solo_reg_hil_step(void);
extern void solo_reg_hil_terminate(void);

/* Real-time Model object */
extern RT_MODEL_solo_reg_hil_T *const solo_reg_hil_M;
extern volatile boolean_T stopRequested;
extern volatile boolean_T runModel;

/*-
 * The generated code includes comments that allow you to trace directly
 * back to the appropriate location in the model.  The basic format
 * is <system>/block_name, where system is the system number (uniquely
 * assigned by Simulink) and block_name is the name of the block.
 *
 * Use the MATLAB hilite_system command to trace the generated code back
 * to the model.  For example,
 *
 * hilite_system('<S3>')    - opens system 3
 * hilite_system('<S3>/Kp') - opens and selects block Kp which resides in S3
 *
 * Here is the system hierarchy for this model
 *
 * '<Root>' : 'solo_reg_hil'
 * '<S1>'   : 'solo_reg_hil/regulator_mikro'
 * '<S2>'   : 'solo_reg_hil/regulator_mikro/Chart'
 * '<S3>'   : 'solo_reg_hil/regulator_mikro/MATLAB Function'
 * '<S4>'   : 'solo_reg_hil/regulator_mikro/MATLAB Function1'
 * '<S5>'   : 'solo_reg_hil/regulator_mikro/front'
 * '<S6>'   : 'solo_reg_hil/regulator_mikro/lambda_front'
 * '<S7>'   : 'solo_reg_hil/regulator_mikro/lambda_rear'
 * '<S8>'   : 'solo_reg_hil/regulator_mikro/rear'
 * '<S9>'   : 'solo_reg_hil/regulator_mikro/front/MATLAB Function'
 * '<S10>'  : 'solo_reg_hil/regulator_mikro/rear/MATLAB Function'
 */
#endif                                 /* solo_reg_hil_h_ */

/*
 * File trailer for generated code.
 *
 * [EOF]
 */
