% HiL: odbior nagrania z STM32 (LPUART1, 921600 baud) i wstepna analiza.
% Rekord 24 B: C3 3C | licznik probek obiektu (mod 256) | 12 B payload MISO (6 slow 16-bit BE) | tb_f float LE | tb_r float LE | crc8
% Uzycie: zamknij RealTerm, uruchom skrypt, gdy poprosi - nacisnij CPU RESET na Nexysie (SW2 = 1).
port = "COM7";
baud = 921600;
T = 30;           % czas odbioru [s] (nagranie trwa 5 s)

s = serialport(port, baud);
flush(s);
disp('Nacisnij CPU RESET na Nexysie (SW2 = 1). Odbieram...');
pause(T);
b = read(s, s.NumBytesAvailable, 'uint8');
clear s
fprintf('Odebrano %d bajtow\n', numel(b));

% --- parsowanie: naglowek + CRC8 ---
N = numel(b);  rec = zeros(0, 24, 'uint8');  i = 1;
while i <= N - 23
    if b(i) == 195 && b(i+1) == 60 && crc8_hil(b(i:i+22)) == b(i+23)
        rec(end+1, :) = b(i:i+23);                 %#ok<SAGROW>
        i = i + 24;
    else
        i = i + 1;
    end
end
n = size(rec, 1);
fprintf('Poprawnych rekordow: %d\n', n);
assert(n > 100, 'Za malo rekordow - sprawdz baud (CubeMX), port i czy byl RESET na Nexysie');

% --- rozpakowanie (jak w kodeku MATLAB / main.c) ---
w16 = @(k) double(rec(:,k)) * 256 + double(rec(:,k+1));   % slowo BE od bajtu k (1-indeks)
s16 = @(x) x - 65536 * (x >= 32768);
cnt  = double(rec(:,3));
dms  = mod(diff(cnt), 256);
lost = sum(round(dms / 8) - 1);                          % na krok regulatora przypada ok. 8 probek obiektu
assert(median(dms) > 4, 'Na STM32 jest stary program - przebuduj i wgraj main.c')
t    = [0; cumsum(dms)] / 8192;                            % czas obiektu z licznika FPGA (probka = 2^-13 s)

acc  = s16(w16(4))  / 2048;
v    = w16(6)  / 1024;
w_f  = w16(8)  / 256;
mu_f = s16(w16(10)) / 16384;
w_r  = w16(12) / 256;
mu_r = s16(w16(14)) / 16384;
tb_f = double(typecast(reshape(rec(:,16:19)', [], 1), 'single'));
tb_r = double(typecast(reshape(rec(:,20:23)', [], 1), 'single'));
fprintf('Zgubione rekordy: %d (z %d)\n', lost, n + lost);

hil = struct('t',t,'acc',acc,'v',v,'w_f',w_f,'mu_f',mu_f,'w_r',w_r,'mu_r',mu_r,'tb_f',tb_f,'tb_r',tb_r);
save(fullfile(fileparts(mfilename('fullpath')), 'hil_naw6.mat'), 'hil');

% --- wykresy ---
figure('Name', 'HiL: nagranie z STM32');
subplot(3,1,1); plot(t, v, 'LineWidth', 1.2); grid on; ylabel('v [m/s]');
subplot(3,1,2); plot(t, w_f, t, w_r, 'LineWidth', 1.2); grid on; ylabel('\omega [rad/s]'); legend('przod', 'tyl');
subplot(3,1,3); plot(t, tb_f, t, tb_r, 'LineWidth', 1.2); grid on; ylabel('T_B [N m]'); xlabel('t [s]'); legend('przod', 'tyl');

function c = crc8_hil(d)
    c = uint8(0);
    for k = 1:numel(d)
        c = bitxor(c, uint8(d(k)));
        for j = 1:8
            if bitand(c, 128)
                c = bitxor(bitshift(c, 1), uint8(7));
            else
                c = bitshift(c, 1);
            end
        end
    end
end
