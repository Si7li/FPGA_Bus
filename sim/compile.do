# compile.do : compile all VHDL files into the "work" library
# (run from the sim/ directory)

if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work

vcom -2008 -work work ../src/bus_pkg.vhd
vcom -2008 -work work ../src/bus_arbiter.vhd
vcom -2008 -work work ../src/bus_master.vhd
vcom -2008 -work work ../src/bus_interconnect.vhd
vcom -2008 -work work ../src/ram_slave.vhd
vcom -2008 -work work ../src/gpio_slave.vhd
vcom -2008 -work work ../src/bus_system.vhd
vcom -2008 -work work ../tb/tb_bus_system.vhd
