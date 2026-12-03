### BLOCO 4.1 — Abrir a síntese numa cópia #####################################
if {![info exists RUN_DIR]} { error "Defina RUN_DIR com a pasta da sua rodada (ls runs/)." }
puts "Rodada: $RUN_DIR"
source tool_data/fc/00_tech_setup.tcl
open_lib $RUN_DIR/cv32e40p_lib
copy_block -from_block ${DESIGN}_syn -to_block ${DESIGN}_fp
open_block ${DESIGN}_fp
set_svf -append $RUN_DIR/cv32e40p.svf
# CONFERIR: o clock continua com 8 ns.
report_clocks

### BLOCO 4.2 — Criar o floorplan ##############################################
initialize_floorplan -core_utilization 0.70 -side_ratio {1 1} -core_offset {5}
# CONFERIR: sem "Error". O LGL-397 ("No site rows") deve parar de aparecer

### BLOCO 4.3 — Posicionar os pinos de entrada e saída #########################
place_pins -self
# CONFERIR: sem "Error".

### BLOCO 4.4 — Conferir ######################################################
report_design -floorplan
report_design -floorplan > $RPT_DIR/04_floorplan.rpt
# PRINT (GUI, X2Go): o floorplan vazio, só com o contorno do core, as rows e

### BLOCO 4.5 — Salvar #########################################################
save_block
save_lib
puts "### 04_floorplan pronto. Próximo: tool_data/fc/05_pg.tcl (rede de alimentação)"
