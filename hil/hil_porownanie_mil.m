% Rozdzial 7.2: porownanie HiL z MiL (suchy asfalt, mokry asfalt, snieg)
% Wymaga: hil_naw1.mat, hil_naw2.mat, hil_naw6.mat w tym folderze (z hil_nagranie.m, prog 0,05 m/s)
%         ../mil/mil_double_s5.slx i uno_data.m
% Skrypt sam uruchamia 3 symulacje MiL. Modelu NIE zapisuje.
% Wyniki: folder wyniki\  (tabele_7_2.txt oraz rysunki PNG)

folderHil = fileparts(mfilename('fullpath'));
folderMil = fullfile(folderHil, '..', 'mil');
folderWyn = fullfile(folderHil, 'wyniki');
if ~exist(folderWyn, 'dir'), mkdir(folderWyn); end
staryFolder = cd(folderMil);
load_system('mil_double_s5')

p_lista = [1 2 6];
p_nazwy = {'Suchy asfalt', 'Mokry asfalt', 'Śnieg'};
p_Ts    = 2^-10;                                   % krok regulatora (i rekordow HiL)
p_okno  = 10;                                      % okno +/- [probek] wokol skoku momentu (ok. 10 ms)
p_skok  = 200;                                     % skok momentu odniesienia [N*m] uznany za zdarzenie

T1 = zeros(3, 6);   % t_HiL t_MiL dt[%]  s_HiL s_MiL ds[%]
T2 = zeros(3, 7);   % RMSE v, wf, wr [%]  lambda_f HiL, MiL  lambda_r HiL, MiL
T3 = zeros(3, 8);   % przod i tyl: RMSE [%], RMSE poza oknami [N*m], roznica impulsu [%], IAE [N*m*s]

