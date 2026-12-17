function [ok, seq, tb_f, tb_r] = spi_unpack_mosi(f)
% Rozpakowanie ramki MOSI (16 bajtow), tak zrobi FPGA; tu do testow po stronie PC.
ok  = (f(1) == uint8(hex2dec('A5'))) && (f(7) == crc8_calc(f(1:6)));
seq = f(2);
tb_f = single(0); tb_r = single(0);
if ok
    tb_f = single(double(bitor(bitshift(uint16(f(3)), 8), uint16(f(4)))) / 8);
    tb_r = single(double(bitor(bitshift(uint16(f(5)), 8), uint16(f(6)))) / 8);
end
end
