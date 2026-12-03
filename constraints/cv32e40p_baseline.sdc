# Derivado de third_party/cv32e40p/constraints/cv32e40p_core.sdc
#   Copyright 2020 Silicon Labs, Inc.
#   Licenciado sob a Solderpad Hardware License, Version 2.0
#   (https://solderpad.org/licenses/SHL-2.0/).

if {![info exists CLK_PERIOD]} {
    error "CLK_PERIOD não definido. Carregue antes o tool_data/fc/00_tech_setup.tcl (8 ns)."
}

set CLK_UNC_SETUP 0.30
set CLK_UNC_HOLD  0.10
set CLK_TRAN      0.10

set IN_TRAN  0.10
set OUT_LOAD 5

set in_delay_irq          [expr $CLK_PERIOD * 0.20]
set out_delay_irq         [expr $CLK_PERIOD * 0.25]
set in_delay_early        [expr $CLK_PERIOD * 0.10]
set in_delay_obi          [expr $CLK_PERIOD * 0.20]
set out_delay_obi         [expr $CLK_PERIOD * 0.20]
set in_delay_other        [expr $CLK_PERIOD * 0.10]
set out_delay_other       [expr $CLK_PERIOD * 0.20]
set out_delay_core_sleep  [expr $CLK_PERIOD * 0.25]

set clock_ports      [list clk_i]
set irq_input_ports  [remove_from_collection [get_ports irq_i*] [get_ports irq_id_o*]]
set irq_output_ports [get_ports [list irq_ack_o irq_id_o*]]

set early_input_ports [get_ports [list debug_req_i boot_addr_i* mtvec_addr_i* \
                                       dm_halt_addr_i* hart_id_i* dm_exception_addr_i*]]

set obi_input_ports  [get_ports [list instr_gnt_i instr_rvalid_i instr_rdata_i* \
                                      data_gnt_i data_rvalid_i data_rdata_i*]]
set obi_output_ports [get_ports [list instr_req_o instr_addr_o* data_req_o data_we_o \
                                      data_be_o* data_addr_o* data_wdata_o*]]
set sleep_output_ports [get_ports core_sleep_o]

set other_input_ports  [remove_from_collection [all_inputs] \
    [add_to_collection [get_ports $clock_ports] \
        [add_to_collection $obi_input_ports \
            [add_to_collection $irq_input_ports $early_input_ports]]]]
set other_output_ports [remove_from_collection [all_outputs] \
    [add_to_collection $obi_output_ports \
        [add_to_collection $sleep_output_ports $irq_output_ports]]]

create_clock -name clk_i -period $CLK_PERIOD [get_ports clk_i]
set_clock_uncertainty -setup $CLK_UNC_SETUP [get_clocks clk_i]
set_clock_uncertainty -hold  $CLK_UNC_HOLD  [get_clocks clk_i]
set_clock_transition $CLK_TRAN [get_clocks clk_i]

set_input_delay  $in_delay_irq         -clock clk_i $irq_input_ports
set_output_delay $out_delay_irq        -clock clk_i $irq_output_ports
set_input_delay  $in_delay_obi         -clock clk_i $obi_input_ports
set_output_delay $out_delay_obi        -clock clk_i $obi_output_ports
set_input_delay  $in_delay_early       -clock clk_i $early_input_ports
set_input_delay  $in_delay_other       -clock clk_i $other_input_ports
set_output_delay $out_delay_other      -clock clk_i $other_output_ports
set_output_delay $out_delay_core_sleep -clock clk_i $sleep_output_ports

set_input_transition $IN_TRAN [remove_from_collection [all_inputs] [get_ports $clock_ports]]
set_load $OUT_LOAD [all_outputs]

set_case_analysis 0 [get_ports scan_cg_en_i]
