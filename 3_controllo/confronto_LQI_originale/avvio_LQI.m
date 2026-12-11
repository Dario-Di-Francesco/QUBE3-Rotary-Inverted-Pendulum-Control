%% avvio_LQI.m
% Prepara MATLAB per le prove con lo schema 2: swing-up + switch + LQI ORIGINALE
% (implementazione corretta). NON lancia simulazioni e NON invia tensioni.
%
% Uso: dalla cartella confronto_LQI_originale, scrivere  avvio_LQI

bdclose('all');
cartella = fileparts(mfilename('fullpath'));
cd(cartella);

run(fullfile(cartella, '..', 'parametri_qube3.m'));   % swing-up, B1, Ts, Stop: IDENTICI allo schema 1
parametri_LQI_originale;                             % guadagni e soglie dell'LQI originale

modello = 'QUBE3_SWINGUP_LQI_ORIGINALE';
load_system(modello);
open_system(modello);

fprintf('\nModello %s pronto (LQI originale, implementazione corretta).\n', modello);
fprintf('Kp (coppia) = [%s], Ki = %g\n', num2str(Kp_LQI, '%9.4f'), Ki_LQI);
fprintf('Stessa legge espressa in volt: [%s]\n', num2str(K_LQI_volt, '%9.3f'));
fprintf('Per una prova: resettare la scena QLabs, poi  nomeProva = ''LQI_01''; esegui_prova_LQI\n\n');
