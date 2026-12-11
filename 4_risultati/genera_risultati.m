%% genera_risultati.m  - Tabella E1 e figure del capitolo 7 (etichette in INGLESE per la tesina)
% Legge SOLO i MAT delle prove QLabs gia' salvate:
%   ..\3_controllo\risultati\                          (LQR D3, schema 1)
%   ..\3_controllo\confronto_LQI_originale\risultati\  (guadagni LQI originali, schema 2)
% Scrive in questa cartella (file derivati e rigenerabili, quindi sovrascritti a ogni esecuzione):
%   tabella_E1_D3_vs_LQI.csv              una riga per prova, separatore ';'
%   figure\fig_D3_FB18.png/.pdf           swing-up e stabilizzazione con D3 (prova FB18)
%   figure\fig_D3_vs_LQI.png/.pdf         errore del pendolo e tensione dopo lo switch, D3 contro LQI
% Non lancia simulazioni e non modifica i MAT.

qui  = fileparts(mfilename('fullpath'));
rD3  = fullfile(qui, '..', '3_controllo', 'risultati');
rLQI = fullfile(qui, '..', '3_controllo', 'confronto_LQI_originale', 'risultati');
prove = { ...
  'LQR D3', rD3, 'FB18_LQR_D3_10s';      'LQR D3', rD3, 'FB18R1_LQR_D3_10s';
  'LQR D3', rD3, 'FB18R2bis_LQR_D3_10s'; 'LQR D3', rD3, 'FB18R3_LQR_D3_10s';
  'LQR D3', rD3, 'VERIFICA_CONSEGNA';    'LQR D3', rD3, 'VERIFICA_CONSEGNA_2';
  'LQI originale', rLQI, 'LQI_01'; 'LQI originale', rLQI, 'LQI_02'; 'LQI originale', rLQI, 'LQI_03';
  'LQI originale', rLQI, 'LQI_04'; 'LQI originale', rLQI, 'LQI_05'; 'LQI originale', rLQI, 'LQI_06'};
