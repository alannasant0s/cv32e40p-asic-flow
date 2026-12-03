### BLOCO 2.1 — Limpar definições anteriores ###################################
catch {remove_scenarios -all}
catch {remove_modes     -all}
catch {remove_corners   -all}

### BLOCO 2.2 — Modelos dos fios (TLU+) #########################################
read_parasitic_tech -tlup $TLUPLUS_MAX_FILE -layermap $TLUPLUS_MAP_FILE -name Cmax
read_parasitic_tech -tlup $TLUPLUS_TYP_FILE -layermap $TLUPLUS_MAP_FILE -name nominal
read_parasitic_tech -tlup $TLUPLUS_MIN_FILE -layermap $TLUPLUS_MAP_FILE -name Cmin

### BLOCO 2.3 — Modo, corners e cenários ########################################
create_mode func
foreach c {ss tt ff} { create_corner $c }
create_scenario -name func_ss -mode func -corner ss
create_scenario -name func_tt -mode func -corner tt
create_scenario -name func_ff -mode func -corner ff

### BLOCO 2.4 — Condição de cada corner ########################################
array set PVT {ss {0.99 0.95 125} tt {1.00 1.05 25} ff {1.01 1.16 -40}}
foreach c {ss tt ff} {
    current_corner $c
    lassign $PVT($c) p v t
    set_process_number $p
    set_voltage $v -object_list [get_supply_nets $POWER_NET]
    set_temperature $t
}
set_parasitic_parameters -corner ss -early_spec Cmax    -late_spec Cmax
set_parasitic_parameters -corner tt -early_spec nominal -late_spec nominal
set_parasitic_parameters -corner ff -early_spec Cmin    -late_spec Cmin
foreach c {ss tt ff} {
    current_corner $c
    set_timing_derate -late  1.05
    set_timing_derate -early 0.95
}
# CONFERIR (o mais importante deste arquivo): "no PVT mismatches" nos três
# PRINT: esta saída.
report_pvt
report_pvt > $RPT_DIR/02_pvt.rpt

### BLOCO 2.5 — Constraints (SDC) ##############################################
foreach s {func_ss func_tt func_ff} {
    current_scenario $s
    source $SDC
}
# CONFERIR / PRINT: o clk_i com o período do CLK_PERIOD.
report_clocks
report_clocks > $RPT_DIR/02_clocks.rpt

### BLOCO 2.6 — O que cada cenário analisa #####################################
set_scenario_status func_ss -setup true -hold true -leakage_power false -dynamic_power false
set_scenario_status func_tt -setup true -hold true -leakage_power true  -dynamic_power true
set_scenario_status func_ff -setup true -hold true -leakage_power false -dynamic_power false
# PRINT: a tabela de cenários. CONFERIR: Setup e Hold "true" nas três linhas.
report_scenarios
report_scenarios > $RPT_DIR/02_scenarios.rpt

### BLOCO 2.7 — Proteger o clock gate ##########################################
set_dont_touch [get_cells -hierarchical -filter "ref_name =~ ${CLOCK_GATE}*"]
# CONFERIR: imprime 1.

### BLOCO 2.8 — Checagens das constraints ######################################
check_timing > $RPT_DIR/02_check_timing.rpt
check_timing
report_exceptions    > $RPT_DIR/02_exceptions.rpt
report_case_analysis > $RPT_DIR/02_case_analysis.rpt
write_sdc -output $OUT_DIR/02_constraints_lidas.sdc

### BLOCO 2.9 — Salvar ##########################################################
save_block -as ${DESIGN}_scenarios
save_lib
puts "### 02_scenarios pronto. Próximo: tool_data/fc/03_synth.tcl"
