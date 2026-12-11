%% avvio.m
% Prepara MATLAB per le prove sul QUBE-Servo 3 virtuale (QLabs).
% Carica i parametri e apre il modello. NON lancia simulazioni e NON invia tensioni.
%
% Uso: dalla cartella della consegna, scrivere  avvio

bdclose('all');                                     % chiude eventuali modelli aperti
cartellaConsegna = fileparts(mfilename('fullpath'));
cd(cartellaConsegna);

parametri_qube3;                                    % tutte le variabili usate dal modello

modello = 'QUBE3_SWINGUP_LQR';
load_system(modello);
open_system(modello);

fprintf('\nModello %s pronto. Ts = %g s, limite tensione = +/-%g V, Stop braccio = %g deg.\n', ...
        modello, Ts, uLimiteProva, thetaStopDeg);
fprintf('Switch verso l''LQR: %s.\n', string(p_LQ_vec(1) == 1));
fprintf('Per una prova: resettare la scena QLabs, poi  nomeProva = ''PROVA_01''; esegui_prova\n\n');
