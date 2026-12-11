%% esegui_prova.m
% Esegue UNA prova in QLabs (10 s), controlla che sia partita da fermo, salva e analizza.
%
% Prima della prova:
%   1) avvio.m eseguito;
%   2) scena QLabs resettata, pendolo fermo in basso;
%   3) facoltativo: nomeProva = 'PROVA_01';   (altrimenti viene usata data e ora)
% Il file dei risultati non viene mai sovrascritto.

modello = 'QUBE3_SWINGUP_LQR';
if ~exist('nomeProva','var') || isempty(nomeProva)
    nomeProva = ['PROVA_' datestr(now,'yyyymmdd_HHMMSS')];
end
fileRisultati = fullfile('risultati', [nomeProva '.mat']);
assert(~isfile(fileRisultati), 'Esiste gia'' %s: scegliere un altro nomeProva', fileRisultati);

out = sim(modello, 'StopTime','10', 'SimulationMode','normal', 'ReturnWorkspaceOutputs','on');

% Controllo dell'avvio: partendo da fermo, i primi 0.1 s sono sempre identici
% (|alphaDot|max = 0.711 rad/s, |thetaDot|max = 0.896 rad/s). Un valore diverso indica
% che la scena non era stata resettata: la prova va ripetuta e non va contata.
i0 = out.Pendulum.Time < 0.1;
avvioOK = abs(max(abs(out.Velocity_Pendulum.Data(i0))) - 0.711) < 0.01 && ...
          abs(max(abs(out.Velocity_Base.Data(i0)))     - 0.896) < 0.01;
if ~avvioOK
    warning('Avvio anomalo: la scena QLabs probabilmente non era ferma. Prova da ripetere.');
end

save(fileRisultati, 'out', 'avvioOK', 'p_B', 'p_SU', 'p_RB_vec', 'p_LQ_vec', ...
     'Ts', 'uLimiteProva', 'thetaStopDeg');
fprintf('Salvato: %s (avvioOK = %d)\n', fileRisultati, avvioOK);

analizza_prova;
clear nomeProva
