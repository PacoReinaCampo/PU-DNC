onerror {resume}

quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {=========================================}
add wave -noupdate -divider {ACCELERATOR TRAINER LINEAR TEST}
add wave -noupdate -divider {=========================================}

add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/clk
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/rst

add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/start

add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/size_t_in
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/size_x_in
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/size_l_in

add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/x_in_t_enable
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/index_t_x_in_loop
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/x_in_x_enable
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/index_x_x_in_loop
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/x_in
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/data_x_in_enable_int
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/x_out_t_enable
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/x_out_x_enable

add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/h_in_t_enable
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/index_t_h_in_loop
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/h_in_l_enable
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/index_l_h_in_loop
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/h_in
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/data_h_in_enable_int
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/h_out_t_enable
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/h_out_l_enable

add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/ready
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/data_w_out_enable_int
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/w_out_l_enable
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/index_l_w_out_loop
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/w_out_x_enable
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/index_x_w_out_loop
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/data_b_out_enable_int
add wave -noupdate /accelerator_trainer_linear_testbench/u_trainer/b_out_l_enable
add wave -noupdate /accelerator_trainer_linear_testbench/accelerator_trainer_linear_test/trainer/index_l_b_out_loop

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
