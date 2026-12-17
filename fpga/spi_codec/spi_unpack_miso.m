function [ok, seq, v_acc, v_car, w_f, mu_f, w_r, mu_r] = spi_unpack_miso(f)
% Rozpakowanie ramki MISO (16 bajtow) po stronie STM32 (do bloku MATLAB Function).
% ok = true tylko gdy naglowek 0x5A i CRC8 sie zgadzaja; inaczej wyjscia = 0.
ok = (f(1) == uint8(hex2dec('5A'))) && (f(15) == crc8_calc(f(1:14)));
seq = f(2);
v_acc = single(0); v_car = single(0); w_f = single(0);
mu_f = single(0); w_r = single(0); mu_r = single(0);
if ok
    v_acc = single(double(typecast(u16(f(3:4)),   'int16')) * 2^-11);
    v_car = single(double(u16(f(5:6)))                       * 2^-10);
    w_f   = single(double(u16(f(7:8)))                       * 2^-8);
    mu_f  = single(double(typecast(u16(f(9:10)),  'int16')) * 2^-14);
    w_r   = single(double(u16(f(11:12)))                     * 2^-8);
    mu_r  = single(double(typecast(u16(f(13:14)), 'int16')) * 2^-14);
end
end

function x = u16(b)
x = bitor(bitshift(uint16(b(1)), 8), uint16(b(2)));
end
