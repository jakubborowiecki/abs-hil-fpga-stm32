% Porownanie obiektu staloprzecinkowego (mil_fpt) z tym samym modelem w double (mil_fpt_double)
% mil_fpt_double = kopia mil_fpt z opcja Data type override = Double na podsystemie model_fpga

cd(fileparts(mfilename('fullpath')))
uno_data

NAW = 1;   % 1 suchy asfalt, 2 mokry asfalt, 3 suchy beton, 4 mokra kostka, 5 sucha kostka, 6 snieg, 7 lod
C1 = tab_C(NAW,1);  C2 = tab_C(NAW,2);  C3 = tab_C(NAW,3);
mu_table = C1*(1-exp(-C2*lambda_grid)) - C3*lambda_grid;
Tsym = ceil(2.5 * v_start / ((C1 - C3) * g)) + 5;

fpt = sim('mil_fpt',        'StopTime', num2str(Tsym));
dbl = sim('mil_fpt_double', 'StopTime', num2str(Tsym));

% wspolna os czasu (do chwili, gdy zatrzyma sie pierwszy z modeli)
tk = min(fpt.v.Time(end), dbl.v.Time(end));
t  = fpt.v.Time(fpt.v.Time <= tk);
sig = @(s) interp1(s.Time, double(squeeze(s.Data)), t, 'previous', 'extrap');

v_f  = sig(fpt.v);            v_d  = sig(dbl.v);
wf_f = sig(fpt.w_f)*R;        wf_d = sig(dbl.w_f)*R;
wr_f = sig(fpt.w_r)*R;        wr_d = sig(dbl.w_r)*R;
lf_f = sig(fpt.lambda_f);     lf_d = sig(dbl.lambda_f);
lr_f = sig(fpt.lambda_r);     lr_d = sig(dbl.lambda_r);
ok = v_d > v_safe_sw;         % poslizg porownywany tylko powyzej 1,5 m/s

% wyniki liczbowe
t_f = fpt.v.Time(end);                    t_d = dbl.v.Time(end);
s_f = double(fpt.car_distance.Data(end)); s_d = double(dbl.car_distance.Data(end));
fprintf('\n%s\n', nazwy_nawierzchni{NAW})
fprintf('                       fpt        double\n')
fprintf('czas hamowania [s]   %8.3f   %8.3f\n', t_f, t_d)
fprintf('droga hamowania [m]  %8.2f   %8.2f\n', s_f, s_d)
fprintf('\nmaksymalny blad bezwzgledny:\n')
fprintf('v           [m/s]    %.4f\n', max(abs(v_f - v_d)))
fprintf('omega_f * R [m/s]    %.4f\n', max(abs(wf_f - wf_d)))
fprintf('omega_r * R [m/s]    %.4f\n', max(abs(wr_f - wr_d)))
fprintf('lambda_f    [-]      %.4f\n', max(abs(lf_f(ok) - lf_d(ok))))
fprintf('lambda_r    [-]      %.4f\n', max(abs(lr_f(ok) - lr_d(ok))))

% rysunek1
cf = [0.00 0.45 0.74];   cr = [0.85 0.33 0.10];
figure; try, theme(gcf,'light'); catch, end
set(gcf, 'WindowStyle','normal', 'Units','centimeters', 'Position',[3 1 16 20])

subplot(4,1,1)
plot(t, v_d,  'k', 'LineWidth', 2); hold on
plot(t, wf_d, 'Color', cf, 'LineWidth', 2)
plot(t, v_f,  '--', 'Color', [0.47 0.67 0.19], 'LineWidth', 1.2)
plot(t, wf_f, '--', 'Color', cr, 'LineWidth', 1.2)
grid on; xlim([0 tk]); ylim([0 56]); yticks(0:10:40)
ylabel('v [m/s]'); title('Prędkość pojazdu i koła przedniego')
legend('v double', '\omega_f R double', 'v fpt', '\omega_f R fpt', 'Location', 'northeast', 'NumColumns', 2)

subplot(4,1,2)
plot(t, lf_d, 'Color', cf, 'LineWidth', 1.5); hold on
plot(t, lf_f, '--', 'Color', cr, 'LineWidth', 1.2)
grid on; xlim([0 tk]); ylim([0 1.4]); yticks(0:0.5:1)
ylabel('\lambda_f [-]'); title('Poślizg koła przedniego')
legend('double', 'fpt', 'Location', 'northeast', 'Orientation', 'horizontal')

subplot(4,1,3)
plot(t, v_f - v_d, 'k', 'LineWidth', 1.2)
grid on; xlim([0 tk])
ylabel('\Deltav [m/s]'); title('Różnica prędkości pojazdu (fpt - double)')

subplot(4,1,4)
plot(t, wf_f - wf_d, 'Color', cf, 'LineWidth', 1.2); hold on
plot(t, wr_f - wr_d, 'Color', cr, 'LineWidth', 1.2)
grid on; xlim([0 tk])
ylabel('\Delta\omega R [m/s]'); xlabel('t [s]'); title('Różnica prędkości kół (fpt - double)')
legend('przód', 'tył', 'Location', 'best', 'Orientation', 'horizontal')
