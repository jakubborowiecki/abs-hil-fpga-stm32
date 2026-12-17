% Tabele do 4.3.2: hamowanie z ABS i bez (skok), 40 m/s (tabela pracy) i 20 m/s (porownanie z [1])
% Skrypt sam uruchamia 26 symulacji. Modelu NIE zapisuje. Na koncu rysuje lambda_f dla 3 nawierzchni.

cd(fileparts(mfilename('fullpath')))
uno_data
MDL = 'mil_double_s5';
load_system(MDL)

PREDKOSCI = [40 20];
LISTY     = {1:7, 1:6};          % przy 20 m/s bez lodu (brak w [1])
TRYBY     = [1 3];               % 1 = skok (bez ABS), 3 = regulator ABS
RYS       = [2 4 6];             % nawierzchnie na rysunku lambda_f (40 m/s)

% wartosci z [1]: drogi odczytane z wykresow (rys. 10 i 13), lambda_max z tabeli 4
ref_bez = [24    37    26    71    27.5  NaN ];
ref_abs = [17.5  26    19    54    23.5  112 ];
ref_lam = [0.1683 0.1299 0.1587 0.1396 0.4096 0.0601 NaN];

czas  = nan(7, 2, 2);            % (nawierzchnia, tryb, predkosc)
droga = nan(7, 2, 2);
lam_est = nan(7, 2);             % (nawierzchnia, predkosc)
przebiegi = cell(1, 7);

for iv = 1:2
    for naw = LISTY{iv}
        for im = 1:2
            uno_data
            v_start = PREDKOSCI(iv);
            w_f_start = v_start/R;   w_r_start = v_start/R;
            tryb_pracy_regi = TRYBY(im);
            C1 = tab_C(naw,1);  C2 = tab_C(naw,2);  C3 = tab_C(naw,3);
            mu_table = C1*(1-exp(-C2*lambda_grid)) - C3*lambda_grid;
            Tsym = ceil(2.5 * v_start / ((C1 - C3) * g)) + 5;

            fprintf('v0 = %d  %-13s tryb %d ... ', v_start, nazwy_nawierzchni{naw}, tryb_pracy_regi);
            out = sim(MDL, 'StopTime', num2str(Tsym));

            v = squeeze(out.v.Data);
            if v(end) >= 0.1
                fprintf('NIE ZATRZYMAL SIE (v = %.2f m/s)\n', v(end));
                continue
            end
            czas(naw,im,iv)  = out.v.Time(end);
            droga(naw,im,iv) = out.car_distance.Data(end);
            fprintf('t = %.2f s, droga = %.1f m\n', czas(naw,im,iv), droga(naw,im,iv));

            if tryb_pracy_regi == 3
                % wyznaczone wspolczynniki: wartosc z ostatniej chwili, gdy v > v_safe_sw
                tk = out.v.Time(find(v > v_safe_sw, 1, 'last'));
                E = zeros(1,3);
                nazwy_c = {'wspolczynniki_c1','wspolczynniki_c2','wspolczynniki_c3'};
                for j = 1:3
                    sg = out.(nazwy_c{j});
                    d  = squeeze(sg.Data);
                    E(j) = d(find(sg.Time <= tk, 1, 'last'));
                end
                lam_est(naw,iv) = log(max(E(1)*E(2)/E(3), 1e-4)) / E(2);
                if iv == 1
                    przebiegi{naw} = out.lambda_f;
                end
            end
        end
    end
end
uno_data                                   % przywroc ustawienia domyslne

% teoretyczne lambda_max
lam_teor = nan(7,1);
for naw = 1:6
    lam_teor(naw) = log(tab_C(naw,1)*tab_C(naw,2)/tab_C(naw,3)) / tab_C(naw,2);
end

skrot = @(bez, z) round(100*(bez - z)./bez, 1);

fprintf('\n=== 40 m/s: tabela do pracy ===\n')
T40 = table(nazwy_nawierzchni(:), round(czas(:,2,1),2), round(droga(:,2,1),1), ...
    skrot(czas(:,1,1), czas(:,2,1)), skrot(droga(:,1,1), droga(:,2,1)), ...
    round(lam_est(:,1),4), round(lam_teor,4), ...
    'VariableNames', {'nawierzchnia','t_ABS_s','s_ABS_m','skr_czasu_proc','skr_drogi_proc','lam_wyzn','lam_teor'});
disp(T40)

fprintf('=== 20 m/s: porownanie z [1] ===\n')
k = 1:6;
T20 = table(nazwy_nawierzchni(k).', round(droga(k,1,2),1), ref_bez(k).', round(droga(k,2,2),1), ref_abs(k).', ...
    skrot(droga(k,1,2), droga(k,2,2)), skrot(ref_bez(k).', ref_abs(k).'), ...
    'VariableNames', {'nawierzchnia','bez_ABS_m','bez_ABS_ref','ABS_m','ABS_ref','skrocenie_proc','skrocenie_ref'});
disp(T20)

fprintf('=== skrocenie czasu przy 20 m/s [%%] (w [1]: od 16,9 do 32,8) ===\n')
disp(table(nazwy_nawierzchni(k).', round(czas(k,1,2),2), round(czas(k,2,2),2), skrot(czas(k,1,2), czas(k,2,2)), ...
    'VariableNames', {'nawierzchnia','t_bez_s','t_ABS_s','skrocenie_proc'}))

fprintf('=== lambda_max ===\n')
disp(table(nazwy_nawierzchni(:), round(lam_teor,4), round(lam_est(:,1),4), ref_lam(:), ...
    'VariableNames', {'nawierzchnia','teoretyczne','wyznaczone','z_artykulu'}))

writetable(T40, 'tabela_abs_40.csv', 'Delimiter', ';')
writetable(T20, 'tabela_abs_20.csv', 'Delimiter', ';')
save('tabela_abs.mat', 'czas', 'droga', 'lam_est', 'lam_teor', 'przebiegi')

% rysunek: poslizg przedni dla 3 nawierzchni (40 m/s)
figure; try, theme(gcf,'light'); catch, end
for j = 1:numel(RYS)
    subplot(numel(RYS),1,j)
    plot(przebiegi{RYS(j)}.Time, squeeze(przebiegi{RYS(j)}.Data), 'LineWidth', 1.5)
    grid on; ylim([0 1]); xlim([0 czas(RYS(j),2,1)])
    ylabel('\lambda_f [-]'); title(nazwy_nawierzchni{RYS(j)})
end
xlabel('t [s]')
