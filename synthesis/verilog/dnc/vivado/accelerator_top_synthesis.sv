////////////////////////////////////////////////////////////////////////////////
//                                            __ _      _     _               //
//                                           / _(_)    | |   | |              //
//                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              //
//               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              //
//              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              //
//               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              //
//                  | |                                                       //
//                  |_|                                                       //
//                                                                            //
//                                                                            //
//              PU-DNC                                                        //
//              DNC synthesis wrapper                                         //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2020-2021 by the author(s)
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
//
////////////////////////////////////////////////////////////////////////////////
// Author(s):
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

module accelerator_top_synthesis #(
  parameter DATA_SIZE    = 64,
  parameter CONTROL_SIZE = 4
) (
  // GLOBAL
  input  wire  CLK,
  input  wire  RST,

  // CONTROL
  input  wire  START,
  output logic READY,
  input  wire  W_IN_L_ENABLE,
  input  wire  W_IN_X_ENABLE,
  output logic W_OUT_L_ENABLE,
  output logic W_OUT_X_ENABLE,
  input  wire  K_IN_I_ENABLE,
  input  wire  K_IN_L_ENABLE,
  input  wire  K_IN_K_ENABLE,
  output logic K_OUT_I_ENABLE,
  output logic K_OUT_L_ENABLE,
  output logic K_OUT_K_ENABLE,
  input  wire  U_IN_L_ENABLE,
  input  wire  U_IN_P_ENABLE,
  output logic U_OUT_L_ENABLE,
  output logic U_OUT_P_ENABLE,
  input  wire  V_IN_L_ENABLE,
  input  wire  V_IN_S_ENABLE,
  output logic V_OUT_L_ENABLE,
  output logic V_OUT_S_ENABLE,
  input  wire  D_IN_I_ENABLE,
  input  wire  D_IN_L_ENABLE,
  input  wire  D_IN_M_ENABLE,
  output logic D_OUT_I_ENABLE,
  output logic D_OUT_L_ENABLE,
  output logic D_OUT_M_ENABLE,
  input  wire  B_IN_ENABLE,
  output logic B_OUT_ENABLE,
  input  wire  X_IN_ENABLE,
  output logic X_OUT_ENABLE,
  input  wire  P_IN_I_ENABLE,
  input  wire  P_IN_Y_ENABLE,
  input  wire  P_IN_K_ENABLE,
  output logic P_OUT_I_ENABLE,
  output logic P_OUT_Y_ENABLE,
  output logic P_OUT_K_ENABLE,
  input  wire  Q_IN_Y_ENABLE,
  input  wire  Q_IN_L_ENABLE,
  output logic Q_OUT_Y_ENABLE,
  output logic Q_OUT_L_ENABLE,
  output logic Y_OUT_ENABLE,

  // DATA
  input  wire  [CONTROL_SIZE-1:0] SIZE_X_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_Y_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_N_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_W_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_L_IN,
  input  wire  [CONTROL_SIZE-1:0] SIZE_R_IN,
  input  wire  [DATA_SIZE-1:0] W_IN,
  input  wire  [DATA_SIZE-1:0] K_IN,
  input  wire  [DATA_SIZE-1:0] U_IN,
  input  wire  [DATA_SIZE-1:0] V_IN,
  input  wire  [DATA_SIZE-1:0] D_IN,
  input  wire  [DATA_SIZE-1:0] B_IN,
  input  wire  [DATA_SIZE-1:0] X_IN,
  input  wire  [DATA_SIZE-1:0] P_IN,
  input  wire  [DATA_SIZE-1:0] Q_IN,
  output logic [DATA_SIZE-1:0] Y_OUT
);

  accelerator_top #(
    .DATA_SIZE(DATA_SIZE),
    .CONTROL_SIZE(CONTROL_SIZE)
  ) core (
    .CLK(CLK),
    .RST(RST),
    .START(START),
    .READY(READY),
    .W_IN_L_ENABLE(W_IN_L_ENABLE),
    .W_IN_X_ENABLE(W_IN_X_ENABLE),
    .W_OUT_L_ENABLE(W_OUT_L_ENABLE),
    .W_OUT_X_ENABLE(W_OUT_X_ENABLE),
    .K_IN_I_ENABLE(K_IN_I_ENABLE),
    .K_IN_L_ENABLE(K_IN_L_ENABLE),
    .K_IN_K_ENABLE(K_IN_K_ENABLE),
    .K_OUT_I_ENABLE(K_OUT_I_ENABLE),
    .K_OUT_L_ENABLE(K_OUT_L_ENABLE),
    .K_OUT_K_ENABLE(K_OUT_K_ENABLE),
    .U_IN_L_ENABLE(U_IN_L_ENABLE),
    .U_IN_P_ENABLE(U_IN_P_ENABLE),
    .U_OUT_L_ENABLE(U_OUT_L_ENABLE),
    .U_OUT_P_ENABLE(U_OUT_P_ENABLE),
    .V_IN_L_ENABLE(V_IN_L_ENABLE),
    .V_IN_S_ENABLE(V_IN_S_ENABLE),
    .V_OUT_L_ENABLE(V_OUT_L_ENABLE),
    .V_OUT_S_ENABLE(V_OUT_S_ENABLE),
    .D_IN_I_ENABLE(D_IN_I_ENABLE),
    .D_IN_L_ENABLE(D_IN_L_ENABLE),
    .D_IN_M_ENABLE(D_IN_M_ENABLE),
    .D_OUT_I_ENABLE(D_OUT_I_ENABLE),
    .D_OUT_L_ENABLE(D_OUT_L_ENABLE),
    .D_OUT_M_ENABLE(D_OUT_M_ENABLE),
    .B_IN_ENABLE(B_IN_ENABLE),
    .B_OUT_ENABLE(B_OUT_ENABLE),
    .X_IN_ENABLE(X_IN_ENABLE),
    .X_OUT_ENABLE(X_OUT_ENABLE),
    .P_IN_I_ENABLE(P_IN_I_ENABLE),
    .P_IN_Y_ENABLE(P_IN_Y_ENABLE),
    .P_IN_K_ENABLE(P_IN_K_ENABLE),
    .P_OUT_I_ENABLE(P_OUT_I_ENABLE),
    .P_OUT_Y_ENABLE(P_OUT_Y_ENABLE),
    .P_OUT_K_ENABLE(P_OUT_K_ENABLE),
    .Q_IN_Y_ENABLE(Q_IN_Y_ENABLE),
    .Q_IN_L_ENABLE(Q_IN_L_ENABLE),
    .Q_OUT_Y_ENABLE(Q_OUT_Y_ENABLE),
    .Q_OUT_L_ENABLE(Q_OUT_L_ENABLE),
    .Y_OUT_ENABLE(Y_OUT_ENABLE),
    .SIZE_X_IN(SIZE_X_IN),
    .SIZE_Y_IN(SIZE_Y_IN),
    .SIZE_N_IN(SIZE_N_IN),
    .SIZE_W_IN(SIZE_W_IN),
    .SIZE_L_IN(SIZE_L_IN),
    .SIZE_R_IN(SIZE_R_IN),
    .W_IN(W_IN),
    .K_IN(K_IN),
    .U_IN(U_IN),
    .V_IN(V_IN),
    .D_IN(D_IN),
    .B_IN(B_IN),
    .X_IN(X_IN),
    .P_IN(P_IN),
    .Q_IN(Q_IN),
    .Y_OUT(Y_OUT)
  );
endmodule
