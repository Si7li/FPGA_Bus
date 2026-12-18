# simulate.do : use AFTER "Compile > Compile All" in the ModelSim project.
# Loads the testbench, opens the prepared waveform and runs the test.
# In the Transcript type:  do simulate.do

transcript on
vsim -voptargs=+acc work.tb_bus_system
do wave.do
run -all
wave zoom full
