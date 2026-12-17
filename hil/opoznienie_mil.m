% Rozdzial 7.3: wplyw opoznienia momentu hamujacego (MiL)
% Skrypt robi KOPIE modelu mil_double_s5, wstawia w niej bloki Delay na momentach
% (regulator -> obiekt) i puszcza symulacje. Oryginalnego modelu NIE zmienia.
% Wyniki: folder wyniki\  (tabela_7_3.txt, opoznienie.mat, rys_7_3_opoznienie.png)

folderHil = fileparts(mfilename('fullpath'));
folderMil = fullfile(folderHil, '..', 'mil');
folderWyn = fullfile(folderHil, 'wyniki');
if ~exist(folderWyn, 'dir'), mkdir(folderWyn); end

p_tmp = fullfile(tempdir, 'abs_opoznienie');
if ~exist(p_tmp, 'dir'), mkdir(p_tmp); end
p_mdl = 'mil_opoznienie';
bdclose(p_mdl)
copyfile(fullfile(folderMil, 'mil_double_s5.slx'), fullfile(p_tmp, [p_mdl '.slx']), 'f');

staryFolder = cd(folderMil);
addpath(p_tmp)
uno_data
load_system(fullfile(p_tmp, [p_mdl '.slx']))

% ---- wstawienie opoznien na wyjsciach regulatora ----
p_cele = {'Rate Transition7', 'Rate Transition6'};          % moment przedni, tylny
p_blok = {'Opoznienie_f', 'Opoznienie_r'};
for p_k = 1:2
    delete_line(p_mdl, sprintf('regulator_mikro/%d', p_k), [p_cele{p_k} '/1']);
    add_block('simulink/Discrete/Delay', [p_mdl '/' p_blok{p_k}], ...
        'DelayLength', 'N_op', 'InitialCondition', '0');
    add_line(p_mdl, sprintf('regulator_mikro/%d', p_k), [p_blok{p_k} '/1']);
    add_line(p_mdl, [p_blok{p_k} '/1'], [p_cele{p_k} '/1']);
end

if ~exist('p_listaN', 'var'), p_listaN = [0 1 2 5 10 20]; end
p_listaNaw = [1 6];
p_nazwy = {'Suchy asfalt', 'Śnieg'};
p_Ts = 2^-10;
W = nan(numel(p_listaN), 7, numel(p_listaNaw));             % N, ms, t, s, ds[%], lambda sr., lambda max-min
przeb = cell(numel(p_listaN), numel(p_listaNaw));

for p_i = 1:numel(p_listaNaw)
    for p_j = 1:numel(p_listaN)
        uno_data
        p_naw = p_listaNaw(p_i);
        C1 = tab_C(p_naw,1);  C2 = tab_C(p_naw,2);  C3 = tab_C(p_naw,3);
        mu_table = C1*(1-exp(-C2*lambda_grid)) - C3*lambda_grid;
        N_op = p_listaN(p_j);
        Tsym = ceil(2.5 * v_start / ((C1 - C3) * g)) + 5;
        out = sim(p_mdl, 'StopTime', num2str(Tsym));

        t = out.v.Time;  v = squeeze(out.v.Data);
        tl = out.lambda_f.Time;  lf = squeeze(out.lambda_f.Data);
        vl = interp1(t, v, tl, 'previous', 'extrap');
        ster = tl > 1.6 & vl > v_safe_sw;                   % faza sterowania
        stanal = v(end) <= 0.06;
        t_s = NaN;  s_s = NaN;
        if stanal, t_s = t(end); s_s = out.car_distance.Data(end); end
        W(p_j, :, p_i) = [N_op, 1000*N_op*p_Ts, t_s, s_s, NaN, mean(lf(ster)), max(lf(ster)) - min(lf(ster))];
        przeb{p_j, p_i} = struct('t', tl, 'lf', lf, 'v', vl);
        fprintf('%-13s N = %2d  t = %7.3f s  s = %7.2f m  lambda = %.4f  (max-min %.4f)\n', ...
            p_nazwy{p_i}, N_op, t_s, s_s, mean(lf(ster)), max(lf(ster)) - min(lf(ster)));
    end
    W(:, 5, p_i) = 100*(W(:, 4, p_i) - W(1, 4, p_i)) / W(1, 4, p_i);
end

close_system(p_mdl, 0)
rmpath(p_tmp)
uno_data
cd(staryFolder)
save(fullfile(folderWyn, 'opoznienie.mat'), 'W', 'przeb', 'p_listaN', 'p_listaNaw', '-v7')

% ---- tabela ----
fid = fopen(fullfile(folderWyn, 'tabela_7_3.txt'), 'w', 'n', 'UTF-8');
for p_i = 1:numel(p_listaNaw)
    fprintf(fid, '\n%s\nN\topoznienie [ms]\tt [s]\ts [m]\troznica s [%%]\tlambda sr.\tlambda max-min\n', p_nazwy{p_i});
    for p_j = 1:numel(p_listaN)
        fprintf(fid, '%d\t%.1f\t%.3f\t%.2f\t%.3f\t%.4f\t%.4f\n', W(p_j, :, p_i));
    end
end
fclose(fid);

% ---- rysunek: poslizg przy wybranych opoznieniach ----
p_pok = [1, numel(p_listaN)-1, numel(p_listaN)];            % N = 0 i dwa najwieksze
p_kol = [0 0 0; 0.00 0.45 0.74; 0.85 0.33 0.10];
p_styl = {'-', '--', '-'};
fig = figure('Units', 'centimeters', 'Position', [3 1 18 13], 'Visible', 'off');
try, theme(fig, 'light'); catch, end
for p_i = 1:numel(p_listaNaw)
    subplot(numel(p_listaNaw), 1, p_i); hold on
    p_leg = {};
    for p_m = 1:numel(p_pok)
        s = przeb{p_pok(p_m), p_i};
        plot(s.t(s.v > 1.5), s.lf(s.v > 1.5), p_styl{p_m}, 'Color', p_kol(p_m,:), 'LineWidth', 0.8)
        p_leg{end+1} = sprintf('%.0f ms', 1000*p_listaN(p_pok(p_m))*p_Ts); %#ok<SAGROW>
    end
    p_xmax = [4.1 2];                            % suchy asfalt caly przebieg, snieg poczatek
    grid on; xlim([0 p_xmax(p_i)]); ylim([0 1.3]); yticks(0:0.2:1); ylabel('\lambda_f [-]'); title(p_nazwy{p_i}); xlabel('t [s]')
    legend(p_leg, 'Orientation', 'horizontal', 'Location', 'northeast')
end
set(findall(fig, 'Type', 'axes'), 'Toolbar', []);
exportgraphics(fig, fullfile(folderWyn, 'rys_7_3_opoznienie.png'), 'Resolution', 300)
disp('Gotowe.')
