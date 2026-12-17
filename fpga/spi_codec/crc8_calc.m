function crc = crc8_calc(d)
% CRC-8, wielomian 0x07, wartosc poczatkowa 0, bez odbicia bitow.
% d: wektor uint8. Nadaje sie do bloku MATLAB Function (generacja kodu).
crc = uint8(0);
for i = 1:numel(d)
    crc = bitxor(crc, d(i));
    for k = 1:8
        if bitand(crc, uint8(128)) ~= 0
            crc = bitxor(bitshift(crc, 1), uint8(7));
        else
            crc = bitshift(crc, 1);
        end
    end
end
end
