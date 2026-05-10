# =====================================================================
# create_project.tcl
#
# Rebuild the Vivado project for the FPGA guitar multi-effect pedal.
#
# Usage (from the repository root):
#   vivado -mode batch -source vivado/create_project.tcl
#
# Or from inside Vivado:
#   source vivado/create_project.tcl
# =====================================================================

# Locate repo root (parent of this script's directory)
set script_path [file normalize [info script]]
set vivado_dir  [file dirname $script_path]
set repo_root   [file normalize [file join $vivado_dir ".."]]

set proj_name "guitar_pedal"
set proj_dir  [file join $repo_root "vivado_project"]
set part      "xc7a35tcpg236-1"  ;# Basys3
set top_module "top"

# Recursive Verilog file search
proc rglob {dir pattern} {
    set result [list]
    foreach f [glob -nocomplain -directory $dir $pattern] {
        lappend result $f
    }
    foreach d [glob -nocomplain -directory $dir -type d *] {
        set result [concat $result [rglob $d $pattern]]
    }
    return $result
}

# Create / overwrite project
if {[file exists $proj_dir]} {
    puts "INFO: Removing existing $proj_dir"
    file delete -force $proj_dir
}
create_project $proj_name $proj_dir -part $part -force
set_property target_language Verilog [current_project]

# Add Verilog sources
set rtl_root [file join $repo_root "rtl"]
set rtl_files [rglob $rtl_root *.v]
puts "INFO: Adding [llength $rtl_files] RTL files"
add_files -fileset sources_1 $rtl_files
set_property top $top_module [get_filesets sources_1]

# Add IP cores
set ip_root [file join $repo_root "ip"]
foreach xci [glob -nocomplain [file join $ip_root *.xci]] {
    puts "INFO: Adding IP [file tail $xci]"
    read_ip $xci
}

# Add constraints
set xdc_root [file join $repo_root "constraints"]
foreach xdc [glob -nocomplain [file join $xdc_root *.xdc]] {
    add_files -fileset constrs_1 $xdc
}

# Generate IP outputs
foreach ip [get_ips] {
    generate_target all [get_files [get_property IP_FILE $ip]]
}

update_compile_order -fileset sources_1

puts ""
puts "============================================================"
puts " Project created at: $proj_dir"
puts " Top module        : $top_module"
puts " To build bitstream: launch_runs impl_1 -to_step write_bitstream"
puts "============================================================"
