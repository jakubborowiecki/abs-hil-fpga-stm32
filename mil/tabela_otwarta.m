% Tabela do 4.3.1: petla otwarta (skok i prostokat) na wszystkich nawierzchniach
% Skrypt sam uruchamia 14 symulacji i wypisuje czas oraz droge zatrzymania. Modelu NIE zapisuje.

cd(fileparts(mfilename('fullpath')))
uno_data                                   % parametry, tab_C, nazwy_nawierzchni

MDL = 'mil_double_s5';
load_system(MDL)
blok = [MDL '/Constant'];                  % przelacznik trybu na glownym poziomie modelu
stara_wartosc = get_param(blok, 'Value');
set_param(blok, 'Value', 'tryb_pracy_regi')   % tylko w pamieci, przywracane na koncu

n = size(tab_C, 1);
t = nan(n, 2);   s = nan(n, 2);            % kolumny: 1 - skok, 2 - prostokat

try
    for naw = 1:n
        C1 = tab_C(naw,1);  C2 = tab_C(naw,2);  C3 = tab_C(naw,3);
        mu_table = C1*(1-exp(-C2*lambda_grid)) - C3*lambda_grid;

        % czas symulacji z zapasem: ok. 2,5 x czas hamowania z zablokowanymi kolami
        Tsym = ceil(2.5 * v_start / ((C1 - C3) * g)) + 5;

        for tryb_pracy_regi = 1:2
            fprintf('%-13s tryb %d (StopTime %3d s) ... ', nazwy_nawierzchni{naw}, tryb_pracy_regi, Tsym);
            out = sim(MDL, 'StopTime', num2str(Tsym));

            v_kon = out.v.Data(end);
            if v_kon < 0.1
                t(naw, tryb_pracy_regi) = out.v.Time(end);
                s(naw, tryb_pracy_regi) = out.car_distance.Data(end);
                fprintf('t = %.2f s, droga = %.1f m\n', t(naw,tryb_pracy_regi), s(naw,tryb_pracy_regi));
            else
                fprintf('NIE ZATRZYMAL SIE (v = %.2f m/s) - zwieksz Tsym\n', v_kon);
            end
        end
    end
catch blad
    set_param(blok, 'Value', stara_wartosc)
    uno_data
    rethrow(blad)
end

set_param(blok, 'Value', stara_wartosc)
uno_data                                   % przywroc domyslna nawierzchnie i tryb

tabela = table(nazwy_nawierzchni(:), round(t(:,1),2), round(s(:,1),1), round(t(:,2),2), round(s(:,2),1), ...
    'VariableNames', {'nawierzchnia','skok_t_s','skok_s_m','rect_t_s','rect_s_m'});
disp(tabela)
writetable(tabela, 'tabela_otwarta.csv', 'Delimiter', ';')
save('tabela_otwarta.mat', 'tabela')
