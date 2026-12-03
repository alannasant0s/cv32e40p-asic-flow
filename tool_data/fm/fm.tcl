if {![info exists VT]} { error "Informe a família: -x \"set VT hvt; ...\"" }
if {$VT ni {rvt lvt hvt}} { error "VT inválido: '$VT' (use rvt, lvt ou hvt)" }

set REPO   [exec git rev-parse --show-toplevel]
set DB     $REPO/db/saed32${VT}_tt1p05v25c.db
if {![info exists VT_EXTRA]} { set VT_EXTRA {} }
set DBS [list $DB]
foreach _v $VT_EXTRA { lappend DBS $REPO/db/saed32${_v}_tt1p05v25c.db }
set FLIST  $REPO/tool_data/vcs/flist_rtl.f
set TOP    cv32e40p_top
set PARAMS "COREV_PULP=0,COREV_CLUSTER=0,FPU=0,ZFINX=0,NUM_MHPMCOUNTERS=1"
set TOP_ELAB ${TOP}_[string map {= "" , _} $PARAMS]

if {[info exists NETLIST]} {
    if {![info exists SVF]} { error "Com NETLIST, informe também o SVF da mesma rodada" }
    set NETLIST [file normalize $NETLIST]
    set SVF     [file normalize $SVF]
} else {
    if {![info exists SYN_RUN]} {
        error "Informe a netlist: -x \"set VT hvt; set NETLIST runs/<rodada>/outputs/cv32e40p_top_syn.v; set SVF runs/<rodada>/cv32e40p.svf\" (ou SYN_RUN para as rodadas syn_*)"
    }
    set SYN_RUN [file normalize $SYN_RUN]
    set NETLIST $SYN_RUN/${TOP}_syn.v
    set SVF     $SYN_RUN/cv32e40p.svf
}
set RUN_DIR $REPO/runs/fm_${VT}_[clock format [clock seconds] -format %Y%m%d-%H%M%S]
set RPT     $RUN_DIR/rpt

foreach f [concat $DBS [list $FLIST $NETLIST $SVF]] {
    if {![file exists $f]} { error "Arquivo não encontrado: $f" }
}
if {![string match *clock_gate_saed32* [exec cat $FLIST]]} {
    error "A filelist não é a de síntese. Rode antes: scripts/gen_filelist.sh --synthesis"
}
file mkdir $RPT
puts "### Formality: $NETLIST (SVF $SVF) -> $RUN_DIR"

set synopsys_auto_setup true
set_svf $SVF

foreach _db $DBS { read_db -tech $_db }

set DEFS SYNTHESIS
if {$VT eq "lvt"} { lappend DEFS VT_LVT }
if {$VT eq "hvt"} { lappend DEFS VT_HVT }
read_sverilog -r -libname WORK -define $DEFS -vcs "-f $FLIST"
set_top r:/WORK/$TOP -parameter $PARAMS

read_verilog -i -libname WORK $NETLIST
set_top i:/WORK/$TOP_ELAB

match
report_unmatched_points > $RPT/unmatched.rpt
verify
report_status          > $RPT/status.rpt
report_failing_points  > $RPT/failing.rpt
report_aborted_points  > $RPT/aborted.rpt

set _st [exec cat $RPT/status.rpt]
if {[string match "*Verification SUCCEEDED*" $_st]} {
    puts "### Formality: SUCCEEDED. Relatórios em $RPT"
    exit 0
}
puts "### Formality: NÃO PASSOU. Veja $RPT/status.rpt e failing.rpt"
exit 1
