### BLOCO 5.1 — Ligar os pinos VDD/VSS das células às redes ####################
connect_pg_net -automatic
# CONFERIR: sem "Error".

### BLOCO 5.2 — Anel em volta do core ##########################################
create_pg_ring_pattern anel \
    -horizontal_layer M7 -horizontal_width 1.5 -horizontal_spacing 0.6 \
    -vertical_layer   M8 -vertical_width   1.5 -vertical_spacing   0.6
set_pg_strategy estrategia_anel -core \
    -pattern {{name: anel} {nets: {VDD VSS}} {offset: {0.5 0.5}}}
compile_pg -strategies estrategia_anel
# PRINT (GUI): o anel em volta do core.

### BLOCO 5.3 — Malha sobre o core #############################################
create_pg_mesh_pattern malha -layers {     {{horizontal_layer: M9} {width: 1} {pitch: 30} {offset: 15} {spacing: interleaving}}     {{vertical_layer: M8}   {width: 1} {pitch: 30} {offset: 15} {spacing: interleaving}} }
set_pg_strategy estrategia_malha -core     -pattern {{name: malha} {nets: {VDD VSS}}}     -extension {{stop: outermost_ring}}
compile_pg -strategies estrategia_malha
# PRINT (GUI): a malha cruzando o core.

### BLOCO 5.4 — Trilhos em M1 nas rows #########################################
create_pg_std_cell_conn_pattern trilhos -layers {M1}
set_pg_strategy estrategia_trilhos -core \
    -pattern {{name: trilhos} {nets: {VDD VSS}}}
compile_pg -strategies estrategia_trilhos
create_pg_vias -nets {VDD VSS} -from_layers M1 -to_layers M8 -drc no_check
# CONFERIR: "Committed N vias", com N = número de pilhas x 7 níveis (M1 -> M8).

### BLOCO 5.5 — Conferir a rede #################################################
check_pg_connectivity
check_pg_connectivity > $RPT_DIR/05_pg_connectivity.rpt
check_pg_drc
check_pg_drc > $RPT_DIR/05_pg_drc.rpt

### BLOCO 5.6 — Salvar ##########################################################
save_block
save_lib
puts "### 05_pg pronto. Próximo: tool_data/fc/06_place.tcl (placement)"
