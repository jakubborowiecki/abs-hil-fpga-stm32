% Petla otwarta (skok lub prostokat): jeden rysunek, 5 paneli
% Najpierw: uno_data; w modelu blok Constant = 1 (skok) lub 2 (prostokat); out = sim('mil_double_s5','StopTime','10');

T_KONIEC = [];      % [] = caly przebieg; np. 0.3 = przyblizenie poczatku hamowania

v = squeeze(out.v.Data);
t_stop = out.v.Time(end);
droga  = out.car_distance.Data(end);
fprintf('t = %.3f s, droga = %.2f m, v na koncu = %.3f m/s\n', t_stop, droga, v(end));
if isempty(T_KONIEC), xk = t_stop; else, xk = T_KONIEC; end
if exist('R','var'), Rk = R; else, Rk = 0.326; end
cf = [0.00 0.45 0.74];   cr = [0.85 0.33 0.10];     % przod niebieski, tyl pomaranczowy

figure; try, theme(gcf,'light'); catch, end
set(gcf, 'WindowStyle','normal', 'Units','centimeters', 'Position',[3 1 16 23])

subplot(5,1,1)
plot(out.v.Time, v, 'k', 'LineWidth', 1.5); hold on
plot(out.w_f.Time, squeeze(out.w_f.Data)*Rk, '-',  'Color', cf, 'LineWidth', 1.2)
plot(out.w_r.Time, squeeze(out.w_r.Data)*Rk, '--', 'Color', cr, 'LineWidth', 1.2)
grid on; xlim([0 xk]); ylim([0 56]); yticks(0:10:40)       % zapas na gorze na legende
ylabel('v [m/s]'); title('Prędkość pojazdu i kół')
xline(0.4, '--k', 'LineWidth', 0.8)
xline(0.8, '--k', 'LineWidth', 0.8)
xline(1.2, '--k', 'LineWidth', 0.8)
legend('v', '\omega_f R', '\omega_r R', 'Location', 'northeast', 'Orientation', 'horizontal')

subplot(5,1,2)
plot(out.lambda_f.Time, squeeze(out.lambda_f.Data), '-',  'Color', cf, 'LineWidth', 1.5); hold on
plot(out.lambda_r.Time, squeeze(out.lambda_r.Data), '--', 'Color', cr, 'LineWidth', 1.5)
grid on; xlim([0 xk]); ylim([0 1.5]); yticks(0:0.5:1)
ylabel('\lambda [-]'); title('Poślizg')
xline(0.4, '--k', 'LineWidth', 0.8)
xline(0.8, '--k', 'LineWidth', 0.8)
xline(1.2, '--k', 'LineWidth', 0.8)
legend('przód', 'tył', 'Location', 'northeast', 'Orientation', 'horizontal')

subplot(5,1,3)
plot(out.mu_f.Time, squeeze(out.mu_f.Data), '-',  'Color', cf, 'LineWidth', 1.5); hold on
plot(out.mu_r.Time, squeeze(out.mu_r.Data), '--', 'Color', cr, 'LineWidth', 1.5)
grid on; xlim([0 xk]); ylim([0 1.8]); yticks(0:0.5:1)
ylabel('\mu [-]'); title('Współczynnik tarcia')
xline(0.4, '--k', 'LineWidth', 0.8)
xline(0.8, '--k', 'LineWidth', 0.8)
xline(1.2, '--k', 'LineWidth', 0.8)
legend('przód', 'tył', 'Location', 'northeast', 'Orientation', 'horizontal')

subplot(5,1,4)
plot(out.v_prim.Time, -squeeze(out.v_prim.Data), 'k', 'LineWidth', 1.2)
grid on; xlim([0 xk]); ylim([0 12])
xline(0.4, '--k', 'LineWidth', 0.8)
xline(0.8, '--k', 'LineWidth', 0.8)
xline(1.2, '--k', 'LineWidth', 0.8)
ylabel('[m/s^2]'); title('Opóźnienie pojazdu')

subplot(5,1,5)
plot(out.TB_f_zad.Time, squeeze(out.TB_f_zad.Data), ':', 'Color', cf, 'LineWidth', 1.2); hold on
plot(out.TB_r_zad.Time, squeeze(out.TB_r_zad.Data), ':', 'Color', cr, 'LineWidth', 1.2)
plot(out.TB_f_zac.Time, squeeze(out.TB_f_zac.Data), '-',  'Color', cf, 'LineWidth', 1.5)
plot(out.TB_r_zac.Time, squeeze(out.TB_r_zac.Data), '--', 'Color', cr, 'LineWidth', 1.5)
grid on; xlim([0 xk]); ylim([0 12000]); yticks(0:4000:8000)
xline(0.4, '--k', 'LineWidth', 0.8)
xline(0.8, '--k', 'LineWidth', 0.8)
xline(1.2, '--k', 'LineWidth', 0.8)
ylabel('T_B [N·m]'); xlabel('t [s]'); title('Momenty hamujące')
legend('zadany przód', 'zadany tył', 'przód', 'tył', 'Location', 'northeast', 'NumColumns', 2)