onerror {resume}

quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {=========================================}
add wave -noupdate -divider {ACCELERATOR MATRIX TRAINER DIFFERENTIATION TEST}
add wave -noupdate -divider {=========================================}

add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/clk
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/rst

add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/start

add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/size_t_in
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/size_r_in
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/size_l_in

add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/x_in_t_enable
add wave -noupdate /accelerator_trainer_differentiation_testbench/accelerator_trainer_matrix_differentiation_test/trainer_matrix_differentiation/index_t_x_in_loop
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/x_in_i_enable
add wave -noupdate /accelerator_trainer_differentiation_testbench/accelerator_trainer_matrix_differentiation_test/trainer_matrix_differentiation/index_i_x_in_loop
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/x_in_l_enable
add wave -noupdate /accelerator_trainer_differentiation_testbench/accelerator_trainer_matrix_differentiation_test/trainer_matrix_differentiation/index_l_x_in_loop
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/x_in
add wave -noupdate /accelerator_trainer_differentiation_testbench/accelerator_trainer_matrix_differentiation_test/trainer_matrix_differentiation/data_x_in_enable_int
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/x_out_t_enable
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/x_out_i_enable
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/x_out_l_enable

add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/ready
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/y_out_t_enable
add wave -noupdate /accelerator_trainer_differentiation_testbench/accelerator_trainer_matrix_differentiation_test/trainer_matrix_differentiation/index_t_y_out_loop
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/y_out_i_enable
add wave -noupdate /accelerator_trainer_differentiation_testbench/accelerator_trainer_matrix_differentiation_test/trainer_matrix_differentiation/index_i_y_out_loop
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/y_out_l_enable
add wave -noupdate /accelerator_trainer_differentiation_testbench/accelerator_trainer_matrix_differentiation_test/trainer_matrix_differentiation/index_l_y_out_loop
add wave -noupdate /accelerator_trainer_differentiation_testbench/u_trainer_matrix_differentiation/y_out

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
