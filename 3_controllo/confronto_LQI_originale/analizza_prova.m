%% analizza_prova.m
% Metriche e grafici di una prova. Richiede nel workspace: out, p_LQ_vec, uLimiteProva, Ts.
% Per analizzare una prova salvata:  load('risultati/FB18_LQR_D3_10s.mat'); analizza_prova
% Se nomeProva e' definito, la figura viene salvata in risultati\<nomeProva>.png e .fig
%   es.:  nomeProva = 'FB18_LQR_D3_10s'; load(['risultati/' nomeProva '.mat']); analizza_prova; clear nomeProva

ts  = @(n) out.get(n);
dat = @(n) squeeze(double(ts(n).Data));
t   = ts('Vm').Time;
Vm  = dat('Vm');   uSU = dat('u_SU_graduale') + dat('u_start');
q   = dat('qLQR'); eA  = rad2deg(dat('eAlphaLQR'));
th  = rad2deg(dat('Base'));  al = rad2deg(dat('Pendulum'));

if t(end) < 9.99, fprintf('\nDurata: %.3f s: prova interrotta dallo Stop di sicurezza sul braccio\n', t(end));
else,             fprintf('\nDurata: %.3f s (prova completa)\n', t(end)); end

% Con lo switch spento Vm deve coincidere con la tensione dello swing-up saturata
if p_LQ_vec(1) == 0
    dV = max(abs(Vm - min(max(uSU, -uLimiteProva), uLimiteProva)));
    fprintf('Switch spento: max|Vm - sat(swing-up)| = %g\n', dV);
end

fprintf('Apice massimo del pendolo: %.1f deg (180 = verticale); |theta| max = %.1f deg\n', ...
        max(abs(mod(al+180,360)-180)), max(abs(th)));

% Intervalli in cui il latch dello switch e' attivo (con switch spento: "in ombra")
d = diff([0; q(:) > 0.5; 0]);  i0 = find(d == 1);  i1 = find(d == -1) - 1;
if isempty(i0), fprintf('Latch: mai attivato\n'); end
for k = 1:numel(i0)
    a = i0(k);  b = i1(k);
    fprintf('Latch %d: da %.3f s per %.3f s | ingresso e = %.1f deg, theta = %.1f deg | nel latch |e|max = %.1f, |theta|max = %.1f deg\n', ...
            k, t(a), t(b)-t(a)+Ts, eA(a), th(a), max(abs(eA(a:b))), max(abs(th(a:b))));
end
if p_LQ_vec(1) == 1 && ~isempty(i0)
    fin = t >= t(end) - 2;
    fprintf('Ultimi 2 s: latch attivo %.0f%%, |e|max = %.1f deg, |theta|max = %.1f deg, |Vm|max = %.2f V\n', ...
            100*mean(q(fin) > 0.5), max(abs(eA(fin))), max(abs(th(fin))), max(abs(Vm(fin))));
end

% Grafici
% Grafici: sempre sfondo bianco, griglia e testi neri (anche se MATLAB e' in tema scuro)
fg = figure('Name','Prova QUBE-Servo 3','Color','w');
try, theme(fg, 'light'); catch, end                 % R2025: forza il tema chiaro sulla figura
blu = [0 0.3 0.75];
ax(1) = subplot(4,1,1); plot(t, abs(mod(al+180,360)-180), 'Color', blu, 'LineWidth', 1.1);
yline(180, '--k'); ylabel('|\alpha| [deg]'); title('Angolo del pendolo (0 = in basso, 180 = verticale)');
ax(2) = subplot(4,1,2); plot(t, th, 'Color', blu, 'LineWidth', 1.1);
ylabel('\theta [deg]'); title('Angolo del braccio');
ax(3) = subplot(4,1,3); plot(t, Vm, 'Color', blu, 'LineWidth', 0.8);
ylabel('V_m [V]'); title('Tensione al motore');
ax(4) = subplot(4,1,4); plot(t, q, 'Color', blu, 'LineWidth', 1.1); ylim([-0.1 1.1]);
ylabel('latch'); xlabel('t [s]'); title('Switch: 0 = swing-up, 1 = LQR');
for k = 1:4
    set(ax(k), 'Color','w', 'XColor','k', 'YColor','k', 'GridColor','k', 'GridAlpha',0.25, ...
        'LineWidth',0.8, 'FontSize',10, 'Box','on');
    grid(ax(k), 'on');
    ax(k).Title.Color = 'k';  ax(k).Title.FontWeight = 'bold';  ax(k).Title.FontSize = 11;
    ax(k).XLabel.Color = 'k'; ax(k).YLabel.Color = 'k';
end
% legenda in ogni grafico (27/10)
legend(ax(1), {'|\alpha| pendolo (misurato, QLabs)', 'verticale (180 deg)'}, 'Location', 'southeast');
legend(ax(2), {'\theta braccio (misurato, QLabs)'}, 'Location', 'best');
legend(ax(3), {'V_m tensione comandata al motore (dopo la saturazione a \pm10 V)'}, 'Location', 'best');
legend(ax(4), {'stato dello switch (0 = swing-up, 1 = LQR)'}, 'Location', 'best');
linkaxes(ax, 'x');  xlim(ax(1), [t(1) t(end)]);

% Salvataggio della figura in risultati\ (PNG e FIG) se nomeProva e' definito; mai sovrascritta
if exist('nomeProva','var') && ~isempty(nomeProva)
    sgtitle(fg, strrep(nomeProva, '_', '\_'), 'Color','k', 'FontWeight','bold');
    fileFig = fullfile('risultati', nomeProva);
    if isfile([fileFig '.png']) || isfile([fileFig '.fig'])
        warning('Figura di %s gia'' presente: non la sovrascrivo', nomeProva);
    else
        exportgraphics(fg, [fileFig '.png'], 'Resolution', 200, 'BackgroundColor', 'white');
        savefig(fg, [fileFig '.fig']);
        fprintf('Figura salvata: %s.png e %s.fig\n', fileFig, fileFig);
    end
end
