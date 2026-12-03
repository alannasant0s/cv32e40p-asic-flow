set REPO    [exec git rev-parse --show-toplevel]
set FLIST   $REPO/tool_data/vcs/flist_rtl.f
set TOP     cv32e40p_top
set PARAMS  "COREV_PULP=0,COREV_CLUSTER=0,FPU=0,ZFINX=0,NUM_MHPMCOUNTERS=1"
set RUN_DIR $REPO/runs/lint_[clock format [clock seconds] -format %Y%m%d-%H%M%S]
file mkdir $RUN_DIR

if {![file exists $FLIST]} { error "Filelist não encontrada: $FLIST" }

set_app_var enable_lint true
configure_lint_setup -goal lint_rtl

analyze -format sverilog -vcs "-f $FLIST +define+SYNTHESIS+VT_HVT"
elaborate $TOP -parameters $PARAMS

check_lint
report_lint -verbose -file $RUN_DIR/lint.rpt

puts "### Lint terminado. Relatório em $RUN_DIR/lint.rpt"
quit