for p_i = 1:3
    % ---- MiL ----
    uno_data                                       % ustawia tez tryb_pracy_regi = 3 (regulator)
    p_naw = p_lista(p_i);
    C1 = tab_C(p_naw,1);  C2 = tab_C(p_naw,2);  C3 = tab_C(p_naw,3);
    mu_table = C1*(1-exp(-C2*lambda_grid)) - C3*lambda_grid;
    Tsym = ceil(2.5 * v_start / ((C1 - C3) * g)) + 5;
    fprintf('MiL %-13s ... ', p_nazwy{p_i});
    out = sim('mil_double_s5', 'StopTime', num2str(Tsym));
    fprintf('t = %.3f s\n', out.v.Time(end));

    % ---- HiL ----
    S = load(fullfile(folderHil, sprintf('hil_naw%d.mat', p_naw)));
    h = S.hil;
    n = numel(h.v);
    th = h.t(:);                                   % czas obiektu z licznika FPGA
    assert(median(diff(th)) > 0.9*p_Ts, 'hil_naw%d: nagranie ze starym programem STM32', p_naw)
    assert(all(diff(th) < 1.5*p_Ts), 'Nagranie hil_naw%d: zgubione rekordy', p_naw)
    mumax = max(h.mu_f);
    assert(abs(mumax - max(mu_table)) < 0.02, 'hil_naw%d: inna nawierzchnia niz MiL (mu max %.3f)', p_naw, mumax)

    % sygnaly MiL na siatce HiL
    ciagle = @(ts) interp1(ts.Time, double(squeeze(ts.Data)), th, 'linear', 'extrap');
    schodki = @(ts) interp1(ts.Time, double(squeeze(ts.Data)), th, 'previous', 'extrap');
    v_m  = ciagle(out.v);     wf_m = ciagle(out.w_f);    wr_m = ciagle(out.w_r);
    tf_m = schodki(out.TB_f); tr_m = schodki(out.TB_r);
    v_h  = h.v(:);            wf_h = h.w_f(:);           wr_h = h.w_r(:);
    tf_h = h.tb_f(:);         tr_h = h.tb_r(:);

    % ---- tabela 1: czas i droga (zatrzymanie: v <= 0,05 m/s) ----
    t_h = th(end) + p_Ts;                          % pierwsza probka z v <= 0,05 nie jest juz wysylana
    t_m = out.v.Time(end);
    s_h = trapz(th, v_h);
    s_m = out.car_distance.Data(end);
    T1(p_i,:) = [t_h, t_m, 100*(t_h-t_m)/t_m, s_h, s_m, 100*(s_h-s_m)/s_m];

    % ---- tabela 2: RMSE obiektu i sredni poslizg ----
    w = th < t_m;                                  % wspolny przedzial
    rmsep = @(x, r) 100*sqrt(mean((x(w)-r(w)).^2)) / sqrt(mean(r(w).^2));
    rmsej = @(x, r) sqrt(mean((x(w)-r(w)).^2));    % RMSE w jednostkach sygnalu
    lam   = @(om, v) 1 - om*R ./ max(v, v_safe);
    ster  = th > 1.3 & v_h > v_safe_sw & v_m > v_safe_sw & w;   % po estymacji, przed regulatorem P (w obu)
    lf_h = lam(wf_h, v_h);  lf_m = lam(wf_m, v_m);
    lr_h = lam(wr_h, v_h);  lr_m = lam(wr_m, v_m);
    T2(p_i,:) = [rmsej(v_h, v_m), rmsej(wf_h, wf_m), rmsej(wr_h, wr_m), ...
                 mean(lf_h(ster)), mean(lf_m(ster)), mean(lr_h(ster)), mean(lr_m(ster))];

    % ---- tabela 3: momenty ----
    osie = {tf_h, tf_m; tr_h, tr_m};
    for k = 1:2
        x = osie{k,1};  r = osie{k,2};
        zdarz = find(abs(diff(r)) > p_skok | abs(diff(x)) > p_skok);   % skoki w MiL i w HiL
        poza = w;
        for z = zdarz'
            poza(max(1, z-p_okno):min(n, z+p_okno)) = false;
        end
        rmse_proc = rmsep(x, r);
        rmse_poza = sqrt(mean((x(poza)-r(poza)).^2));
        impuls    = 100*(sum(x(w)) - sum(r(w))) / sum(r(w));
        iae       = sum(abs(x(w)-r(w))) * p_Ts;
        T3(p_i, (k-1)*4 + (1:4)) = [rmse_proc, rmse_poza, impuls, iae];
    end

    przeb = struct('t',th, 'v_h',v_h,'v_m',v_m, 'wf_h',wf_h,'wf_m',wf_m, 'wr_h',wr_h,'wr_m',wr_m, ...
                   'tf_h',tf_h,'tf_m',tf_m, 'tr_h',tr_h,'tr_m',tr_m);
    save(fullfile(folderWyn, sprintf('przebiegi_naw%d.mat', p_naw)), 'przeb', '-v7')

    % ---- rysunek ----
    fig = figure('Units', 'centimeters', 'Position', [3 1 18 20], 'WindowStyle', 'normal');
    try, theme(fig, 'light'); catch, end
    cf = [0.00 0.45 0.74];  cr = [0.85 0.33 0.10];
    xl = [0 t_m];

    subplot(4,1,1)
    plot(th, v_m, 'k', 'LineWidth', 1.8); hold on
    plot(th, wf_m*R, '-', 'Color', cf, 'LineWidth', 1.8)
    plot(th, v_h, '--', 'Color', cr, 'LineWidth', 1.1)
    plot(th, wf_h*R, '--', 'Color', [0.93 0.69 0.13], 'LineWidth', 1.1)
    grid on; xlim(xl); ylim([0 56]); yticks(0:10:40); ylabel('v [m/s]')
    title({p_nazwy{p_i}; 'Prędkość pojazdu i koła przedniego'})
    legend('v MiL', '\omega_f R MiL', 'v HiL', '\omega_f R HiL', 'Orientation', 'horizontal')

    subplot(4,1,2)
    plot(th(v_m > 1.5), lf_m(v_m > 1.5), '-', 'Color', cf, 'LineWidth', 1.6); hold on
    plot(th(v_h > 1.5), lf_h(v_h > 1.5), '--', 'Color', cr, 'LineWidth', 1.3)
    grid on; xlim(xl); ylim([0 1]); ylabel('\lambda_f [-]'); title('Poślizg koła przedniego')
    legend('MiL', 'HiL', 'Orientation', 'horizontal')

    subplot(4,1,3)
    plot(th, tf_m, '-', 'Color', cf, 'LineWidth', 1.8); hold on
    plot(th, tr_m, '-', 'Color', cr, 'LineWidth', 1.8)
    plot(th, tf_h, '--', 'Color', [0 0 0], 'LineWidth', 1.0)
    plot(th, tr_h, '--', 'Color', [0.47 0.67 0.19], 'LineWidth', 1.0)
    grid on; xlim(xl); ylim([0 11000]); yticks(0:4000:8000); ylabel('T_B [N·m]'); title('Momenty hamujące')
    legend('przód MiL', 'tył MiL', 'przód HiL', 'tył HiL', 'Orientation', 'horizontal')

    subplot(4,1,4)
    plot(th(w), tf_h(w) - tf_m(w), '-', 'Color', cf); hold on
    plot(th(w), tr_h(w) - tr_m(w), '-', 'Color', cr)
    grid on; xlim(xl); ylim([-800 800]); ylabel('\DeltaT_B [N·m]'); xlabel('t [s]'); title('Różnica momentów HiL − MiL')
    legend('przód', 'tył', 'Orientation', 'horizontal')

    exportgraphics(fig, fullfile(folderWyn, sprintf('rys_hil_naw%d.png', p_naw)), 'Resolution', 300)

    % ---- powiekszenie najwiekszych roznic (tylko snieg) ----
    if p_naw == 6
        tsw = th(find(v_m <= v_safe_sw, 1));       % przelaczenie na regulator P
        zakr = {[0.25 0.45], [tsw-0.04, tsw+0.04]};
        opis = {'Momenty na początku hamowania', 'Przełączenie na regulator P'};
        figz = figure('Units', 'centimeters', 'Position', [3 1 18 12], 'WindowStyle', 'normal');
        try, theme(figz, 'light'); catch, end
        for k = 1:2
            subplot(2,1,k)
            stairs(th, tf_m, '-', 'Color', cf, 'LineWidth', 1.8); hold on
            stairs(th, tr_m, '-', 'Color', cr, 'LineWidth', 1.8)
            stairs(th, tf_h, '--', 'Color', [0 0 0], 'LineWidth', 1.2)
            stairs(th, tr_h, '--', 'Color', [0.47 0.67 0.19], 'LineWidth', 1.2)
            grid on; xlim(zakr{k}); ylabel('T_B [N·m]'); xlabel('t [s]'); title(opis{k})
            if k == 1, ylim([0 1000]); else, ylim([0 11000]); yticks(0:4000:8000); end
            legend('przód MiL', 'tył MiL', 'przód HiL', 'tył HiL', 'Orientation', 'horizontal')
        end
        set(findall(figz, 'Type', 'axes'), 'Toolbar', []);
        exportgraphics(figz, fullfile(folderWyn, 'rys_hil_zoom.png'), 'Resolution', 300)
    end
