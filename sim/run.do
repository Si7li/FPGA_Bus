# run.do : compile, load the testbench, show the waves and run.
# In ModelSim:  File > Change Directory... (choose the sim/ folder)
#               then type in the Transcript:  do run.do

transcript on
do compile.do

vsim -voptargs=+acc work.tb_bus_system
do wave.do

run -all
wave zoom full
