### BLOCO 9.1 — Cópia do bloco roteado #########################################
save_block
copy_block -from_block ${DESIGN}_route -to_block ${DESIGN}_finish
open_block ${DESIGN}_finish
set_svf -append $RUN_DIR/cv32e40p.svf
current_block
set_app_options -name signoff.check_drc.runset \
    -value $PRJT_BASE/tech/saed32nm_1p9m_drc_rules.rs
set_app_options -name signoff.physical.merge_stream_files \
    -value $GDS_CELULAS

### BLOCO 9.2 — Fillers e DCAP ##################################################
check_legality
report_utilization > $RPT_DIR/09_utilizacao_antes_fillers.rpt

create_stdcell_fillers -lib_cells $DECAP_CELLS -continue_on_error
remove_stdcell_fillers_with_violation
create_stdcell_fillers -lib_cells $FILLER_CELLS
connect_pg_net -net $POWER_NET  [get_pins -physical_context */$STD_CELLS_POWER_PIN]
connect_pg_net -net $GROUND_NET [get_pins -physical_context */$STD_CELLS_GROUND_PIN]

puts "DCAP:    [sizeof_collection [get_cells -hierarchical -filter {ref_name =~ DCAP*}]]"
puts "SHFILL:  [sizeof_collection [get_cells -hierarchical -filter {ref_name =~ SHFILL*}]]"
check_legality                     > $RPT_DIR/09_legality.rpt
check_empty_space                  > $RPT_DIR/09_espaco_vazio.rpt
report_utilization                 > $RPT_DIR/09_utilizacao_depois_fillers.rpt
save_block
save_lib

### BLOCO 9.3 — Conferências finais ############################################
check_routes                       > $RPT_DIR/09_check_routes.rpt
check_pg_connectivity              > $RPT_DIR/09_pg_connectivity.rpt
check_lvs -max_errors 200 -checks all -open_reporting detailed \
          -report_floating_pins true > $RPT_DIR/09_check_lvs.rpt
set_app_options -name signoff.check_drc.run_dir -value $RUN_DIR/icv_drc_finish
save_block
save_lib
signoff_check_drc -check_all_runset_layers true

### BLOCO 9.4 — Relatórios finais ##############################################
qor_resumo $RPT_DIR/09_qor_resumo.rpt
report_qor -scenarios [all_scenarios]                           > $RPT_DIR/09_qor.rpt
foreach c {ss tt ff} {
    report_timing -scenarios func_$c -delay_type max -max_paths 10 -nosplit > $RPT_DIR/09_timing_setup_$c.rpt
    report_timing -scenarios func_$c -delay_type min -max_paths 10 -nosplit > $RPT_DIR/09_timing_hold_$c.rpt
}
report_constraint -all_violators -max_transition -max_capacitance -nosplit -scenarios [all_scenarios] > $RPT_DIR/09_violacoes_eletricas.rpt
report_power -scenarios func_tt -hierarchy                      > $RPT_DIR/09_power_tt.rpt
report_area -hierarchy                                          > $RPT_DIR/09_area_hier.rpt

### BLOCO 9.5 — Arquivos de saída ##############################################
change_names -rules verilog -hierarchy
write_verilog -exclude {physical_only_cells pg_netlist pg_objects supply_statements} \
    $OUT_DIR/${DESIGN}_finish.v
write_verilog -include {pg_netlist pg_objects supply_statements} \
    $OUT_DIR/${DESIGN}_finish_pg.v
write_sdc -output $OUT_DIR/${DESIGN}_finish.sdc
foreach c {ss tt ff} {
    current_scenario func_$c
    write_sdf $OUT_DIR/${DESIGN}_finish_$c.sdf
}
write_parasitics -format spef -output $OUT_DIR/${DESIGN}_finish
write_def -include_tech_via_definitions $OUT_DIR/${DESIGN}_finish.def
foreach_in_collection _blk [get_blocks -all] {
    set _nome [get_object_name $_blk]
    if {![string match *top_finish* $_nome]} {
        for {set _i 0} {$_i < 4} {incr _i} { catch {close_blocks $_blk} }
    }
}
current_block
write_gds -design ${DESIGN}_finish -long_names $OUT_DIR/${DESIGN}_finish.gds
save_block
save_lib
puts "### 09_finish pronto. Próximo: Formality pós-layout (tool_data/fm) e LVS do ICV."
