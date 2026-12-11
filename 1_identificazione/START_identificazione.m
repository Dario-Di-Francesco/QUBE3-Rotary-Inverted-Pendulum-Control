%% START_identificazione.m - Filiera COMPLETA dell'identificazione in un comando
% Uso: da questa cartella  START_identificazione   oppure, dalla cartella del progetto,
%      run 1_identificazione\START_identificazione
%
% All'avvio chiede se eseguire anche l'acquisizione in QLabs:
%   SI     -> filiera completa, circa 8-10 minuti. Prima aprire Quanser Interactive Labs con la
%             scena QUBE-Servo 3 - Pendulum. ALLA FINE DELL'ACQUISIZIONE QLabs VIENE CHIUSO
%             (lancia_Identificazione.m usa taskkill) e il modello Simulink chiuso senza salvare.
%   Invio  -> acquisizione saltata, si usano i dati registrati il 20/10 (circa 1-3 minuti).
%
% FASI
%   1 ACQUISIZIONE  (se SI) acquisizione_QLabs\lancia_Identificazione.m: 8 profili di tensione a
%                   impulsi sul QUBE-Servo 3 in QLabs con lo schema Identificazione.slx; Estrai_Dati.m
%                   estrae i segnali; un file per run. Poi tabella dei profili e 2 figure dei dati.
%   2 ELABORAZIONE  sul Run 3: zero della corrente e coppia tau = Kt*i, finestre di analisi,
%                   velocita' (Savitzky-Golay) contro i tachimetri, forma debole. 1 figura.
%   3 STIMA         Identificazione_3_parametri (beta1 nominale) e Identificazione_Beta_1 (B1):
%                   a) sui dati del 20/10: verifica che le stime coincidano con quelle usate nel
%                      progetto (ESITO: OK / DIVERSE);
%                   b) (se SI) sui dati appena acquisiti: confronto con le stime del 20/10 con le
%                      soglie di stabilita' fissate in Identificazione_Beta_1.m
%                      (beta1 10%, Fv1 25%, Fv2 25%, K 10%).
%   4 MODELLO       parametri ottenuti, validazione sui Run 7-8; figura: pendolo misurato nei Run 7-8
%                   contro il modello con beta1 nominale e con B1 (stessa simulazione dello script di stima).
%
% FILE CREATI (cartelle nuove con data e ora, nulla viene sovrascritto)
%   con SI:   Esecuzioni\<data_ora>\Step_1\Dati e Immagini   (nuova acquisizione)
%             Esecuzioni\<data_ora>\Step_2\...               (stime sui nuovi dati)
%             Esecuzioni\<data_ora>\Filiera\                 (4 figure della filiera)
%   sempre:   Risultati\Step_2\Identificazione\<data_ora>\ e ...\Identificazione_BETA1\<data_ora>\
%             (stime rifatte sui dati del 20/10)
%   senza SI: Risultati\Filiera\<data_ora>\
% I dati del 20/10 (Risultati\Step_1\Dati) e le stime usate nel progetto non vengono mai modificati.
% ATTENZIONE: gli script di stima iniziano con "clear; close all; clc": il workspace viene svuotato.

cd(fileparts(mfilename('fullpath')));
assert(numel(dir(fullfile('Risultati', 'Step_1', 'Dati', '*run*.mat'))) == 8, 'Servono gli 8 run in Risultati\Step_1\Dati.');
assert(isfile(fullfile('Risultati', 'Step_2', 'Identificazione_BETA1', '20261020_110928', 'risultati.mat')), 'Manca la stima storica B1 del 20/10.');
assert(isfile(fullfile('Risultati', 'Step_2', 'Identificazione', '20261020_110839', 'risultati.mat')), 'Manca la stima storica a 3 parametri del 20/10.');
assert(contains(fileread('Identificazione_Beta_1.m'), 'QUBE3_RISULTATI') && ...
       contains(fileread(fullfile('acquisizione_QLabs', 'lancia_Identificazione.m')), 'QUBE3_RISULTATI'), ...
       'Script non aggiornati: eseguire prima CORREGGI_FILIERA_IDENTIFICAZIONE_20261027.');
setenv('QUBE3_RISULTATI', '');      % gli script di stima usano Risultati\ se la variabile e' vuota

