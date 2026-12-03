proc bloco {id} {
    set etapa [lindex [split $id .] 0]
    set achados [glob -nocomplain tool_data/fc/0${etapa}_*.tcl]
    if {[llength $achados] != 1} {
        error "Nao achei o script da etapa $etapa. O fc_shell precisa ser aberto na pasta ~/cv32e40p-asic-flow."
    }
    set arquivo [lindex $achados 0]
    set fh [open $arquivo r]
    set dentro 0
    set linhas {}
    while {[gets $fh l] >= 0} {
        if {[regexp {^### BLOCO (\S+)} $l -> b]} {
            if {$dentro} { break }
            set dentro [expr {$b eq $id}]
            continue
        }
        if {$dentro} { lappend linhas $l }
    }
    close $fh
    if {[llength $linhas] == 0} { error "O bloco $id nao existe em $arquivo." }
    set tmp /tmp/bloco_[pid]_[string map {. _} $id].tcl
    set out [open $tmp w]
    puts $out [join $linhas \n]
    close $out
    puts "\n========== $arquivo - bloco $id ==========\n"
    uplevel #0 [list source -echo -verbose $tmp]
    puts "\n========== fim do bloco $id ==========\n"
}
puts "Comando 'bloco' carregado. Exemplo: bloco 1.1"