end
uno_data                                           % przywroc ustawienia domyslne
cd(staryFolder)

% ---- tabele do pliku i na ekran ----
fid = fopen(fullfile(folderWyn, 'tabele_7_2.txt'), 'w', 'n', 'UTF-8');
for wyj = [1 fid]
    fprintf(wyj, '\nTabela 1: czas i droga zatrzymania\n');
    fprintf(wyj, 'nawierzchnia\tt HiL [s]\tt MiL [s]\troznica [%%]\ts HiL [m]\ts MiL [m]\troznica [%%]\n');
    for p_i = 1:3
        fprintf(wyj, '%s\t%.3f\t%.3f\t%.3f\t%.2f\t%.2f\t%.3f\n', p_nazwy{p_i}, T1(p_i,:));
    end
    fprintf(wyj, '\nTabela 2: obiekt (RMSE v [m/s], w [rad/s], cale hamowanie) i sredni poslizg w fazie sterowania\n');
    fprintf(wyj, 'nawierzchnia\tRMSE v\tRMSE wf\tRMSE wr\tlf HiL\tlf MiL\tlr HiL\tlr MiL\n');
    for p_i = 1:3
        fprintf(wyj, '%s\t%.3f\t%.3f\t%.3f\t%.4f\t%.4f\t%.4f\t%.4f\n', p_nazwy{p_i}, T2(p_i,:));
    end
    fprintf(wyj, '\nTabela 3: momenty hamujace (przod | tyl)\n');
    fprintf(wyj, 'nawierzchnia\tRMSE_f [%%]\tpoza oknami_f [Nm]\timpuls_f [%%]\tIAE_f [Nms]\tRMSE_r [%%]\tpoza oknami_r [Nm]\timpuls_r [%%]\tIAE_r [Nms]\n');
    for p_i = 1:3
        fprintf(wyj, '%s\t%.2f\t%.2f\t%.3f\t%.2f\t%.2f\t%.2f\t%.3f\t%.2f\n', p_nazwy{p_i}, T3(p_i,:));
    end
end
fclose(fid);
disp(['Zapisano w: ' folderWyn])
