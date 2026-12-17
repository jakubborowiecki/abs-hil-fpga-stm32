onbreak resume
onerror resume
vsim -voptargs=+acc work.model_fpga_tb

add wave sim:/model_fpga_tb/u_model_fpga/clk
add wave sim:/model_fpga_tb/u_model_fpga/reset_x
add wave sim:/model_fpga_tb/u_model_fpga/clk_enable
add wave sim:/model_fpga_tb/u_model_fpga/tb_f
add wave sim:/model_fpga_tb/u_model_fpga/tb_r
add wave sim:/model_fpga_tb/u_model_fpga/ce_out
add wave sim:/model_fpga_tb/u_model_fpga/v
add wave sim:/model_fpga_tb/v_ref
add wave sim:/model_fpga_tb/u_model_fpga/v_car
add wave sim:/model_fpga_tb/v_car_ref
add wave sim:/model_fpga_tb/u_model_fpga/w_f
add wave sim:/model_fpga_tb/w_f_ref
add wave sim:/model_fpga_tb/u_model_fpga/mu_f
add wave sim:/model_fpga_tb/mu_f_ref
add wave sim:/model_fpga_tb/u_model_fpga/w_r
add wave sim:/model_fpga_tb/w_r_ref
add wave sim:/model_fpga_tb/u_model_fpga/mu_r
add wave sim:/model_fpga_tb/mu_r_ref
run -all
