create_clock -name clk -period 10.0 [get_ports clk]
set clk_port [lindex [get_ports clk] 0]
set all_inputs_wo_clk [list]
foreach port [all_inputs] {
    if {$port ne $clk_port} {
        lappend all_inputs_wo_clk $port
    }
}
set_input_delay 2.0 -clock clk $all_inputs_wo_clk
set_output_delay 2.0 -clock clk [all_outputs]
set_clock_uncertainty 0.25 [get_clocks clk]
