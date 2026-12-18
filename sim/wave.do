# wave.do : waveform layout for the video

onerror {resume}
quietly WaveActivateNextPane {} 0
delete wave *

set TB  /tb_bus_system
set DUT /tb_bus_system/dut

# ---------------------------------------------------------------- Test
add wave -noupdate -divider -height 24 "TEST"
add wave -noupdate -label clk   $TB/clk
add wave -noupdate -label rst   $TB/rst
add wave -noupdate -label phase -color Gold $TB/phase

# ---------------------------------------------------------------- Master 0
add wave -noupdate -divider -height 24 "MASTER 0"
add wave -noupdate -expand -group "Master 0" -label start -color Cyan $TB/m0_start
add wave -noupdate -group "Master 0" -label we                       $TB/m0_we
add wave -noupdate -group "Master 0" -label addr  -radix hexadecimal $TB/m0_addr
add wave -noupdate -group "Master 0" -label wdata -radix hexadecimal $TB/m0_wdata
add wave -noupdate -group "Master 0" -label state                    $DUT/u_m0/state
add wave -noupdate -group "Master 0" -label req   -color Orange      $DUT/req(0)
add wave -noupdate -group "Master 0" -label gnt   -color Green       $DUT/gnt(0)
add wave -noupdate -group "Master 0" -label done  -color Cyan        $TB/m0_done
add wave -noupdate -group "Master 0" -label rdata -radix hexadecimal $TB/m0_rdata
add wave -noupdate -group "Master 0" -label err   -color Red         $TB/m0_err

# ---------------------------------------------------------------- Master 1
add wave -noupdate -divider -height 24 "MASTER 1"
add wave -noupdate -expand -group "Master 1" -label start -color Magenta $TB/m1_start
add wave -noupdate -group "Master 1" -label we                       $TB/m1_we
add wave -noupdate -group "Master 1" -label addr  -radix hexadecimal $TB/m1_addr
add wave -noupdate -group "Master 1" -label wdata -radix hexadecimal $TB/m1_wdata
add wave -noupdate -group "Master 1" -label state                    $DUT/u_m1/state
add wave -noupdate -group "Master 1" -label req   -color Orange      $DUT/req(1)
add wave -noupdate -group "Master 1" -label gnt   -color Green       $DUT/gnt(1)
add wave -noupdate -group "Master 1" -label done  -color Magenta     $TB/m1_done
add wave -noupdate -group "Master 1" -label rdata -radix hexadecimal $TB/m1_rdata
add wave -noupdate -group "Master 1" -label err   -color Red         $TB/m1_err

# ---------------------------------------------------------------- Arbiter
add wave -noupdate -divider -height 24 "ARBITER"
add wave -noupdate -label "req (M1 M0)" -color Orange $DUT/u_arb/req
add wave -noupdate -label "gnt (M1 M0)" -color Green  $DUT/u_arb/gnt
add wave -noupdate -label "bus owner"   -radix unsigned $DUT/u_arb/owner
add wave -noupdate -label "bus busy"    $DUT/u_arb/busy

# ---------------------------------------------------------------- Shared bus
add wave -noupdate -divider -height 24 "SHARED BUS"
add wave -noupdate -label valid  -color Yellow       $DUT/u_ic/bus_valid
add wave -noupdate -label we                         $DUT/u_ic/bus_we
add wave -noupdate -label addr   -radix hexadecimal  $DUT/u_ic/bus_addr
add wave -noupdate -label wdata  -radix hexadecimal  $DUT/u_ic/bus_wdata
add wave -noupdate -label ready  -color Yellow       $DUT/u_ic/bus_ready
add wave -noupdate -label rdata  -radix hexadecimal  $DUT/u_ic/bus_rdata
add wave -noupdate -label err    -color Red          $DUT/u_ic/bus_err

# ---------------------------------------------------------------- Decoder / slaves
add wave -noupdate -divider -height 24 "DECODER / SLAVES"
add wave -noupdate -label "selected slave (3 = none)" -radix unsigned $DUT/u_ic/slave_idx
add wave -noupdate -label "sel RAM0" $DUT/s_sel(0)
add wave -noupdate -label "sel RAM1" $DUT/s_sel(1)
add wave -noupdate -label "sel GPIO" $DUT/s_sel(2)
add wave -noupdate -label "ready RAM0 (0 wait)"  $DUT/s_ready(0)
add wave -noupdate -label "ready RAM1 (1 wait)"  $DUT/s_ready(1)
add wave -noupdate -label "ready GPIO (2 waits)" $DUT/s_ready(2)

# ---------------------------------------------------------------- GPIO pins
add wave -noupdate -divider -height 24 "GPIO PINS"
add wave -noupdate -label leds     -radix binary      -color "Spring Green" $TB/leds
add wave -noupdate -label switches -radix hexadecimal $TB/switches

TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 200
configure wave -valuecolwidth 80
configure wave -signalnamewidth 1
configure wave -timelineunits ns
update
