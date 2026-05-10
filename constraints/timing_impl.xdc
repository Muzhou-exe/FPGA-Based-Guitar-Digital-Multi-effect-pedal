## timing_impl.xdc - Implementation only (USED_IN_SYNTHESIS = false)
##
## THE one constraint that protects audio quality.
## sys_clk_pin (100 MHz buttons/reset) and clk_out1_clk_wiz_0
## (12.288 MHz audio) are treated as asynchronous - all cross-domain
## paths go through sync_bits or static-after-reset signals.
##
set_clock_groups -asynchronous \
    -group [get_clocks sys_clk_pin] \
    -group [get_clocks clk_out1_clk_wiz_0]
