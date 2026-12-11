%% parametri_LQI_originale.m
% Generato da CREA_SCHEMA_LQI_ORIGINALE.m il 27/10/2026 12:47.
% LQI originale: dlqr su B1 linearizzato in alto con ingresso in COPPIA (lancia_LQ_Lin_TD.m,
% Q = diag([1 300 0.1 20]), Qi = 10, R = 10). Richiede p_B e Ts (da ..\parametri_qube3.m).

lqiAbilita = 1;     % 1 = l'LQI prende il comando dentro il latch; 0 = solo swing-up
Kp_LQI = [-0.036831579454541498 -0.57611014435695485 -0.019016643030949642 -0.069731393354081947];   % [N m/rad, N m/rad, N m s/rad, N m s/rad] da parametri_controllo_LQ_B1_TD_20261023_200327.mat (Kp_aug_LQ_b1_d)
Ki_LQI = 2.0699410241348374e-18;   % da Ki_aug_LQ_b1_d: praticamente nullo (nel progetto lo stato "integrale" era un ritardo)
lqiIn  = [0.26179938779914941 5 0.69813170079773179 5];   % entrata: stesse soglie dello schema 1
lqiOut = [0.52359877559829882 0.95993108859688125];   % uscita: stesse soglie dello schema 1
% pLQ = [abilita, Kp(1:4), Ki, soglie di entrata (4), soglie di uscita (2), Ra/Kt, Kb, Ts]
p_LQI_vec = [lqiAbilita, Kp_LQI, Ki_LQI, lqiIn, lqiOut, p_B.Ra/p_B.Kt, p_B.Kb, Ts];

% Stessa legge (con Ki ~ 0) espressa direttamente in volt, solo per confronto con K_D3:
K_LQI_volt = (p_B.Ra/p_B.Kt)*Kp_LQI - [0 0 p_B.Kb 0];
