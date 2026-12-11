%% START_controllo.m - Controllo: verifica del progetto (offline) e, a richiesta, prove in QLabs
% Uso: da questa cartella  START_controllo   oppure, dalla cartella del progetto,  run 3_controllo\START_controllo
%
% 1 PROGETTO (offline, pochi secondi)   progetto_LQR_D3.m rifa' il progetto del LQR D3 dal modello B1:
%     a) K progettato contro K usato dallo schema (parametri_qube3.m)                -> ESITO
%     b) raggio spettrale con ritardo 0-4 campioni e guadagno 0.3-2, contro la tabella del LEGGIMI -> ESITO
% 2 PROVA REGISTRATA (offline)          metriche e figura della prova FB18 (risultati\FB18_LQR_D3_10s.mat)
% 3 (facoltativa, risposta SI)          prova di 10 s in QLabs con lo schema 1 (swing-up + switch + LQR D3)
% 4 (facoltativa, risposta SI)          prova di 10 s in QLabs con lo schema 2 (stesso swing-up, LQI originale)
% Le prove nuove vanno in risultati\ (schema 1) e confronto_LQI_originale\risultati\ (schema 2), con data e
% ora nel nome: nessun file esistente viene sovrascritto. Eseguito da START_TUTTO, salta le prove in QLabs.

cd(fileparts(mfilename('fullpath')));
CTRL_qui = pwd;
assert(isfile('parametri_qube3.m') && isfile('progetto_LQR_D3.m') && isfile('QUBE3_SWINGUP_LQR.slx'), ...
       'Mancano file di 3_controllo (parametri_qube3.m, progetto_LQR_D3.m, QUBE3_SWINGUP_LQR.slx).');
CTRL_offline = strcmp(getenv('QUBE3_SOLO_OFFLINE'), '1');

%% 1) Progetto rifatto e confrontato con lo schema
fprintf('\n================ 1/2  PROGETTO DEL LQR D3 (offline, modello B1 linearizzato in alto) ================\n');
clear p_B Ts
parametri_qube3;                    % parametri dello schema 1 (B1, swing-up, switch, K usato)
progetto_LQR_D3;                    % stampa K progettato, K nel modello e la tabella del raggio spettrale
CTRL_Kschema = p_LQ_vec(2:5);
CTRL_dK = max(abs(K - CTRL_Kschema));
fprintf('\na) K rifatto ora con dlqr:       [%s]\n', num2str(K, '%9.4f'));
fprintf('   K usato dallo schema 1:      [%s]   (scritto con 3 decimali)\n', num2str(CTRL_Kschema, '%9.4f'));
if CTRL_dK <= 5.0001e-4
    fprintf('   differenza max %.1e -> ESITO: OK (coincide entro l''arrotondamento a 3 decimali)\n', CTRL_dK);
else
    fprintf('   differenza max %.1e -> ESITO: DIVERSE\n', CTRL_dK);
end

CTRL_g = [0.3 0.6 1.0 1.4 2.0];  CTRL_nd = 0:4;
CTRL_rif = [0.9901 0.9902 0.9903 0.9903 0.9904;
            0.9920 0.9920 0.9920 0.9921 0.9921;
            0.9925 0.9926 0.9926 0.9926 0.9926;
            0.9927 0.9928 0.9928 0.9928 1.0014;
            0.9929 0.9929 0.9929 1.0158 1.0575];      % tabella del LEGGIMI (4 decimali)
CTRL_rho = zeros(numel(CTRL_g), numel(CTRL_nd));
for CTRL_i = 1:numel(CTRL_g)
    for CTRL_j = 1:numel(CTRL_nd)
        CTRL_rho(CTRL_i, CTRL_j) = max(abs(eig(CTRL_anello(Ad, Bd, K, CTRL_nd(CTRL_j), CTRL_g(CTRL_i)))));
    end
