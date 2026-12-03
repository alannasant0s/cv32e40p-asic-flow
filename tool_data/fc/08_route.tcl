### BLOCO 8.1 — Cópia do bloco do CTS ##########################################
save_block
copy_block -from_block ${DESIGN}_cts -to_block ${DESIGN}_route
open_block ${DESIGN}_route
set_svf -append $RUN_DIR/cv32e40p.svf
current_block
check_routability > $RPT_DIR/08_routability.rpt

### BLOCO 8.2 — Rotear (opções padrão) ##########################################
route_auto
save_block
save_lib
check_routes > $RPT_DIR/08_check_routes.rpt

### BLOCO 8.3 — Otimizar com os fios reais (antes do DRC final) ######################
qor_resumo
route_opt
qor_resumo
save_block
save_lib

### BLOCO 8.4 — DRC oficial (ICV) ###############################################
set_app_options -name signoff.check_drc.runset \
    -value $PRJT_BASE/tech/saed32nm_1p9m_drc_rules.rs
set_app_options -name signoff.physical.merge_stream_files \
    -value $GDS_CELULAS
set_app_options -name signoff.check_drc.run_dir -value $RUN_DIR/icv_drc_route
save_block
signoff_check_drc

### BLOCO 8.5 — Correção automática pelo ICV ###################################
signoff_fix_drc
save_block
save_lib
set_app_options -name signoff.check_drc.run_dir -value $RUN_DIR/icv_drc_route_fix
signoff_check_drc

### BLOCO 8.6 — Relatórios ######################################################
report_qor
report_qor -scenarios [all_scenarios]                           > $RPT_DIR/08_qor.rpt
qor_resumo $RPT_DIR/08_qor_resumo.rpt
foreach c {ss tt ff} {
    report_timing -scenarios func_$c -delay_type max -max_paths 10 -nosplit > $RPT_DIR/08_timing_setup_$c.rpt
    report_timing -scenarios func_$c -delay_type min -max_paths 10 -nosplit > $RPT_DIR/08_timing_hold_$c.rpt
}
report_constraint -all_violators -max_transition -max_capacitance -nosplit -scenarios [all_scenarios] > $RPT_DIR/08_violacoes_eletricas.rpt
report_power -scenarios func_tt -hierarchy                      > $RPT_DIR/08_power_tt.rpt
check_routes                                                    > $RPT_DIR/08_check_routes_final.rpt
puts "### 08_route pronto. Próximo: 09_finish (fillers, LVS, Formality, GDS)"
