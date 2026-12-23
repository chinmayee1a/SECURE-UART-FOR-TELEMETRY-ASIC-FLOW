# Example synchronous SoC boundary budget, in ns and fF for this Liberty.
create_clock -name core_clk -period 10.0 [get_ports clk]
set_clock_uncertainty -setup 0.20 [get_clocks core_clk]
set_clock_uncertainty -hold 0.20 [get_clocks core_clk]

set data_inputs [get_ports {reset sample_valid sequence_number* timestamp_ms* temperature_centi_c* sensor_status* sensor_id* key* message_iv*}]
set_input_delay -clock core_clk -max 1.0 $data_inputs
set_input_delay -clock core_clk -min 0.20 $data_inputs
set_input_transition 0.10 $data_inputs

set_output_delay -clock core_clk -max 1.0 [all_outputs]
set_output_delay -clock core_clk -min -0.10 [all_outputs]
set_load 50.0 [all_outputs]
