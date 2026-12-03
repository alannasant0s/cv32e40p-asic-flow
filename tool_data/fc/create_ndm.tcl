if {![info exists VT]} {
    error "defina a variável VT (rvt, lvt ou hvt) antes de rodar este script.\
 Exemplo: lm_shell -x \"set VT rvt\" -file tool_data/fc/create_ndm.tcl -batch"
}
if {$VT ni {rvt lvt hvt}} {
    error "VT inválido: '$VT' (use rvt, lvt ou hvt)"
}

set DESIGN_STAGE "create_ndm"

set TECH_FILE    "[pwd]/tech/saed32nm_1p9m.tf"
set LEF_DIR      "[pwd]/lef"
set DB_DIR       "[pwd]/db"

if {[catch {exec git rev-parse --show-toplevel} PRJT_BASE]} {
    set PRJT_BASE [pwd]
}
set NDM_DIR      "${PRJT_BASE}/ndm_lib"
set RPT_DIR      "${PRJT_BASE}/rpt"

file mkdir ${NDM_DIR}
file mkdir ${RPT_DIR}

set bus_delimeter {[]}
set sh_continue_on_error true

set_app_options -as_user_default -name link.require_physical          -value true
set_app_options -as_user_default -name design.bus_delimiters          -value $bus_delimeter
set_app_options -as_user_default -name lib.logic_model.use_db_rail_names -value true

create_workspace SAED32_[string toupper $VT] -tech $TECH_FILE -flow exploration

set db_files [list \
    ${DB_DIR}/saed32${VT}_ss0p95v125c.db \
    ${DB_DIR}/saed32${VT}_tt1p05v25c.db \
    ${DB_DIR}/saed32${VT}_ff1p16vn40c.db \
    ${DB_DIR}/saed32${VT}_ss0p95vn40c.db \
]
read_db $db_files

set lef_files [glob ${LEF_DIR}/*.lef]
read_lef $lef_files

group_libs

check_workspace > ${RPT_DIR}/${DESIGN_STAGE}_${VT}_check_workspace.rpt

process_workspaces -force -directory $NDM_DIR -output saed32_${VT}.ndm

remove_workspace

puts "NDM gerada em ${NDM_DIR}/saed32${VT}_c.ndm"
