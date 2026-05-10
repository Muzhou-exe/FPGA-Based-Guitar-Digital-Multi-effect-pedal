## =========================================================
## Basys3 + Pmod I2S2 (JA) + Pmod1331 / SSD1331 OLED (JC)
## + VGA + all 16 switches + all 16 LEDs
## =========================================================

## =========================================================
## 1) System Clock
## =========================================================
set_property PACKAGE_PIN W5 [get_ports CLK100MHZ]
set_property IOSTANDARD LVCMOS33 [get_ports CLK100MHZ]
create_clock -add -name sys_clk_pin -period 10.000 [get_ports CLK100MHZ]

## =========================================================
## 2) Push Buttons
## =========================================================
set_property PACKAGE_PIN U18 [get_ports btnC]
set_property IOSTANDARD LVCMOS33 [get_ports btnC]

set_property PACKAGE_PIN T18 [get_ports btnU]
set_property IOSTANDARD LVCMOS33 [get_ports btnU]

set_property PACKAGE_PIN U17 [get_ports btnD]
set_property IOSTANDARD LVCMOS33 [get_ports btnD]

set_property PACKAGE_PIN W19 [get_ports btnL]
set_property IOSTANDARD LVCMOS33 [get_ports btnL]

set_property PACKAGE_PIN T17 [get_ports btnR]
set_property IOSTANDARD LVCMOS33 [get_ports btnR]

## =========================================================
## 3) Switches (all 16)
## =========================================================
set_property -dict {PACKAGE_PIN V17 IOSTANDARD LVCMOS33} [get_ports {sw[0]}]
set_property -dict {PACKAGE_PIN V16 IOSTANDARD LVCMOS33} [get_ports {sw[1]}]
set_property -dict {PACKAGE_PIN W16 IOSTANDARD LVCMOS33} [get_ports {sw[2]}]
set_property -dict {PACKAGE_PIN W17 IOSTANDARD LVCMOS33} [get_ports {sw[3]}]
set_property -dict {PACKAGE_PIN W15 IOSTANDARD LVCMOS33} [get_ports {sw[4]}]
set_property -dict {PACKAGE_PIN V15 IOSTANDARD LVCMOS33} [get_ports {sw[5]}]
set_property -dict {PACKAGE_PIN W14 IOSTANDARD LVCMOS33} [get_ports {sw[6]}]
set_property -dict {PACKAGE_PIN W13 IOSTANDARD LVCMOS33} [get_ports {sw[7]}]
set_property -dict {PACKAGE_PIN V2  IOSTANDARD LVCMOS33} [get_ports {sw[8]}]
set_property -dict {PACKAGE_PIN T3  IOSTANDARD LVCMOS33} [get_ports {sw[9]}]
set_property -dict {PACKAGE_PIN T2  IOSTANDARD LVCMOS33} [get_ports {sw[10]}]
set_property -dict {PACKAGE_PIN R3  IOSTANDARD LVCMOS33} [get_ports {sw[11]}]
set_property -dict {PACKAGE_PIN W2  IOSTANDARD LVCMOS33} [get_ports {sw[12]}]
set_property -dict {PACKAGE_PIN U1  IOSTANDARD LVCMOS33} [get_ports {sw[13]}]
set_property -dict {PACKAGE_PIN T1  IOSTANDARD LVCMOS33} [get_ports {sw[14]}]
set_property -dict {PACKAGE_PIN R2  IOSTANDARD LVCMOS33} [get_ports {sw[15]}]

## =========================================================
## 4) LEDs (all 16)
## =========================================================
set_property -dict {PACKAGE_PIN U16 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN E19 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN U19 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN V19 IOSTANDARD LVCMOS33} [get_ports {led[3]}]
set_property -dict {PACKAGE_PIN W18 IOSTANDARD LVCMOS33} [get_ports {led[4]}]
set_property -dict {PACKAGE_PIN U15 IOSTANDARD LVCMOS33} [get_ports {led[5]}]
set_property -dict {PACKAGE_PIN U14 IOSTANDARD LVCMOS33} [get_ports {led[6]}]
set_property -dict {PACKAGE_PIN V14 IOSTANDARD LVCMOS33} [get_ports {led[7]}]
set_property -dict {PACKAGE_PIN V13 IOSTANDARD LVCMOS33} [get_ports {led[8]}]
set_property -dict {PACKAGE_PIN V3  IOSTANDARD LVCMOS33} [get_ports {led[9]}]
set_property -dict {PACKAGE_PIN W3  IOSTANDARD LVCMOS33} [get_ports {led[10]}]
set_property -dict {PACKAGE_PIN U3  IOSTANDARD LVCMOS33} [get_ports {led[11]}]
set_property -dict {PACKAGE_PIN P3  IOSTANDARD LVCMOS33} [get_ports {led[12]}]
set_property -dict {PACKAGE_PIN N3  IOSTANDARD LVCMOS33} [get_ports {led[13]}]
set_property -dict {PACKAGE_PIN P1  IOSTANDARD LVCMOS33} [get_ports {led[14]}]
set_property -dict {PACKAGE_PIN L1  IOSTANDARD LVCMOS33} [get_ports {led[15]}]

