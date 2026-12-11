%% esegui_prova_LQI.m
% Una prova in QLabs (10 s) con lo schema 2 (LQI originale): simula, controlla l'avvio, salva, analizza.
% Prima: avvio_LQI.m, scena QLabs resettata con pendolo fermo; facoltativo nomeProva = 'LQI_01';
% Il file dei risultati non viene mai sovrascritto.

modello = 'QUBE3_SWINGUP_LQI_ORIGINALE';
if ~exist('nomeProva','var') || isempty(nomeProva)
    nomeProva = ['LQI_' datestr(now,'yyyymmdd_HHMMSS')];
end
fileRisultati = fullfile('risultati', [nomeProva '.mat']);
assert(~isfile(fileRisultati), 'Esiste gia'' %s: scegliere un altro nomeProva', fileRisultati);

out = sim(modello, 'StopTime','10', 'SimulationMode','normal', 'ReturnWorkspaceOutputs','on');

% Controllo dell'avvio (vedi esegui_prova.m dello schema 1)
i0 = out.Pendulum.Time < 0.1;
avvioOK = abs(max(abs(out.Velocity_Pendulum.Data(i0))) - 0.711) < 0.01 && ...
          abs(max(abs(out.Velocity_Base.Data(i0)))     - 0.896) < 0.01;
if ~avvioOK
    warning('Avvio anomalo: la scena QLabs probabilmente non era ferma. Prova da ripetere.');
end

save(fileRisultati, 'out', 'avvioOK', 'p_LQI_vec', 'Kp_LQI', 'Ki_LQI', 'K_LQI_volt', ...
     'p_B', 'p_SU', 'p_RB_vec', 'Ts', 'uLimiteProva', 'thetaStopDeg');
fprintf('Salvato: %s (avvioOK = %d)\n', fileRisultati, avvioOK);

analizza_prova;
clear nomeProva
