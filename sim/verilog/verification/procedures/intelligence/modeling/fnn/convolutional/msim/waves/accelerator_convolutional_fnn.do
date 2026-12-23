onerror {resume}

quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {=========================================}
add wave -noupdate -divider {ACCELERATOR CONVOLUTIONAL FNN TEST}
add wave -noupdate -divider {=========================================}

add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/clk
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/rst

add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/start

add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/size_x_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/size_w_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/size_l_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/size_r_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/size_s_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/size_m_in

add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/w_in_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/w_in_x_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/w_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/w_out_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/w_out_x_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/d_in_i_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/d_in_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/d_in_m_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/d_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/d_out_i_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/d_out_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/d_out_m_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/k_in_i_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/k_in_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/k_in_k_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/k_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/k_out_i_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/k_out_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/k_out_k_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/u_in_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/u_in_p_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/u_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/u_out_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/u_out_p_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/v_in_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/v_in_s_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/v_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/v_out_l_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/v_out_s_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/b_in_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/b_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/b_out_enable

add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/x_in_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/x_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/x_out_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/r_in_i_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/r_in_k_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/r_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/r_out_i_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/r_out_k_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/rho_in_i_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/rho_in_m_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/rho_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/rho_out_i_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/rho_out_m_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/xi_in_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/xi_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/xi_out_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/h_in_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/h_in
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/h_out_enable

add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/ready
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/h_enable
add wave -noupdate /accelerator_convolutional_fnn_testbench/u_accelerator_controller/h_out

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {1042309203 ps} 0} {{Cursor 2} {7446987402 ps} 0}
configure wave -namecolwidth 305
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ps
update
WaveRestoreZoom {1134027470 ps} {1150214364 ps}