## =========================================================
## 5) Pmod JA -> Pmod I2S2
## =========================================================
set_property PACKAGE_PIN J1 [get_ports tx_mclk]
set_property IOSTANDARD LVCMOS33 [get_ports tx_mclk]

set_property PACKAGE_PIN L2 [get_ports tx_lrck]
set_property IOSTANDARD LVCMOS33 [get_ports tx_lrck]

set_property PACKAGE_PIN J2 [get_ports tx_sclk]
set_property IOSTANDARD LVCMOS33 [get_ports tx_sclk]

set_property PACKAGE_PIN G2 [get_ports tx_data]
set_property IOSTANDARD LVCMOS33 [get_ports tx_data]

set_property PACKAGE_PIN H1 [get_ports rx_mclk]
set_property IOSTANDARD LVCMOS33 [get_ports rx_mclk]

set_property PACKAGE_PIN K2 [get_ports rx_lrck]
set_property IOSTANDARD LVCMOS33 [get_ports rx_lrck]

set_property PACKAGE_PIN H2 [get_ports rx_sclk]
set_property IOSTANDARD LVCMOS33 [get_ports rx_sclk]

set_property PACKAGE_PIN G3 [get_ports rx_data]
set_property IOSTANDARD LVCMOS33 [get_ports rx_data]

## =========================================================
## 6) Pmod JC -> SSD1331 RGB OLED
## =========================================================
set_property PACKAGE_PIN K17 [get_ports oled_cs]
set_property IOSTANDARD LVCMOS33 [get_ports oled_cs]

set_property PACKAGE_PIN M18 [get_ports oled_mosi]
set_property IOSTANDARD LVCMOS33 [get_ports oled_mosi]

set_property PACKAGE_PIN P18 [get_ports oled_sclk]
set_property IOSTANDARD LVCMOS33 [get_ports oled_sclk]

set_property PACKAGE_PIN L17 [get_ports oled_dc]
set_property IOSTANDARD LVCMOS33 [get_ports oled_dc]

set_property PACKAGE_PIN M19 [get_ports oled_res]
set_property IOSTANDARD LVCMOS33 [get_ports oled_res]

set_property PACKAGE_PIN P17 [get_ports oled_vccen]
set_property IOSTANDARD LVCMOS33 [get_ports oled_vccen]

set_property PACKAGE_PIN R18 [get_ports oled_pmoden]
set_property IOSTANDARD LVCMOS33 [get_ports oled_pmoden]

# Reduce OLED I/O switching noise (default: DRIVE 12, FAST slew)
set_property SLEW SLOW [get_ports {oled_cs oled_mosi oled_sclk oled_dc oled_res oled_vccen oled_pmoden}]
set_property DRIVE 4   [get_ports {oled_cs oled_mosi oled_sclk oled_dc oled_res oled_vccen oled_pmoden}]

## =========================================================
## 7) VGA (Basys3 built-in connector)
## =========================================================
set_property -dict {PACKAGE_PIN G19 IOSTANDARD LVCMOS33} [get_ports {vga_r[0]}]
set_property -dict {PACKAGE_PIN H19 IOSTANDARD LVCMOS33} [get_ports {vga_r[1]}]
set_property -dict {PACKAGE_PIN J19 IOSTANDARD LVCMOS33} [get_ports {vga_r[2]}]
set_property -dict {PACKAGE_PIN N19 IOSTANDARD LVCMOS33} [get_ports {vga_r[3]}]
set_property -dict {PACKAGE_PIN J17 IOSTANDARD LVCMOS33} [get_ports {vga_g[0]}]
set_property -dict {PACKAGE_PIN H17 IOSTANDARD LVCMOS33} [get_ports {vga_g[1]}]
set_property -dict {PACKAGE_PIN G17 IOSTANDARD LVCMOS33} [get_ports {vga_g[2]}]
set_property -dict {PACKAGE_PIN D17 IOSTANDARD LVCMOS33} [get_ports {vga_g[3]}]
set_property -dict {PACKAGE_PIN N18 IOSTANDARD LVCMOS33} [get_ports {vga_b[0]}]
set_property -dict {PACKAGE_PIN L18 IOSTANDARD LVCMOS33} [get_ports {vga_b[1]}]
set_property -dict {PACKAGE_PIN K18 IOSTANDARD LVCMOS33} [get_ports {vga_b[2]}]
set_property -dict {PACKAGE_PIN J18 IOSTANDARD LVCMOS33} [get_ports {vga_b[3]}]
set_property -dict {PACKAGE_PIN P19 IOSTANDARD LVCMOS33} [get_ports vga_hs]
set_property -dict {PACKAGE_PIN R19 IOSTANDARD LVCMOS33} [get_ports vga_vs]

## =========================================================
## 8) PS/2 Mouse (USB-HID port on Basys3)
## =========================================================
set_property -dict {PACKAGE_PIN C17 IOSTANDARD LVCMOS33 PULLUP true} [get_ports ps2_clk]
set_property -dict {PACKAGE_PIN B17 IOSTANDARD LVCMOS33 PULLUP true} [get_ports ps2_data]

## =========================================================
## 9) Basys3 config voltage
## =========================================================
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

## =========================================================
## NOTE: Timing constraints are in timing_impl.xdc
##       (must be set to USED_IN_SYNTHESIS = false)
## =========================================================
