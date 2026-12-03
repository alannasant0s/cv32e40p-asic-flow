# PRINT.

### BLOCO 1.1 — Variáveis ######################################################
source tool_data/fc/00_tech_setup.tcl
# CONFERIR: a última linha mostra "família hvt" e a pasta da rodada em runs/.

### BLOCO 1.2 — Arquivo para o Formality #######################################
set_svf $RUN_DIR/cv32e40p.svf

### BLOCO 1.3 — Biblioteca do projeto ##########################################
create_lib -technology $TECH_FILE -ref_libs $REFERENCE_LIBRARY $RUN_DIR/cv32e40p_lib
# CONFERIR: sem "Error"; aparece "Loading technology file ... saed32nm_1p9m.tf"

### BLOCO 1.4 — Ler o RTL ######################################################
analyze -format sverilog -define {SYNTHESIS VT_HVT} -vcs "-f $FLIST"
# CONFERIR: a última linha é 1 (0 = falhou; procure a primeira "Error:").

### BLOCO 1.5 — Montar o circuito (elaborate) ##################################
elaborate $DESIGN -parameters $PARAMS
# CONFERIR: elaborate termina com 1, e current_design mostra o nome com os
set_top_module $DESIGN_ELAB
current_design
report_hierarchy -nosplit > $RPT_DIR/01_hierarquia_rtl.rpt
report_hierarchy -nosplit
# PRINT (só os blocos do processador, sem a lógica genérica): num terminal

### BLOCO 1.6 — Netlist flat ####################################################
set_app_options -name compile.flow.autoungroup -value true
# CONFERIR: a coluna User-value mostra true.
report_app_options compile.flow.autoungroup

### BLOCO 1.7 — Salvar ##########################################################
save_block -as ${DESIGN}_init
save_lib
puts "### 01_init_design pronto. Próximo: tool_data/fc/02_scenarios.tcl"
