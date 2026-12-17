figure; try, theme(gcf,'light'); catch, end
set(gcf, 'WindowStyle','normal', 'Units','centimeters', 'Position',[3 1 20 24])

for k = 1:2
    out = wyn{k};
    tk  = out.v.Time(end);
    fazy = [0.4 0.8 1.2];                        % zmiany faz estymacji

    subplot(5,2,k)
    plot(out.v.Time, squeeze(out.v.Data), 'k', 'LineWidth', 1.5); hold on
    plot(out.w_f.Time, squeeze(out.w_f.Data)*R, '-',  'Color', cf, 'LineWidth', 1.2)
    plot(out.w_r.Time, squeeze(out.w_r.Data)*R, '--', 'Color', cr, 'LineWidth', 1.2)
    xline(fazy, '--', 'Color', szary, 'HandleVisibility', 'off')
    grid on; xlim([0 tk]); ylim([0 56]); yticks(0:10:40)
    ylabel('v [m/s]'); title({NAZWY{k}; 'Prędkość pojazdu i kół'})
    legend('v', '\omega_f R', '\omega_r R', 'Location', 'northeast', 'Orientation', 'horizontal', 'FontSize', 8)

    subplot(5,2,2+k)
    plot(out.lambda_f.Time, squeeze(out.lambda_f.Data), '-',  'Color', cf, 'LineWidth', 1.5); hold on
    plot(out.lambda_r.Time, squeeze(out.lambda_r.Data), '--', 'Color', cr, 'LineWidth', 1.5)
    xline(fazy, '--', 'Color', szary, 'HandleVisibility', 'off')
    grid on; xlim([0 tk]); ylim([0 1.5]); yticks(0:0.5:1)
    ylabel('\lambda [-]'); title('Poślizg')
    legend('przód', 'tył', 'Location', 'northeast', 'Orientation', 'horizontal', 'FontSize', 8)

    subplot(5,2,4+k)
    plot(out.mu_f.Time, squeeze(out.mu_f.Data), '-',  'Color', cf, 'LineWidth', 1.5); hold on
    plot(out.mu_r.Time, squeeze(out.mu_r.Data), '--', 'Color', cr, 'LineWidth', 1.5)
    xline(fazy, '--', 'Color', szary, 'HandleVisibility', 'off')
    grid on; xlim([0 tk]); ylim([0 1.5*mu_max(k)])   % zapas na gorze na legende
    ylabel('\mu [-]'); title('Współczynnik tarcia')
    legend('przód', 'tył', 'Location', 'northeast', 'Orientation', 'horizontal', 'FontSize', 8)

    subplot(5,2,6+k)
    plot(out.v_prim.Time, -squeeze(out.v_prim.Data), 'k', 'LineWidth', 1.2)
    xline(fazy, '--', 'Color', szary, 'HandleVisibility', 'off')
    grid on; xlim([0 tk]); ylim([0 1.4*mu_max(k)*g])
    ylabel('[m/s^2]'); title('Opóźnienie pojazdu')

    subplot(5,2,8+k)
    plot(out.TB_f_zac.Time, squeeze(out.TB_f_zac.Data), '-',  'Color', cf, 'LineWidth', 1.5); hold on
    plot(out.TB_r_zac.Time, squeeze(out.TB_r_zac.Data), '--', 'Color', cr, 'LineWidth', 1.5)
    xline(fazy, '--', 'Color', szary, 'HandleVisibility', 'off')
    grid on; xlim([0 tk]); ylim([0 8000]); yticks(0:4000:8000)
    ylabel('T_B [N·m]'); xlabel('t [s]'); title('Momenty hamujące')
    legend('przód', 'tył', 'Location', 'northeast', 'Orientation', 'horizontal', 'FontSize', 8)
end