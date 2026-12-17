# Nexys 4 DDR (Artix-7 XC7A100T-1CSG324C): ograniczenia dla etapu 1 (obiekt bez SPI)
# Piny wg pliku Digilent Nexys-4-DDR-Master.xdc: sprawdz z nim przed pierwszym programowaniem.

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

# zegar 100 MHz
set_property -dict { PACKAGE_PIN E3  IOSTANDARD LVCMOS33 } [get_ports clk100]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk100]

# --- czasy: obiekt liczy jedna probke co 256 impulsow clock enable ---
# Impulsy ce pojawiaja sie co 47 lub 48 taktow 100 MHz. Wszystkie rejestry obiektu (u_plant) i rejestr
# tb_ce zmieniaja sie tylko na ce, wiec sciezki miedzy nimi maja co najmniej 47 taktow (470 ns).
# (bez polecenia concat: pliki XDC go nie obsluguja i Vivado pomijalo wtedy obie linie)
# migawka SPI (u_spi/snap_frame) i licznik u_spi/seq tez zmieniaja sie tylko na impulsie ce_out
set src_regs [get_cells -hierarchical -filter {(NAME =~ u_plant/* || NAME =~ tb_ce_* || NAME =~ u_spi/seq_reg*) && REF_NAME =~ FD*}]
set dst_regs [get_cells -hierarchical -filter {(NAME =~ u_plant/* || NAME =~ v_disp_reg* || NAME =~ w_disp_reg* || NAME =~ u_spi/snap_frame_reg*) && REF_NAME =~ FD*}]
set_multicycle_path -setup 47 -from $src_regs -to $dst_regs
set_multicycle_path -hold  46 -from $src_regs -to $dst_regs

# przycisk CPU RESET (aktywny niski)
set_property -dict { PACKAGE_PIN C12 IOSTANDARD LVCMOS33 } [get_ports cpu_resetn]

# przelaczniki SW0..SW3
set_property -dict { PACKAGE_PIN J15 IOSTANDARD LVCMOS33 } [get_ports {sw[0]}]
set_property -dict { PACKAGE_PIN L16 IOSTANDARD LVCMOS33 } [get_ports {sw[1]}]
set_property -dict { PACKAGE_PIN M13 IOSTANDARD LVCMOS33 } [get_ports {sw[2]}]
set_property -dict { PACKAGE_PIN R15 IOSTANDARD LVCMOS33 } [get_ports {sw[3]}]

# przycisk BTNL (przelaczanie wyswietlanej wielkosci)
set_property -dict { PACKAGE_PIN P17 IOSTANDARD LVCMOS33 } [get_ports btnl]

# wyswietlacz 7-segmentowy: segmenty CA..CG (aktywne niskie), kropka DP i anody AN0..AN7 (aktywne niskie)
set_property -dict { PACKAGE_PIN T10 IOSTANDARD LVCMOS33 } [get_ports {seg[0]}]
set_property -dict { PACKAGE_PIN R10 IOSTANDARD LVCMOS33 } [get_ports {seg[1]}]
set_property -dict { PACKAGE_PIN K16 IOSTANDARD LVCMOS33 } [get_ports {seg[2]}]
set_property -dict { PACKAGE_PIN K13 IOSTANDARD LVCMOS33 } [get_ports {seg[3]}]
set_property -dict { PACKAGE_PIN P15 IOSTANDARD LVCMOS33 } [get_ports {seg[4]}]
set_property -dict { PACKAGE_PIN T11 IOSTANDARD LVCMOS33 } [get_ports {seg[5]}]
set_property -dict { PACKAGE_PIN L18 IOSTANDARD LVCMOS33 } [get_ports {seg[6]}]
set_property -dict { PACKAGE_PIN H15 IOSTANDARD LVCMOS33 } [get_ports dp]
set_property -dict { PACKAGE_PIN J17 IOSTANDARD LVCMOS33 } [get_ports {an[0]}]
set_property -dict { PACKAGE_PIN J18 IOSTANDARD LVCMOS33 } [get_ports {an[1]}]
set_property -dict { PACKAGE_PIN T9  IOSTANDARD LVCMOS33 } [get_ports {an[2]}]
set_property -dict { PACKAGE_PIN J14 IOSTANDARD LVCMOS33 } [get_ports {an[3]}]
set_property -dict { PACKAGE_PIN P14 IOSTANDARD LVCMOS33 } [get_ports {an[4]}]
set_property -dict { PACKAGE_PIN T14 IOSTANDARD LVCMOS33 } [get_ports {an[5]}]
set_property -dict { PACKAGE_PIN K2  IOSTANDARD LVCMOS33 } [get_ports {an[6]}]
set_property -dict { PACKAGE_PIN U13 IOSTANDARD LVCMOS33 } [get_ports {an[7]}]

# SPI (slave) na zlaczu Pmod JA: JA1 = CS, JA2 = MOSI, JA3 = MISO, JA4 = SCLK  (3,3 V)
# Piny sprawdz z Nexys-4-DDR-Master.xdc. CS ma pull-up (stan nieaktywny), SCLK i MOSI pull-down.
set_property -dict { PACKAGE_PIN C17 IOSTANDARD LVCMOS33 PULLTYPE PULLUP   } [get_ports spi_cs_n]
set_property -dict { PACKAGE_PIN D18 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN } [get_ports spi_mosi]
set_property -dict { PACKAGE_PIN E18 IOSTANDARD LVCMOS33 } [get_ports spi_miso]
set_property -dict { PACKAGE_PIN G17 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN } [get_ports spi_sclk]
# wejscia asynchroniczne (SPI, przelaczniki, przyciski) sa synchronizowane w logice, wyjscia nie sa ograniczane czasowo
set_false_path -from [get_ports {spi_sclk spi_cs_n spi_mosi sw[*] btnl cpu_resetn}]
set_false_path -to   [get_ports {spi_miso led[*] seg[*] dp an[*]}]

# diody LED0..LED15
set_property -dict { PACKAGE_PIN H17 IOSTANDARD LVCMOS33 } [get_ports {led[0]}]
set_property -dict { PACKAGE_PIN K15 IOSTANDARD LVCMOS33 } [get_ports {led[1]}]
set_property -dict { PACKAGE_PIN J13 IOSTANDARD LVCMOS33 } [get_ports {led[2]}]
set_property -dict { PACKAGE_PIN N14 IOSTANDARD LVCMOS33 } [get_ports {led[3]}]
set_property -dict { PACKAGE_PIN R18 IOSTANDARD LVCMOS33 } [get_ports {led[4]}]
set_property -dict { PACKAGE_PIN V17 IOSTANDARD LVCMOS33 } [get_ports {led[5]}]
set_property -dict { PACKAGE_PIN U17 IOSTANDARD LVCMOS33 } [get_ports {led[6]}]
set_property -dict { PACKAGE_PIN U16 IOSTANDARD LVCMOS33 } [get_ports {led[7]}]
set_property -dict { PACKAGE_PIN V16 IOSTANDARD LVCMOS33 } [get_ports {led[8]}]
set_property -dict { PACKAGE_PIN T15 IOSTANDARD LVCMOS33 } [get_ports {led[9]}]
set_property -dict { PACKAGE_PIN U14 IOSTANDARD LVCMOS33 } [get_ports {led[10]}]
set_property -dict { PACKAGE_PIN T16 IOSTANDARD LVCMOS33 } [get_ports {led[11]}]
set_property -dict { PACKAGE_PIN V15 IOSTANDARD LVCMOS33 } [get_ports {led[12]}]
set_property -dict { PACKAGE_PIN V14 IOSTANDARD LVCMOS33 } [get_ports {led[13]}]
set_property -dict { PACKAGE_PIN V12 IOSTANDARD LVCMOS33 } [get_ports {led[14]}]
set_property -dict { PACKAGE_PIN V11 IOSTANDARD LVCMOS33 } [get_ports {led[15]}]
