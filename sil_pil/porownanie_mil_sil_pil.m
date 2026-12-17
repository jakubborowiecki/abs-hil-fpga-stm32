% Porownanie MiL, SiL i PiL ze zmiennych w Workspace
% np. pomiary_mil_snieg, pomiary_sil_snieg, pomiary_pil_snieg

naw   = {'suchy_asfalt', 'mokry_asfalt', 'snieg'};
nazwy = {'suchy asfalt', 'mokry asfalt', 'snieg'};
test  = {'mil', 'sil', 'pil'};
pary  = [1 2; 1 3; 2 3];     % MiL-SiL, MiL-PiL, SiL-PiL

% kopia nagran na dysk
save(fullfile(fileparts(mfilename('fullpath')), 'nagrania_mil_sil_pil.mat'), '-regexp', '^pomiary_')

fprintf('\n--- czas [s] i droga hamowania [m] ---\n')
fprintf('%-13s %8s %8s %8s %9s %9s %9s\n', 'nawierzchnia', ...
    't MiL', 't SiL', 't PiL', 's MiL', 's SiL', 's PiL')
for i = 1:3
    t_h = zeros(1,3);  s_h = zeros(1,3);
    for k = 1:3
        a = eval(['pomiary_' test{k} '_' naw{i}]);
        if a.v.Data(end) > 0.1
            fprintf('UWAGA %s %s: auto sie nie zatrzymalo\n', test{k}, nazwy{i});
        end
        t_h(k) = a.v.Time(end);
        s_h(k) = a.car_distance.Data(end);
    end
    fprintf('%-13s %8.3f %8.3f %8.3f %9.2f %9.2f %9.2f\n', nazwy{i}, t_h, s_h)
end

fprintf('\n--- momenty hamujace [N*m] ---\n')
fprintf('%-8s %-13s %10s %10s %10s %10s\n', 'para', 'nawierzchnia', ...
    'RMSE przod', 'RMSE tyl', 'max przod', 'max tyl')
for p = 1:3
    for i = 1:3
        a = eval(['pomiary_' test{pary(p,1)} '_' naw{i}]);
        b = eval(['pomiary_' test{pary(p,2)} '_' naw{i}]);

        % wspolna os czasu
        t = b.TB_f.Time;
        t = t(t <= min(a.TB_f.Time(end), b.TB_f.Time(end)));
        sig = @(s) interp1(s.Time, double(squeeze(s.Data)), t, 'previous');
        ef = sig(a.TB_f) - sig(b.TB_f);
        er = sig(a.TB_r) - sig(b.TB_r);

        fprintf('%-8s %-13s %10.4g %10.4g %10.4g %10.4g\n', ...
            [upper(test{pary(p,1)}) '-' upper(test{pary(p,2)})], nazwy{i}, ...
            sqrt(mean(ef.^2)), sqrt(mean(er.^2)), max(abs(ef)), max(abs(er)))
    end
end
