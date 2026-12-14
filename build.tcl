cd [file dirname [file normalize [info script]]]
create_project -force puzzle build/puzzle -part xc7a35tcsg324-1
add_files {rtl/game.v rtl/top.v}
add_files -fileset constrs_1 ego1.xdc
set_property top top [current_fileset]
if {[file exists sim/tb.sv]} {
    add_files -fileset sim_1 sim/tb.sv
    set_property top tb [get_filesets sim_1]
    set_property xsim.simulate.runtime all [get_filesets sim_1]
}
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
open_run impl_1
report_timing_summary -file build/timing.txt
report_utilization -file build/utilization.txt
if {[get_property SLACK [get_timing_paths -max_paths 1]] < 0} {error "Timing failed"}
file copy -force build/puzzle/puzzle.runs/impl_1/top.bit puzzle.bit