fprintf(['\nFILIERA DELL''IDENTIFICAZIONE - QUBE-Servo 3\n' ...
         'Vuoi eseguire anche l''ACQUISIZIONE in QLabs (8 prove, circa 6-7 minuti)?\n' ...
         '  Serve Quanser Interactive Labs aperto sulla scena QUBE-Servo 3 - Pendulum.\n' ...
         '  Alla fine QLabs verra'' CHIUSO automaticamente.\n']);
if strcmp(getenv('QUBE3_SOLO_OFFLINE'), '1')       % lanciato da START_TUTTO: niente QLabs (27/10)
    START_risp = '';  fprintf('(eseguito da START_TUTTO: acquisizione in QLabs saltata)\n');
else
    START_risp = input('Scrivi SI per acquisire, oppure premi Invio per usare i dati del 20/10: ', 's');
end
START_acq = strcmpi(strtrim(START_risp), 'SI');
START_ts = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
START_base = pwd;
if START_acq, START_esec = fullfile(START_base, 'Esecuzioni', START_ts);  mkdir(START_esec);
else,         START_esec = ''; end
% lo stato sopravvive ai "clear" degli script di stima
setappdata(groot, 'START_ID', struct('base', START_base, 'acq', START_acq, 'esec', START_esec, 'ts', START_ts));

%% FASE 1 (esecuzione) - ACQUISIZIONE IN QLabs
if START_acq
    fprintf('\n==================== FASE 1 - ACQUISIZIONE IN QLabs (in corso) ====================\n');
    setenv('QUBE3_RISULTATI', START_esec);
    cd(fullfile(START_base, 'acquisizione_QLabs'));
    try
        lancia_Identificazione
    catch START_err
        fprintf(2, 'Acquisizione non riuscita: %s\nLa filiera prosegue con i dati del 20/10.\n', START_err.message);
    end
    cd(START_base);  setenv('QUBE3_RISULTATI', '');
    if numel(dir(fullfile(START_esec, 'Step_1', 'Dati', '*run*.mat'))) ~= 8
        fprintf(2, 'Nella nuova acquisizione non ci sono 8 run completi: uso i dati del 20/10.\n');
        START_S = getappdata(groot, 'START_ID');  START_S.acq = false;  setappdata(groot, 'START_ID', START_S);
    end
end

%% FASE 3 (esecuzione) - STIME
fprintf('\nStime sui dati del 20/10 (verifica di riproducibilita'')...\n');
try
    Identificazione_3_parametri            % contiene clear; close all; clc
    Identificazione_Beta_1
catch START_err
    setenv('QUBE3_RISULTATI', '');  rethrow(START_err);
end
START_S = getappdata(groot, 'START_ID');
if START_S.acq
    fprintf('\nStime sui dati appena acquisiti...\n');
    setenv('QUBE3_RISULTATI', START_S.esec);
    try
        Identificazione_3_parametri
        Identificazione_Beta_1             % le sue 5 figure restano aperte
    catch START_err
        setenv('QUBE3_RISULTATI', '');  rethrow(START_err);
    end
    setenv('QUBE3_RISULTATI', '');
end

%% Preparazione della presentazione
START_S = getappdata(groot, 'START_ID');  rmappdata(groot, 'START_ID');
START_base = START_S.base;  START_acq = START_S.acq;
if START_acq
    START_radDati = START_S.esec;  START_cartF = fullfile(START_S.esec, 'Filiera');
    START_origine = sprintf('acquisiti ORA (%s)', START_S.ts);
else
    START_radDati = fullfile(START_base, 'Risultati');
    START_cartF = fullfile(START_base, 'Risultati', 'Filiera', START_S.ts);
    START_origine = 'acquisiti in QLabs il 20/10/2026';
end
assert(~isfolder(START_cartF));  mkdir(START_cartF);
START_P = START_nominali(fullfile(START_base, 'parametri_nominali.m'));
START_c = 2*pi/START_P.encoderCountsPerRev;               % 1 passo di encoder [rad]