% Esclusa: FB18R2 (avvio non da fermo: velocita' nei primi 0.1 s diverse dal riferimento).

%% 1. Metriche (definizioni identiche per tutte le prove)
% aggancio   istante in cui il latch dello switch passa a 1 [s]
% durata     durata del primo intervallo di latch [s]
% tenuta     1 se il latch resta attivo fino a 10 s
% e0, th0    errore del pendolo dalla verticale e angolo del braccio all'aggancio [deg]
% thMax      |theta| massimo durante il latch [deg]
% sat, VmRMS percentuale di campioni con |Vm| >= 9.9 V e tensione efficace, nel latch,
%            da 0.5 s dopo l'aggancio (esclude il transitorio iniziale) [%] [V]
% eFin,thFin |e_alpha| e |theta| massimi negli ultimi 2 s, solo se la prova arriva a 10 s [deg]
n = size(prove, 1);
C = struct('controllore', {}, 'prova', {}, 'avvioOK', {}, 'aggancio', {}, 'durata', {}, 'tenuta', {}, ...
           'e0', {}, 'th0', {}, 'thMax', {}, 'sat', {}, 'VmRMS', {}, 'eFin', {}, 'thFin', {});
dati = cell(n, 1);
for k = 1:n
    S = load(fullfile(prove{k,2}, [prove{k,3} '.mat']), 'out');  o = S.out;
    t  = o.Vm.Time;  Vm = squeeze(double(o.Vm.Data));
    q  = squeeze(double(o.qLQR.Data)) > 0.5;
    eA = rad2deg(squeeze(double(o.eAlphaLQR.Data)));
    th = rad2deg(squeeze(double(o.Base.Data)));
    al = rad2deg(squeeze(double(o.Pendulum.Data)));
    vp = squeeze(double(o.Velocity_Pendulum.Data));  vb = squeeze(double(o.Velocity_Base.Data));
    a0 = t < 0.1;
    avvio = abs(max(abs(vp(a0))) - 0.711) < 0.01 && abs(max(abs(vb(a0))) - 0.896) < 0.01;
    i0 = find(q, 1);  i1 = i0 + find(~q(i0:end), 1) - 2;  if isempty(i1), i1 = numel(t); end
    m  = false(size(t));  m(i0:i1) = true;  m = m & t > t(i0) + 0.5;
    tenuta = t(end) >= 9.99 && i1 == numel(t);
    fin = t >= t(end) - 2;
    r.controllore = prove{k,1};  r.prova = prove{k,3};  r.avvioOK = double(avvio);
    r.aggancio = t(i0);  r.durata = t(i1) - t(i0) + 0.002;  r.tenuta = double(tenuta);
    r.e0 = eA(i0);  r.th0 = th(i0);  r.thMax = max(abs(th(i0:i1)));
    if any(m), r.sat = 100*mean(abs(Vm(m)) >= 9.9);  r.VmRMS = rms(Vm(m)); else, r.sat = NaN;  r.VmRMS = NaN; end
    if tenuta, r.eFin = max(abs(eA(fin)));  r.thFin = max(abs(th(fin))); else, r.eFin = NaN;  r.thFin = NaN; end
    C(k) = r;
    dati{k} = struct('t', t, 'Vm', Vm, 'q', q, 'eA', eA, 'th', th, 'al', al, 'i0', i0);
end
T = struct2table(C);
fileCSV = fullfile(qui, 'tabella_E1_D3_vs_LQI.csv');
writetable(T, fileCSV, 'Delimiter', ';');
disp(T);
fprintf('Scritta %s\n', fileCSV);
for c = {'LQR D3', 'LQI originale'}
    s = T(strcmp(T.controllore, c{1}), :);  h = s.tenuta == 1;
    fprintf('%-14s prove %d, avvio ok %d, tenute %d | nelle tenute: sat %.1f-%.1f %%, VmRMS %.2f-%.2f V, eFin %.2f-%.2f deg, thFin %.2f-%.2f deg\n', ...
        c{1}, height(s), sum(s.avvioOK), sum(h), min(s.sat(h)), max(s.sat(h)), min(s.VmRMS(h)), max(s.VmRMS(h)), ...
        min(s.eFin(h)), max(s.eFin(h)), min(s.thFin(h)), max(s.thFin(h)));
end

%% 2. Figure (inglese, sfondo bianco)
cartFig = fullfile(qui, 'figure');  if ~isfolder(cartFig), mkdir(cartFig); end
blu = [0 0.3 0.75];  ros = [0.8 0.15 0.1];

% Figura 1: prova FB18 completa
d = dati{1};
f1 = figure('Color', 'w', 'Position', [100 100 800 700]);  try, theme(f1, 'light'); catch, end
ax = gobjects(4,1);
ax(1) = subplot(4,1,1); plot(d.t, abs(mod(d.al + 180, 360) - 180), 'Color', blu, 'LineWidth', 1.1); yline(180, '--k');
ylabel('|\alpha| [deg]'); title('Pendulum angle (0 = down, 180 = upright)');
ax(2) = subplot(4,1,2); plot(d.t, d.th, 'Color', blu, 'LineWidth', 1.1); ylabel('\theta [deg]'); title('Arm angle');
ax(3) = subplot(4,1,3); plot(d.t, d.Vm, 'Color', blu, 'LineWidth', 0.8); ylabel('V_m [V]'); title('Motor voltage');
ax(4) = subplot(4,1,4); plot(d.t, d.q, 'Color', blu, 'LineWidth', 1.1); ylim([-0.1 1.1]); ylabel('switch');
xlabel('t [s]'); title('Controller: 0 = swing-up, 1 = LQR');
% legend in every plot (27/10)
legend(ax(1), {'|\alpha| pendulum angle (measured, QLabs)', 'upright (180 deg)'}, 'Location', 'southeast');
legend(ax(2), {'\theta arm angle (measured, QLabs)'}, 'Location', 'best');
legend(ax(3), {'V_m commanded motor voltage (after \pm10 V saturation)'}, 'Location', 'best');
legend(ax(4), {'switch state (0 = swing-up, 1 = LQR)'}, 'Location', 'best');
stile(ax);  linkaxes(ax, 'x');  xlim(ax(1), [0 d.t(end)]);
salva(f1, fullfile(cartFig, 'fig_D3_FB18'));

% Figura 2: dopo lo switch, D3 (FB18) contro guadagni LQI originali (LQI_01)
dD = dati{1};  dL = dati{7};
f2 = figure('Color', 'w', 'Position', [100 100 800 520]);  try, theme(f2, 'light'); catch, end
bx = gobjects(2,1);
bx(1) = subplot(2,1,1); hold on;
plot(dL.t - dL.t(dL.i0), dL.eA, 'Color', ros, 'LineWidth', 0.9);
plot(dD.t - dD.t(dD.i0), dD.eA, 'Color', blu, 'LineWidth', 1.2);
ylabel('e_\alpha [deg]'); title('Pendulum error from upright after switching');
legend({'original LQI gains (run LQI\_01)', 'redesigned LQR (run FB18)'}, 'Location', 'northeast');
bx(2) = subplot(2,1,2); hold on;
plot(dL.t - dL.t(dL.i0), dL.Vm, 'Color', ros, 'LineWidth', 0.6);
plot(dD.t - dD.t(dD.i0), dD.Vm, 'Color', blu, 'LineWidth', 1.0);
ylabel('V_m [V]'); xlabel('time since switching [s]'); title('Motor voltage after switching');
legend(bx(2), {'original LQI gains (run LQI\_01)', 'redesigned LQR (run FB18)'}, 'Location', 'northeast');   % legend in every plot (27/10)
stile(bx);  linkaxes(bx, 'x');  xlim(bx(1), [-0.2 3]);
salva(f2, fullfile(cartFig, 'fig_D3_vs_LQI'));
fprintf('Figure salvate in %s\n', cartFig);

function stile(ax)
for k = 1:numel(ax)
    set(ax(k), 'Color', 'w', 'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.25, ...
        'LineWidth', 0.8, 'FontSize', 10, 'Box', 'on');
    grid(ax(k), 'on');
    ax(k).Title.Color = 'k';  ax(k).Title.FontWeight = 'bold';
end
end

function salva(f, base)
exportgraphics(f, [base '.png'], 'Resolution', 300, 'BackgroundColor', 'white');
exportgraphics(f, [base '.pdf'], 'ContentType', 'vector', 'BackgroundColor', 'white');
end
