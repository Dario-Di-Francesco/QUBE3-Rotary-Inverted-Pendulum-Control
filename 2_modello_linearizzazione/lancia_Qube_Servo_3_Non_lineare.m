clear all, close all, clc;
modello = 'Qube_Servo_3_Non_lineare';
cartella = fileparts(mfilename('fullpath'));
if isempty(cartella), cartella = pwd; end
base = fullfile(fileparts(cartella), '1_identificazione');   % cartella accanto a 2_modello_linearizzazione

%% Parametri stimati: variabile B delle esecuzioni STORICHE del 20/10 (selezione fissa, 27/10)
S_b1 = load(fullfile(base, 'Risultati', 'Step_2', 'Identificazione_BETA1', '20261020_110928', 'risultati.mat'), 'B');  p_b1 = S_b1.B;   % [beta1 Fv1 Fv2 K]
S_3  = load(fullfile(base, 'Risultati', 'Step_2', 'Identificazione', '20261020_110839', 'risultati.mat'), 'B');  p_3 = S_3.B;   % [Fv1 Fv2 K]
fprintf('p_b1 = [beta1 Fv1 Fv2 K] = %s\n', mat2str(p_b1, 4));
fprintf('p_3  = [Fv1 Fv2 K]       = %s\n', mat2str(p_3, 4));

%% Parametri nominali e struct per il blocco MATLAB Function
run(fullfile(base, 'parametri_nominali.m'));

%% Parametri nominali
run(fullfile(base, 'parametri_nominali.m'));

p.beta1     = beta1;
p.I2zz      = I2zz;
p.a1mu      = a1mu;
p.mu_g      = mu_g;
p.Kt        = Kt;
p.Kb        = Kb;
p.Ra        = Ra;
p.theta_ref = theta_ref;

% Tipo di ingresso: coppia motrice
p.ingressoCoppia = true;

%% Apertura del modello
open_system(modello);

%% Simulazione primo dataset 3 parametri
% Parametri provenienti dall'identificazione a 3 incognite
p.Fv1 = p_3(1);
p.Fv2 = p_3(2);
p.K   = p_3(3);
p_A=p;
[A_down_3,B_down_3,C_down_3,D_down_3,A_up_3,B_up_3,C_up_3,D_up_3]=linearizzazione(modello)

r_ctrb_down_3 = rank(ctrb(A_down_3,B_down_3))
r_ctrb_up_3   = rank(ctrb(A_up_3,B_up_3))

C_encoder_3 = C_down_3(1:2,:);

r_obsv_down_3 = rank(obsv(A_down_3,C_encoder_3))
r_obsv_up_3   = rank(obsv(A_up_3,C_encoder_3))

%% Simulazione primo dataset 4 parametri beta_1
% Parametri provenienti dall'identificazione a 3 incognite
p.beta1 = p_b1(1);
p.Fv1   = p_b1(2);
p.Fv2   = p_b1(3);
p.K     = p_b1(4);
p_B=p;
[A_down_b1,B_down_b1,C_down_b1,D_down_b1,A_up_b1,B_up_b1,C_up_b1,D_up_b1]=linearizzazione(modello)

r_ctrb_down_b1 = rank(ctrb(A_down_b1,B_down_b1))
r_ctrb_up_b1   = rank(ctrb(A_up_b1,B_up_b1))

C_encoder_b1 = C_down_b1(1:2,:);

r_obsv_down_b1 = rank(obsv(A_down_b1,C_encoder_b1))
r_obsv_up_b1   = rank(obsv(A_up_b1,C_encoder_b1))
%% Cartella risultati linearizzazione
%% Cartella risultati matrici linearizzate

timestamp = datestr(now,'yyyymmdd_HHMMSS');

cartella_matrici = fullfile(cartella, ...
    'RISULTATI_LINEARI', 'Matrici_Sistema', timestamp);

if ~exist(cartella_matrici, 'dir')
    mkdir(cartella_matrici);
end
%% Salvataggio matrici linearizzate


%% Salvataggio matrici linearizzate

save(fullfile(cartella_matrici, 'matrici_linearizzate.mat'), ...
    'A_down_3','B_down_3','C_down_3','D_down_3', ...
    'A_up_3','B_up_3','C_up_3','D_up_3', ...
    'A_down_b1','B_down_b1','C_down_b1','D_down_b1', ...
    'A_up_b1','B_up_b1','C_up_b1','D_up_b1', ...
    'p_A','p_B');