end
CTRL_dR = max(abs(CTRL_rho(:) - CTRL_rif(:)));
fprintf('b) Raggio spettrale (sul modello LINEARE B1, CALCOLATO ora) contro la tabella del LEGGIMI:\n');
fprintf('   differenza max %.1e', CTRL_dR);
if CTRL_dR <= 0.6e-4
    fprintf(' -> ESITO: OK (coincide entro l''arrotondamento a 4 decimali)\n');
else
    fprintf(' -> ESITO: DIVERSE\n');
end
fprintf(['   Instabile solo con (ritardo 3, guadagno 2) e (ritardo 4, guadagno >= 1.4). Verifica nei soli punti\n' ...
         '   della griglia, non tra un punto e l''altro: non e'' un margine formale.\n']);

%% 2) Prova registrata FB18 (QLabs, 23-26/10): metriche e figura
fprintf('\n================ 2/2  PROVA REGISTRATA IN QLabs: FB18 (swing-up + switch + LQR D3) ================\n');
CTRL_file = fullfile('risultati', 'FB18_LQR_D3_10s.mat');
if isfile(CTRL_file)
    CTRL_S = load(CTRL_file, 'out');  out = CTRL_S.out;
    clear nomeProva                 % cosi' analizza_prova non salva una nuova figura
    analizza_prova;
    sgtitle(fg, 'Prova registrata FB18 in QLabs (schema 1, LQR D3): dati misurati', 'FontWeight', 'bold');
    fprintf('Le altre prove (tabella completa D3 contro LQI): ..\\4_risultati\\START_risultati\n');
else
    fprintf(2, 'Manca %s: parte saltata.\n', CTRL_file);
end

%% 3-4) Prove facoltative in QLabs
if ~CTRL_offline
    fprintf(['\nPROVE IN QLabs (facoltative, 10 s ciascuna). Servono QUARC e Quanser Interactive Labs aperto sulla\n' ...
             'scena QUBE-Servo 3 - Pendulum. Prima di ogni prova resettare la scena: pendolo fermo in basso.\n']);
    CTRL_r = input('Scrivi SI per una prova con lo schema 1 (LQR D3), oppure premi Invio per saltare: ', 's');
    if strcmpi(strtrim(CTRL_r), 'SI')
        input('Resetta la scena QLabs, aspetta il pendolo fermo in basso e premi Invio: ', 's');
        avvio;                                          % parametri e schema 1
        nomeProva = ['D3_' char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'))];
        esegui_prova;                                   % simula 10 s, controlla l'avvio, salva, analizza
        cd(CTRL_qui);
    end
    CTRL_r = input(['Scrivi SI per una prova con lo schema 2 (LQI originale: nelle 6 prove registrate ha perso\n' ...
                    'l''aggancio 2 volte), oppure premi Invio per saltare: '], 's');
    if strcmpi(strtrim(CTRL_r), 'SI')
        input('Resetta la scena QLabs, aspetta il pendolo fermo in basso e premi Invio: ', 's');
        cd(fullfile(CTRL_qui, 'confronto_LQI_originale'));
        avvio_LQI;                                      % stessi parametri + guadagni LQI originali, schema 2
        nomeProva = ['LQI_' char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'))];
        esegui_prova_LQI;
        cd(CTRL_qui);
    end
else
    fprintf('\n(eseguito da START_TUTTO: prove in QLabs saltate)\n');
end
clear CTRL_*

%% ---------------------------------------------------------------------
function Mcl = CTRL_anello(Ad, Bd, K, nd, g)
% Anello chiuso con ritardo di nd campioni sull'ingresso e guadagno g (come in progetto_LQR_D3.m).
% Stato aumentato [x; u(k-nd) ... u(k-1)]; ingresso applicato = g*u(k-nd).
if nd == 0
    Mcl = Ad - g*Bd*K;  return
end
n = 4 + nd;  Mcl = zeros(n);
Mcl(1:4,1:4) = Ad;  Mcl(1:4,5) = g*Bd;
for i = 1:nd-1, Mcl(4+i, 5+i) = 1; end
Mcl(n, 1:4) = -K;
end
