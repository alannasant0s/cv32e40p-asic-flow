set VT          hvt
if {![info exists VT_EXTRA]} { set VT_EXTRA {} }
set DESIGN      cv32e40p_top
set PARAMS      "COREV_PULP=0,COREV_CLUSTER=0,FPU=0,ZFINX=0,NUM_MHPMCOUNTERS=1"
set DESIGN_ELAB ${DESIGN}_[string map {= "" , _} $PARAMS]

set CLK_PERIOD  8.0

set PRJT_BASE   [pwd]
set NDM_DIR     $PRJT_BASE/ndm_lib
set FLIST       $PRJT_BASE/tool_data/vcs/flist_rtl.f
set SDC         $PRJT_BASE/constraints/cv32e40p_baseline.sdc
if {![info exists RUN_DIR]} {
    set RUN_DIR $PRJT_BASE/runs/pnr_${VT}_[clock format [clock seconds] -format %Y%m%d-%H%M%S]
}
set RPT_DIR     $RUN_DIR/rpt
set OUT_DIR     $RUN_DIR/outputs
file mkdir $RPT_DIR $OUT_DIR

set TECH_FILE         $PRJT_BASE/tech/saed32nm_1p9m.tf
set REFERENCE_LIBRARY {}
set GDS_CELULAS       {}
foreach _v [concat $VT $VT_EXTRA] {
    lappend REFERENCE_LIBRARY $NDM_DIR/saed32${_v}_c.ndm
    lappend GDS_CELULAS $PRJT_BASE/tech/saed32nm_${_v}_oa.gds
}
set TLUPLUS_MAX_FILE  $PRJT_BASE/tech/saed32nm_1p9m_Cmax.tluplus
set TLUPLUS_TYP_FILE  $PRJT_BASE/tech/saed32nm_1p9m_nominal.tluplus
set TLUPLUS_MIN_FILE  $PRJT_BASE/tech/saed32nm_1p9m_Cmin.tluplus
set TLUPLUS_MAP_FILE  $PRJT_BASE/tech/saed32nm_tf_itf_tluplus.map

set POWER_NET             VDD
set GROUND_NET            VSS
set STD_CELLS_POWER_PIN   VDD
set STD_CELLS_GROUND_PIN  VSS

set TIE_HIGH       TIEH_HVT
set TIE_LOW        TIEL_HVT
set DELAY_CELLS    "DELLN3X2_HVT DELLN2X2_HVT DELLN1X2_HVT"
set FILLER_CELLS   "SHFILL128_HVT SHFILL64_HVT SHFILL3_HVT SHFILL2_HVT SHFILL1_HVT"
set DECAP_CELLS    DCAP_HVT
set ANTENNA_DIODES ANTENNA_HVT
set CLOCK_GATE     CGLPPRX2_HVT

proc qor_resumo {{arquivo ""}} {
    redirect -variable txt {report_qor -summary -significant_digits 3}
    set linhas {}
    foreach l [split $txt "\n"] {
        if {![regexp {^Design\s+\((Setup|Hold)\)} $l]} { lappend linhas $l }
    }
    set txt [join $linhas "\n"]
    if {$arquivo eq ""} { puts $txt } else { set f [open $arquivo w]; puts $f $txt; close $f }
}

puts "### 00_tech_setup: família $VT, clock ${CLK_PERIOD} ns, rodada $RUN_DIR"