%% FASE 1 - ACQUISIZIONE (presentazione)
fprintf('\n==================== FASE 1 - ACQUISIZIONE ====================\n');
fprintf(['Schema: acquisizione_QLabs\\Identificazione.slx (collegato a QLabs tramite QUARC). Applica al motore\n' ...
         'un profilo di tensione a impulsi e registra tensione comandata, corrente, encoder e tachimetri.\n' ...
         'Script: acquisizione_QLabs\\lancia_Identificazione.m esegue gli 8 profili (30 s di pausa tra i run);\n' ...
         'Estrai_Dati.m estrae i segnali; un file .mat per run.\n']);
fprintf('Dati mostrati: %s, in %s\n', START_origine, fullfile(START_radDati, 'Step_1', 'Dati'));
if START_acq, fprintf('Immagini di controllo dell''acquisizione: %s\n', fullfile(START_radDati, 'Step_1', 'Immagini')); end
try
    open_system(fullfile(START_base, 'acquisizione_QLabs', 'Identificazione.slx'));
    fprintf('Schema aperto in Simulink per la visualizzazione.\n');
catch START_e
    fprintf('Schema non aperto (%s): probabilmente QUARC non e'' installato.\n', START_e.message);
end
START_f = dir(fullfile(START_radDati, 'Step_1', 'Dati', '*run*.mat'));
START_num = cellfun(@(s) str2double(regexp(s, '(?<=run)\d+', 'match', 'once')), {START_f.name});
[~, START_o] = sort(START_num);  START_f = START_f(START_o);
START_ruolo = {'diagnostico', 'diagnostico', 'stima', 'stima', 'stima', 'stima', 'validazione', 'validazione'};
START_run = cell(1, 8);
fprintf('\nRun  ruolo        impulsi di tensione applicati               durata  passo    |i| max   moto braccio/pendolo\n');
for START_k = 1:8
    START_L = load(fullfile(START_f(START_k).folder, START_f(START_k).name), 'R', 'prova');
    START_run{START_k} = START_L;
    START_pr = START_L.prova.profiloTensione;  START_nz = find(START_pr(:,2) ~= 0);
    START_imp = strjoin(arrayfun(@(j) sprintf('%+.2f V a %.2f s', START_pr(j,2), START_pr(j,1)), START_nz', 'UniformOutput', false), ', ');
    START_R = START_L.R;
    fprintf('%2d   %-11s  %-42s %5.1f s  %.0f ms  %.3f A   %4d / %3d passi\n', START_k, START_ruolo{START_k}, START_imp, ...
        START_R.t(end) - START_R.t(1), 1000*median(diff(START_R.t)), max(abs(START_R.motorCurrentA)), ...
        max(START_R.BaseEncoder) - min(START_R.BaseEncoder), max(START_R.PendulumEncoder) - min(START_R.PendulumEncoder));
end
fprintf('Impulsi piccoli (0.10-0.20 V) per restare nella zona lineare; Run 7-8 con profili diversi, non usati nella stima.\n');

START_fig = gobjects(0);  START_nomeFig = {};
START_fig(end+1) = START_figura('Fase 1 - Ingressi registrati');  START_nomeFig{end+1} = 'fig1_acquisizione_ingressi';
for START_k = 1:8
    START_R = START_run{START_k}.R;  START_pr = START_run{START_k}.prova.profiloTensione;
    subplot(4, 2, START_k);
    yyaxis left;   plot(START_R.t, START_R.motorCommandV, 'LineWidth', 1.2);  hold on;
                   plot(START_pr(:,1), START_pr(:,2), '--k');  ylabel('tensione [V]');
    yyaxis right;  plot(START_R.t, START_R.motorCurrentA, 'LineWidth', 0.8);  ylabel('corrente [A]');
    title(sprintf('Run %d (%s)', START_k, START_ruolo{START_k}));  xlabel('t [s]');  grid on;
    legend({'tensione comandata (registrata)', 'profilo previsto dallo script', 'corrente misurata'}, 'Location', 'best', 'FontSize', 7);
end
sgtitle(sprintf('Fase 1 - Acquisizione (%s): tensione applicata e corrente misurata', START_origine), 'FontWeight', 'bold');
START_fig(end+1) = START_figura('Fase 1 - Risposte registrate');  START_nomeFig{end+1} = 'fig2_acquisizione_risposte';
for START_k = 1:8
    START_R = START_run{START_k}.R;
    subplot(4, 2, START_k);
    yyaxis left;   plot(START_R.t, START_R.BaseEncoder*360/START_P.encoderCountsPerRev, 'LineWidth', 1.1);  ylabel('\theta braccio [deg]');
    yyaxis right;  plot(START_R.t, START_R.PendulumEncoder*360/START_P.encoderCountsPerRev, 'LineWidth', 0.9);  ylabel('\alpha pendolo [deg]');
    title(sprintf('Run %d (%s)', START_k, START_ruolo{START_k}));  xlabel('t [s]');  grid on;
    legend({'\theta braccio (asse sinistro)', '\alpha pendolo (asse destro)'}, 'Location', 'best', 'FontSize', 7);
end
sgtitle('Fase 1 - Acquisizione: risposta di braccio e pendolo (encoder, 1 passo = 0.176 deg)', 'FontWeight', 'bold');

%% FASE 2 - ELABORAZIONE (Run 3, stesse formule di leggiRun in Identificazione_Beta_1.m)
fprintf('\n==================== FASE 2 - ELABORAZIONE DEI DATI (esempio: Run 3) ====================\n');
START_R = START_run{3}.R;  START_t = START_R.t(:);  START_dt = START_t(2) - START_t(1);  START_Ts = 0.5;
START_th = START_c*START_R.BaseEncoder(:);  START_al = START_c*START_R.PendulumEncoder(:);
START_i = START_R.motorCurrentA(:);  START_lsb = min(diff(unique(START_i)));
START_k = find(abs(START_i) >= 3*START_lsb, 1);  if isempty(START_k), START_k = numel(START_i); end
START_i0 = mode(START_i(1:max(START_k - 25, 1)));  START_ic = START_i - START_i0;
START_k0 = find(abs(START_ic) > START_lsb/2 | abs(START_th - START_th(1)) > 1.5*START_c | abs(START_al - START_al(1)) > 1.5*START_c, 1);
START_finB = [max(START_t(1), START_t(START_k0) - START_Ts - 0.1), START_t(end) - 0.2];
START_w = round(1/START_dt);
START_kP = find(movmax(START_al, [START_w 0]) - movmin(START_al, [START_w 0]) >= 4*START_c, 1, 'last');
START_finP = [START_finB(1), min(START_t(START_kP), START_finB(2))];
START_G = pinv((-20:20)'.^(0:3));  START_sg = @(x) conv([x(1)*ones(20,1); x; x(end)*ones(20,1)], flipud(START_G(2,:)')/START_dt, 'valid');
START_thd = START_sg(START_th);  START_ald = START_sg(START_al);
START_tb = START_c*START_R.BaseTachometer(:);  START_tp = START_c*START_R.PendulumTachometer(:);
START_sb = sign(START_thd' * START_tb);  START_sp = sign(START_ald' * START_tp);
fprintf('1) Encoder -> radianti (2*pi/%d rad per passo).\n', START_P.encoderCountsPerRev);
fprintf('2) Zero della corrente: %.4f A (valore piu'' frequente prima dell''impulso); coppia tau = Kt*i, Kt = %.4f N m/A.\n', START_i0, START_P.Kt);
fprintf('3) Finestre: braccio %.2f-%.2f s; pendolo %.2f-%.2f s (finche'' oscilla di almeno 4 passi in 1 s).\n', START_finB, START_finP);
fprintf('4) Velocita'' con filtro di Savitzky-Golay cubico su 41 campioni (usate nei termini non lineari).\n');
fprintf('   Controllo contro i tachimetri (NON usati nella stima): RMS della differenza braccio %.3f, pendolo %.3f rad/s%s\n', ...
    rms(START_thd - START_sb*START_tb), rms(START_ald - START_sp*START_tp), ...
    START_ternario(START_sb < 0 || START_sp < 0, ' (segno del tachimetro invertito nel grafico)', ''));
fprintf(['5) Stima: forma debole delle equazioni di Lagrange. Ogni equazione viene moltiplicata per una\n' ...
         '   funzione test sin^4 lunga %.1f s e integrata; integrando per parti le accelerazioni passano sulla\n' ...
         '   funzione test, quindi non si deriva due volte la misura. Una riga ogni 0.01 s -> minimi quadrati.\n'], START_Ts);
START_fig(end+1) = START_figura('Fase 2 - Elaborazione del Run 3');  START_nomeFig{end+1} = 'fig3_elaborazione_run3';
subplot(3,1,1);
plot(START_t, START_i, 'Color', [.6 .6 .6]);  hold on;  plot(START_t, START_ic, 'LineWidth', 1.1);
yyaxis right;  plot(START_t, START_P.Kt*START_ic*1000, 'LineWidth', 0.8);  ylabel('\tau = K_t i [mN m]');
yyaxis left;  ylabel('corrente [A]');  grid on;  xlabel('t [s]');
legend({'corrente registrata', 'corrente con zero corretto', 'coppia'}, 'Location', 'best');
title('Ingresso: corrente misurata e coppia');
subplot(3,1,2);
plot(START_t, rad2deg(START_th), 'LineWidth', 1.1);  hold on;  plot(START_t, rad2deg(START_al), 'LineWidth', 1.1);
START_y = ylim;
patch(START_finB([1 2 2 1]), START_y([1 1 2 2]), [0 0.45 0.74], 'FaceAlpha', 0.06, 'EdgeColor', 'none');
patch(START_finP([1 2 2 1]), START_y([1 1 2 2]), [0.85 0.33 0.1], 'FaceAlpha', 0.10, 'EdgeColor', 'none');
legend({'\theta braccio', '\alpha pendolo', 'finestra braccio', 'finestra pendolo'}, 'Location', 'best');
ylabel('[deg]');  xlabel('t [s]');  grid on;  title('Angoli misurati e finestre usate nella stima');
subplot(3,1,3);
plot(START_t, START_sp*START_tp, 'Color', [.6 .6 .6]);  hold on;  plot(START_t, START_ald, 'LineWidth', 1.1);
plot(START_t, START_sb*START_tb, 'Color', [.8 .8 .8]);  plot(START_t, START_thd, 'LineWidth', 1.1);
legend({'tachimetro pendolo', 'd\alpha/dt stimata', 'tachimetro braccio', 'd\theta/dt stimata'}, 'Location', 'best');
ylabel('[rad/s]');  xlabel('t [s]');  grid on;  title('Velocita'': Savitzky-Golay (usata) contro tachimetro (solo controllo)');
sgtitle('Fase 2 - Elaborazione dei dati del Run 3', 'FontWeight', 'bold');

%% FASE 3 - STIMA E VERIFICHE
fprintf('\n==================== FASE 3 - STIMA E VERIFICHE ====================\n');
START_casi = {'Identificazione_BETA1', '20261020_110928', 'B1 [beta1 Fv1 Fv2 K]',   [0.10 0.25 0.25 0.10]; ...
              'Identificazione',       '20261020_110839', '3 parametri [Fv1 Fv2 K]', [0.25 0.25 0.10]};
START_esito = true;  START_storiche = cell(2,1);  START_rifatte = cell(2,1);  START_nuove = cell(2,1);
START_cartRif = cell(2,1);  START_cartNuove = cell(2,1);
fprintf('a) Stime rifatte sui dati del 20/10 contro le stime usate nel progetto:\n');
for START_k = 1:2
    START_cc = fullfile(START_base, 'Risultati', 'Step_2', START_casi{START_k,1});
    START_n = START_ultima(START_cc);  START_cartRif{START_k} = fullfile(START_cc, START_n);
    assert(~strcmp(START_n, START_casi{START_k,2}), 'Nessuna nuova stima in %s.', START_cc);
    START_storiche{START_k} = load(fullfile(START_cc, START_casi{START_k,2}, 'risultati.mat'));
    START_rifatte{START_k}  = load(fullfile(START_cartRif{START_k}, 'risultati.mat'));
    START_R0 = START_storiche{START_k};  START_R1 = START_rifatte{START_k};
    START_dB = max(abs(START_R1.B - START_R0.B) ./ abs(START_R0.B));
    START_dT = max(abs(START_R1.T(:) - START_R0.T(:)) ./ max(abs(START_R0.T(:)), eps), [], 'omitnan');
    fprintf('   %-24s storica %s: %s\n   %-24s rifatta %s: %s\n', START_casi{START_k,3}, START_casi{START_k,2}, ...
        mat2str(START_R0.B, 6), '', START_n, mat2str(START_R1.B, 6));
    fprintf('   differenza relativa max: parametri %.2e, tabella degli errori %.2e  ->  ', START_dB, START_dT);
    if START_dB < 1e-9 && START_dT < 1e-9,  fprintf('ESITO: OK (identica)\n');
    elseif START_dB < 1e-6,                  fprintf('ESITO: OK (entro l''arrotondamento numerico)\n');
    else,                                    fprintf('ESITO: DIVERSE\n');  START_esito = false;  end
end
if ~START_esito, warning('Almeno una stima rifatta differisce da quella usata nel progetto.'); end
if START_esito, setenv('QUBE3_ESITO', 'OK'); else, setenv('QUBE3_ESITO', 'DIVERSE'); end   % letto da START_TUTTO (27/10)
if START_acq
    fprintf('b) Stime sui dati appena acquisiti contro le stime usate nel progetto (soglie fissate prima):\n');
    START_nomi = {{'beta1', 'Fv1', 'Fv2', 'K'}, {'Fv1', 'Fv2', 'K'}};
    for START_k = 1:2
        START_cc = fullfile(START_S.esec, 'Step_2', START_casi{START_k,1});
        START_cartNuove{START_k} = fullfile(START_cc, START_ultima(START_cc));
        START_nuove{START_k} = load(fullfile(START_cartNuove{START_k}, 'risultati.mat'));
        START_d = (START_nuove{START_k}.B - START_storiche{START_k}.B) ./ abs(START_storiche{START_k}.B);
        fprintf('   %s\n', START_casi{START_k,3});
        for START_q = 1:numel(START_d)
            fprintf('      %-6s storica %.4e  nuova %.4e  differenza %+6.1f%%  (soglia %2.0f%%)  %s\n', START_nomi{START_k}{START_q}, ...
                START_storiche{START_k}.B(START_q), START_nuove{START_k}.B(START_q), 100*START_d(START_q), ...
                100*START_casi{START_k,4}(START_q), START_ternario(abs(START_d(START_q)) <= START_casi{START_k,4}(START_q), 'entro soglia', 'FUORI SOGLIA'));
        end
    end
    fprintf('   Il progetto usa sempre la stima del 20/10: la nuova acquisizione serve solo da controllo.\n');
end
fprintf('Figure della stima B1 (aperte, e salvate nella sua cartella): posizioni_braccio, posizioni_pendolo\n');
fprintf('(misura contro simulazione con la coppia misurata, stime A e B), rmse, residui, coefficienti.\n');

%% FASE 4 - MODELLO OTTENUTO
fprintf('\n==================== FASE 4 - MODELLO OTTENUTO ====================\n');
fprintf('%-34s %12s %12s %12s %12s\n', '', 'beta1', 'Fv1', 'Fv2', 'K');
fprintf('%-34s %12.4e %12s %12s %12s\n', 'nominale (catalogo)', START_P.beta1, '-', '-', '-');
fprintf('%-34s %12.4e %12.4e %12.4e %12.4e\n', 'variante: beta1 nominale (20/10)', START_P.beta1, START_storiche{2}.B);
fprintf('%-34s %12.4e %12.4e %12.4e %12.4e\n', 'B1: beta1 stimato (20/10, USATO)', START_storiche{1}.B);
if START_acq
    fprintf('%-34s %12.4e %12.4e %12.4e %12.4e\n', 'B1 dai dati appena acquisiti', START_nuove{1}.B);
end
START_val = @(r) r.T(ismember(r.T(:,1), [7 8]) & r.T(:,2) == 2, :);
START_V = START_val(START_rifatte{1});  START_V3 = START_val(START_rifatte{2});
fprintf('Validazione sui Run 7 / 8 del 20/10 (non usati nella stima), RMSE [deg]:\n');
fprintf('   B1:        braccio %.3f / %.3f, pendolo %.3f / %.3f\n', START_V(:,3), START_V(:,4));
fprintf('   variante:  braccio %.3f / %.3f, pendolo %.3f / %.3f\n', START_V3(:,3), START_V3(:,4));
if START_acq
    START_Vn = START_val(START_nuove{1});
    fprintf('   stima rifatta sui dati appena acquisiti, validata sui nuovi Run 7 / 8: braccio %.3f / %.3f, pendolo %.3f / %.3f\n', START_Vn(:,3), START_Vn(:,4));
end
fprintf('Frequenza del pendolo: %.2f Hz misurati; %.2f Hz con B1; %.2f Hz con beta1 nominale.\n', ...
    START_rifatte{1}.fMis, START_rifatte{1}.fLin, START_rifatte{2}.fLin);
fprintf(['Giudizio (riepilogo.txt di B1): beta1, Fv1, K compatibili con i dati (esplorativo); Fv2 NON\n' ...
         'identificato (residuo del pendolo sopra soglia). Stima ESPLORATIVA, validata solo sul gemello QLabs.\n']);
START_fig(end+1) = START_figura('Fase 4 - beta1 nominale contro stimato');  START_nomeFig{end+1} = 'fig4_confronto_beta1';
START_pB  = [START_storiche{1}.B(1), START_P.a1mu, START_P.I2zz, START_P.mu_g, START_storiche{1}.B(2:4)];
START_pB3 = [START_P.beta1,          START_P.a1mu, START_P.I2zz, START_P.mu_g, START_storiche{2}.B];
START_eB = zeros(1,2);  START_eB3 = zeros(1,2);
for START_k = 1:2
    START_D = START_prepara(START_run{6 + START_k}.R, START_P);
    START_XB  = START_simula(START_pB,  START_P, START_D);
    START_XB3 = START_simula(START_pB3, START_P, START_D);
    START_m = START_D.t >= START_D.finP(1) & START_D.t <= START_D.finP(2);
    START_eB(START_k)  = sqrt(mean((START_XB(START_m,2)  - START_D.al(START_m)).^2))*180/pi;
    START_eB3(START_k) = sqrt(mean((START_XB3(START_m,2) - START_D.al(START_m)).^2))*180/pi;
    subplot(2, 1, START_k);
    plot(START_D.t, rad2deg(START_D.al), '.', 'Color', [.55 .55 .55], 'MarkerSize', 6);  hold on;  grid on;
    plot(START_D.t, rad2deg(START_XB3(:,2)), '-', 'Color', [0 0.45 0.74], 'LineWidth', 1.1);
    plot(START_D.t, rad2deg(START_XB(:,2)),  '-', 'Color', [0.85 0.33 0.1], 'LineWidth', 1.4);
    xlim([START_D.finP(1), START_D.finP(2) + 1]);  xlabel('t [s]');  ylabel('\alpha pendolo [deg]');
    legend({'misura QLabs (encoder, passo 0.176 deg)', ...
            sprintf('modello con \\beta_1 nominale (variante): RMSE %.3f deg nella finestra di oscillazione', START_eB3(START_k)), ...
            sprintf('modello B1 con \\beta_1 stimato (usato): RMSE %.3f deg nella finestra di oscillazione', START_eB(START_k))}, 'Location', 'northeast');
    title(sprintf('Run %d (validazione, non usato nella stima): simulazione con la coppia misurata', 6 + START_k));
end
fprintf('Modelli del 20/10 simulati sui Run 7 / 8 %s, RMSE del pendolo nella finestra di oscillazione [deg]:\n', START_origine);
fprintf('   B1 (usato nel progetto): %.3f / %.3f     beta1 nominale: %.3f / %.3f\n', START_eB, START_eB3);
sgtitle(sprintf('Perche'' stimare \\beta_1: frequenza del pendolo %.2f Hz misurata, %.2f Hz con \\beta_1 nominale, %.2f Hz con B1', ...
    START_rifatte{1}.fMis, START_rifatte{2}.fLin, START_rifatte{1}.fLin), 'FontWeight', 'bold');

%% Salvataggio delle figure della filiera e riepilogo dei file
for START_k = 1:numel(START_fig)
    exportgraphics(START_fig(START_k), fullfile(START_cartF, [START_nomeFig{START_k} '.png']), 'Resolution', 200, 'BackgroundColor', 'white');
    savefig(START_fig(START_k), fullfile(START_cartF, [START_nomeFig{START_k} '.fig']));
end
fprintf('\n==================== FILE CREATI ====================\n');
if START_acq
    fprintf('Nuova acquisizione:            %s\n', fullfile(START_S.esec, 'Step_1'));
    fprintf('Stime sui nuovi dati:          %s\n                               %s\n', START_cartNuove{1}, START_cartNuove{2});
end
fprintf('Stime rifatte sui dati 20/10:  %s\n                               %s\n', START_cartRif{1}, START_cartRif{2});
fprintf('Figure della filiera (4):      %s\n', START_cartF);
fprintf('Ogni cartella di stima: riepilogo.txt (output completo), risultati.mat, errori_run.csv, 5 figure .png\n');
clear START_*

%% ---------------------------------------------------------------------
function P = START_nominali(file)
run(file);
v = who;  P = struct();
for q = 1:numel(v), P.(v{q}) = eval(v{q}); end
end

function n = START_ultima(c)
d = dir(c);  d = d([d.isdir] & ~cellfun('isempty', regexp({d.name}, '^\d{8}_\d{6}$', 'once')));
n = sort({d.name});  n = n{end};
end

function f = START_figura(nome)
f = figure('Name', nome, 'NumberTitle', 'off', 'Color', 'w', 'Position', [80 60 1150 760]);
try, theme(f, 'light'); catch, end
end

function D = START_prepara(R, P)
% stesse operazioni di leggiRun in Identificazione_Beta_1.m (Ts = 0.5 s)
c = 2*pi/P.encoderCountsPerRev;  Ts = 0.5;
D.t = R.t(:);  D.dt = D.t(2) - D.t(1);  D.th = c*R.BaseEncoder(:);  D.al = c*R.PendulumEncoder(:);
i = R.motorCurrentA(:);  lsb = min(diff(unique(i)));
k = find(abs(i) >= 3*lsb, 1);  if isempty(k), k = numel(i); end
D.i = i - mode(i(1:max(k - 25, 1)));
k0 = find(abs(D.i) > lsb/2 | abs(D.th - D.th(1)) > 1.5*c | abs(D.al - D.al(1)) > 1.5*c, 1);
finB = [max(D.t(1), D.t(k0) - Ts - 0.1), D.t(end) - 0.2];
w = round(1/D.dt);  kP = find(movmax(D.al, [w 0]) - movmin(D.al, [w 0]) >= 4*c, 1, 'last');
if isempty(kP), D.finP = finB([1 1]); else, D.finP = [finB(1), min(D.t(kP), finB(2))]; end
end

function X = START_simula(p, P, D)
% copia di simula in Identificazione_Beta_1.m: RK4 con coppia misurata tau = Kt*i
k = D.t <= D.t(1) + 0.2;
v = [ones(sum(k),1), D.t(k) - D.t(1)] \ [D.th(k), D.al(k)];
x = [D.th(1); D.al(1); v(2,:)'];
h = D.dt/4;  X = zeros(numel(D.t), 4);
for k = 1:numel(D.t)
    X(k,:) = x';  u = P.Kt*D.i(k);
    for j = 1:4
        k1 = START_dinamica(x, u, p, P);  k2 = START_dinamica(x + h/2*k1, u, p, P);
        k3 = START_dinamica(x + h/2*k2, u, p, P);  k4 = START_dinamica(x + h*k3, u, p, P);
        x = x + h/6*(k1 + 2*k2 + 2*k3 + k4);
    end
end
end

function xd = START_dinamica(x, tau, p, P)
% p = [beta1 a1mu I2zz mu_g Fv1 Fv2 K]  (copia di dinamica in Identificazione_Beta_1.m)
al = x(2);  thd = x(3);  ald = x(4);  s = sin(al);  c = cos(al);
H = [p(1) + p(3)*s^2, -p(2)*c; -p(2)*c, p(3)];
f = [tau - p(3)*sin(2*al)*thd*ald - p(2)*s*ald^2 - p(5)*thd - p(7)*(x(1) - P.theta_ref);
     0.5*p(3)*sin(2*al)*thd^2 - p(6)*ald - p(4)*s];
xd = [thd; ald; H\f];
end

function s = START_ternario(c, a, b)
if c, s = a; else, s = b; end
end
