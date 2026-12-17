function f = spi_pack_mosi(seq, tb_f, tb_r)
% Ramka STM32 -> FPGA (MOSI), 16 bajtow, big-endian (do bloku MATLAB Function):
%  0: 0xA5 | 1: nr sekwencji | 2-3: tb_f ufix16_En3 | 4-5: tb_r ufix16_En3
%  6: CRC8 bajtow 0..5 | 7..15: wypelnienie 0
% TB jest obcinane do 0 ... 8191.875 N*m (zakres typu ufix16_En3 na wejsciu obiektu).
rf = uint16(round(min(max(double(tb_f), 0), 8191.875) * 8));
rr = uint16(round(min(max(double(tb_r), 0), 8191.875) * 8));

f = zeros(16, 1, 'uint8');
f(1) = uint8(hex2dec('A5'));
f(2) = uint8(seq);
f(3) = uint8(bitshift(rf, -8));  f(4) = uint8(bitand(rf, uint16(255)));
f(5) = uint8(bitshift(rr, -8));  f(6) = uint8(bitand(rr, uint16(255)));
f(7) = crc8_calc(f(1:6));
end
