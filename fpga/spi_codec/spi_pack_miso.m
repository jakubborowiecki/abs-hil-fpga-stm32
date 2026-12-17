function f = spi_pack_miso(seq, v_acc, v_car, w_f, mu_f, w_r, mu_r)
% Ramka FPGA -> STM32 (MISO), 16 bajtow, bajt starszy pierwszy (big-endian):
%  0: 0x5A | 1: nr sekwencji | 2-3: v_acc sfix16_En11 | 4-5: v_car ufix16_En10
%  6-7: w_f ufix16_En8 | 8-9: mu_f sfix16_En14 | 10-11: w_r ufix16_En8
%  12-13: mu_r sfix16_En14 | 14: CRC8 bajtow 0..13 | 15: wypelnienie 0
% Funkcja odtwarza po stronie PC to, co robi FPGA (np. do testow). Nadaje sie do bloku MATLAB Function.
r_vacc = int16(round(double(v_acc) * 2^11));
r_vcar = uint16(round(double(v_car) * 2^10));
r_wf   = uint16(round(double(w_f)   * 2^8));
r_muf  = int16(round(double(mu_f)   * 2^14));
r_wr   = uint16(round(double(w_r)   * 2^8));
r_mur  = int16(round(double(mu_r)   * 2^14));

f = zeros(16, 1, 'uint8');
f(1)     = uint8(hex2dec('5A'));
f(2)     = uint8(seq);
f(3:4)   = be16(typecast(r_vacc, 'uint16'));
f(5:6)   = be16(r_vcar);
f(7:8)   = be16(r_wf);
f(9:10)  = be16(typecast(r_muf, 'uint16'));
f(11:12) = be16(r_wr);
f(13:14) = be16(typecast(r_mur, 'uint16'));
f(15)    = crc8_calc(f(1:14));
f(16)    = uint8(0);
end

function b = be16(x)
b = uint8([bitshift(x, -8); bitand(x, uint16(255))]);
end
