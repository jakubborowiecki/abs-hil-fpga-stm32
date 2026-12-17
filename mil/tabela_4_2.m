% Tabela 4.2: hamowanie z ABS na 7 nawierzchniach, v0 = 40 m/s
% Wymaga tabela_otwarta.mat (wyniki skoku z tabeli 4.1). Skrypt uruchamia 7 symulacji.
% Na koncu kopiuje tabele do schowka (tekst z tabulatorami, przecinki dziesietne).

cd(fileparts(mfilename('fullpath')))
load('tabela_otwarta.mat')                       % zmienna: tabela (skok_t_s, skok_s_m)
NAZWY = {'suchy asfalt','mokry asfalt','suchy beton','mokra kostka','sucha kostka','śnieg','lód'};
ref_lam = [0.1683 0.1299 0.1587 0.1396 0.4096 0.0601 NaN];   % lambda_max z [1], tabela 4 (metoda trzech punktow)
MDL = 'mil_double_s5';
load_system(MDL)

t_abs = nan(7,1);  s_abs = nan(7,1);  lam_wyz = nan(7,1);  lam_teor = nan(7,1);
for naw = 1:7
    uno_data                                     % tryb_pracy_regi = 3 (regulator)
    C1 = tab_C(naw,1);  C2 = tab_C(naw,2);  C3 = tab_C(naw,3);
    mu_table = C1*(1-exp(-C2*lambda_grid)) - C3*lambda_grid;
    Tsym = ceil(2.5 * v_start / ((C1 - C3) * g)) + 5;
    fprintf('%-13s ... ', NAZWY{naw});
    out = sim(MDL, 'StopTime', num2str(Tsym));

    v = squeeze(out.v.Data);
    if v(end) >= 0.1
        fprintf('NIE ZATRZYMAL SIE (v = %.2f m/s)\n', v(end));
        continue
    end
    t_abs(naw) = out.v.Time(end);
    s_abs(naw) = out.car_distance.Data(end);
    fprintf('t = %.2f s, droga = %.1f m\n', t_abs(naw), s_abs(naw));

    % lambda_max wyznaczone: wspolczynniki z ostatniej chwili, gdy v > v_safe_sw
    tk = out.v.Time(find(v > v_safe_sw, 1, 'last'));
    nazwy_c = {'wspolczynniki_c1','wspolczynniki_c2','wspolczynniki_c3'};
    E = zeros(1,3);
    for j = 1:3
        d = squeeze(out.(nazwy_c{j}).Data);
        E(j) = d(find(out.(nazwy_c{j}).Time <= tk, 1, 'last'));
    end
    if C3 > 0                                    % lod (C3 = 0): brak maksimum
        lam_wyz(naw)  = log(max(E(1)*E(2)/E(3), 1e-4)) / E(2);
        lam_teor(naw) = log(C1*C2/C3) / C2;
    end
end
uno_data                                         % przywroc ustawienia domyslne

skr_t = 100*(tabela.skok_t_s - t_abs) ./ tabela.skok_t_s;
skr_s = 100*(tabela.skok_s_m - s_abs) ./ tabela.skok_s_m;

fmt = @(x, n) strrep(sprintf(['%.' num2str(n) 'f'], x), '.', ',');   % przecinek dziesietny
txt = sprintf('Nawierzchnia\tt [s]\ts [m]\tSkrócenie czasu [%%]\tSkrócenie drogi [%%]\tλ_max wyznaczone\tλ_max teoretyczne\tλ_max wg [1]\n');
for naw = 1:7
    if isnan(t_abs(naw)), continue, end
    if isnan(lam_wyz(naw)), lw = '–'; lt = '–'; lr = '–'; else, lw = fmt(lam_wyz(naw),3); lt = fmt(lam_teor(naw),3); lr = fmt(ref_lam(naw),3); end
    txt = [txt sprintf('%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n', NAZWY{naw}, fmt(t_abs(naw),2), fmt(s_abs(naw),1), ...
        fmt(round(skr_t(naw),1)+0,1), fmt(round(skr_s(naw),1)+0,1), lw, lt, lr)];
end
fprintf('\n%s\n', txt)
clipboard('copy', txt)
disp('Tabela skopiowana do schowka.')
