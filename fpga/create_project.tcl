# Tworzy projekt Vivado dla Nexys 4 DDR (etap 1: obiekt bez SPI), uruchamia synteze i implementacje.
# Uruchom w konsoli Tcl Vivado:   source fpga/create_project.tcl
# albo z linii polecen:           vivado -mode batch -source fpga/create_project.tcl

set root    [file dirname [file normalize [info script]]]
set hdl_dir "$root/hdl"
set proj    "$root/vivado"

create_project abs_nexys4ddr $proj -part xc7a100tcsg324-1 -force

# zrodla z HDL Codera (bez testbencha) + nakladka
set src [list]
foreach f [glob -nocomplain "$hdl_dir/*.v"] {
    if {![string match "*_tb.v" $f]} { lappend src $f }
}
lappend src "$root/abs_top.v"
lappend src "$root/spi_slave.v"
add_files -norecurse $src
add_files -fileset constrs_1 -norecurse "$root/nexys4ddr.xdc"
set_property top abs_top [current_fileset]
update_compile_order -fileset sources_1

# synteza i implementacja
launch_runs synth_1 -jobs 4
wait_on_run synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1

# raporty
open_run impl_1
report_utilization    -file "$root/raport_zasoby.txt"
report_timing_summary -file "$root/raport_czasy.txt" -max_paths 10
puts "Gotowe. Bitstream: $proj/abs_nexys4ddr.runs/impl_1/abs_top.bit"
puts "Raporty: $root/raport_zasoby.txt, $root/raport_czasy.txt"
