% Test kodeka ramek SPI (16 bajtow): przyklad, rundy tam-i-z-powrotem, wykrywanie bledow.
here = fileparts(mfilename('fullpath')); addpath(here);
chk = @(name, cond) fprintf('%-62s %s\n', name, ternary(cond, 'OK', 'BLAD'));
function s = ternary(c, a, b), if c, s = a; else, s = b; end, end

%% 1. Ramki z przykladu (transakcje nr 7 i 8)
m7 = spi_pack_miso(7, -11.4, 26.0, 80, 1.17, 78, 1.15);
exp7 = uint8(hex2dec({'5A','07','A4','CD','68','00','50','00','4A','E1','4E','00','49','9A','48','00'}));
chk('MISO nr 7 = bajty z przykladu (CRC 0x48), 16 bajtow', isequal(m7, exp7) && numel(m7) == 16);
o7 = spi_pack_mosi(7, 4480, 1330);
expo7 = uint8([hex2dec({'A5','07','8C','00','29','90','40'}); zeros(9,1)]);
chk('MOSI nr 7 = bajty z przykladu (CRC 0x40), 16 bajtow', isequal(o7, expo7) && numel(o7) == 16);
m8 = spi_pack_miso(8, -11.4, 26.0, 80, 1.17, 78, 1.15);
o8 = spi_pack_mosi(8, 4480, 1330);
chk('MISO nr 8: CRC 0x11', m8(15) == uint8(hex2dec('11')));
chk('MOSI nr 8: CRC 0x70', o8(7)  == uint8(hex2dec('70')));

%% 2. Rozpakowanie przykladu
[ok, seq, a, v, wf, muf, wr, mur] = spi_unpack_miso(m7);
chk('Rozpakowanie MISO: ok i nr sekwencji', ok && seq == 7);
chk('  wartosci w granicach rozdzielczosci typu', ...
    abs(a+11.4) <= 2^-12 && abs(v-26) <= 2^-11 && abs(wf-80) <= 2^-9 && ...
    abs(muf-1.17) <= 2^-15 && abs(wr-78) <= 2^-9 && abs(mur-1.15) <= 2^-15);
[ok, seq, tf, tr] = spi_unpack_mosi(o7);
chk('Rozpakowanie MOSI: ok, TB_f=4480, TB_r=1330', ok && seq == 7 && tf == 4480 && tr == 1330);

%% 3. Rundy: losowe wartosci dokladnie z siatki formatu -> pakowanie -> rozpakowanie = to samo
% Wszystkie pola maja 16 bitow, a single ma 24-bitowa mantyse, wiec rozpakowanie ma byc DOKLADNIE rowne.
rng(1); N = 20000; bad = 0; badm = 0;
for i = 1:N
    r = [randi([-32768 32767]) randi([0 65535]) randi([0 65535]) randi([-32768 32767]) ...
         randi([0 65535]) randi([-32768 32767])];
    x = [r(1)*2^-11 r(2)*2^-10 r(3)*2^-8 r(4)*2^-14 r(5)*2^-8 r(6)*2^-14];
    f = spi_pack_miso(mod(i,256), x(1), x(2), x(3), x(4), x(5), x(6));
    [ok, ~, a, v, wf, muf, wr, mur] = spi_unpack_miso(f);
    if ~ok || ~isequal(double([a v wf muf wr mur]), x), bad = bad + 1; end
    tb = [randi([0 65535]) randi([0 65535])] / 8;
    g = spi_pack_mosi(mod(i,256), tb(1), tb(2));
    [okm, ~, tf, tr] = spi_unpack_mosi(g);
    if ~okm || double(tf) ~= tb(1) || double(tr) ~= tb(2), badm = badm + 1; end
end
chk(sprintf('Runda MISO (%d losowych ramek), bledow: %d', N, bad), bad == 0);
chk(sprintf('Runda MOSI (%d losowych ramek), bledow: %d', N, badm), badm == 0);

%% 4. Wykrywanie uszkodzen: odwrocenie jednego bitu w bajtach objetych CRC (0..14 MISO, 0..6 MOSI)
undet = 0; cnt = 0;
for byte = 1:15
    for bit = 0:7
        g = m7; g(byte) = bitxor(g(byte), uint8(2^bit));
        ok = spi_unpack_miso(g); cnt = cnt + 1; if ok, undet = undet + 1; end
    end
end
for byte = 1:7
    for bit = 0:7
        g = o7; g(byte) = bitxor(g(byte), uint8(2^bit));
        ok = spi_unpack_mosi(g); cnt = cnt + 1; if ok, undet = undet + 1; end
    end
end
chk(sprintf('Pojedyncze przeklamania bitow: wykryte %d z %d', cnt-undet, cnt), undet == 0);

%% 5. Saturacje
f = spi_pack_mosi(1, 9000, -5); [~, ~, tf, tr] = spi_unpack_mosi(f);
chk('TB poza zakresem: 9000 -> 8191.875, -5 -> 0', tf == single(8191.875) && tr == 0);
f = spi_pack_miso(1, 0, 0, 300, 0, -1, 0); [~, ~, ~, ~, wf, ~, wr, ~] = spi_unpack_miso(f);
chk('omega poza zakresem: 300 -> 255.996, -1 -> 0', abs(wf - 255.99609375) < 1e-6 && wr == 0);
