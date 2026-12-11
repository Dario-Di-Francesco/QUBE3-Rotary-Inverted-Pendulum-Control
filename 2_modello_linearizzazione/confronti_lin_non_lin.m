clear all, close all, clc;

%% Caricamento delle matrici dell'ultima linearizzazione disponibile
cartella = fileparts(mfilename('fullpath'));
if isempty(cartella), cartella = pwd; end

cartella_matrici = fullfile(cartella, 'RISULTATI_LINEARI', 'Matrici_Sistema');
if ~isfolder(cartella_matrici)
    error('Cartella delle matrici non trovata: %s', cartella_matrici);
end

% Individua le sottocartelle nel formato aaaammgg_HHMMSS
sottocartelle = dir(cartella_matrici);
sottocartelle = sottocartelle([sottocartelle.isdir]);
sottocartelle = sottocartelle(~cellfun('isempty', ...
    regexp({sottocartelle.name}, '^\d{8}_\d{6}$', 'once')));

% La data nel nome consente di ordinare le esecuzioni dalla piu' recente
[~, ordine] = sort(string({sottocartelle.name}), 'descend');
file_matrici = '';
for i = ordine
    candidato = fullfile(cartella_matrici, sottocartelle(i).name, ...
        'matrici_linearizzate.mat');
    if isfile(candidato)
        file_matrici = candidato;
        break
    end
end

if isempty(file_matrici)
    error('Nessun file matrici_linearizzate.mat nelle cartelle datate di %s', ...
        cartella_matrici);
end

% Selezione FISSA (27/10): si usa sempre la linearizzazione storica del 21/10
file_matrici = fullfile(cartella_matrici, '20261021_184444', 'matrici_linearizzate.mat');
% Carica A_down_3, B_down_3, ..., A_down_b1, ..., p_A e p_B
load(file_matrici);
fprintf('Matrici e parametri caricati da:\n%s\n', file_matrici);

%% Cartella di destinazione delle nuove simulazioni e immagini

timestamp = datestr(now, 'yyyymmdd_HHMMSS');

cartella_risultati = fullfile(cartella, ...
    'RISULTATI_LINEARI', 'Risultati_Confronti', ...
    'pendolo_sotto', timestamp);

if ~exist(cartella_risultati, 'dir')
    mkdir(cartella_risultati);
end


%% Configurazione confronto equilibrio inferiore
modello_0 = 'confronti_0';
open_system(modello_0)
blocchi_u = find_system(modello_0, ...
    'SearchDepth',1,'BlockType','FromWorkspace');

blocco_u = blocchi_u{1};
set_param(modello_0,'ReturnWorkspaceOutputs','on');
set_param(modello_0,'StopTime','10');

%% Gradino
t = (0:0.001:10)';
u = 1e-5*(t >= 1);
u_step_0 = timeseries(u,t);
u_test_0=u_step_0;

x0_down_3=[0;0;0;0];
x0_down_b1=[0;0;0;0];
x0_down_3_non_lin=[0;0;0;0];
x0_down_b1_non_lin=[0;0;0;0];

% Gradino: nessuna interpolazione e mantenimento del valore finale
set_param(blocco_u, ...
    'Interpolate','off', ...
    'OutputAfterFinalValue','Holding final value');

% Simulazione di 10 secondi
out_0_step = sim(modello_0);

%% Sinusoide
t = (0:0.001:10)';
u = 1e-5*sin(pi*t);
u_sin_0 = timeseries(u,t);
u_test_0=u_sin_0;

x0_down_3=[0;0;0;0];
x0_down_b1=[0;0;0;0];
x0_down_3_non_lin=[0;0;0;0];
x0_down_b1_non_lin=[0;0;0;0];

set_param(blocco_u,'Interpolate','on');

out_0_sin = sim(modello_0);

%% Risposta Libera
t = (0:0.001:10)';
u = zeros(size(t));
u_libera_0 = timeseries(u,t);
u_test_0=u_libera_0;

perturbazione_gradi = 20;
x0_libera = [0; deg2rad(perturbazione_gradi); 0; 0];
x0_down_3 = x0_libera;
x0_down_b1 = x0_libera;
x0_down_3_non_lin = x0_libera;
x0_down_b1_non_lin = x0_libera;

set_param(blocco_u,'Interpolate','off');

out_0_libera = sim(modello_0);

%% Le tre simulazioni eseguite
simulazioni = {out_0_step, out_0_sin, out_0_libera};
nomi_prove = {'step', 'sin', 'libera'};

%% Segnali registrati dai blocchi To Workspace
segnali = {
    'theta_0'
    'alpha_0'
    'theta_dot_0'
    'alpha_dot_0'
    'theta_0_non_lin'
    'alpha_0_non_lin'
    'theta_dot_0_non_lin'
    'alpha_dot_0_non_lin'
};

%% Recupero di tutte le risposte
risposte = struct();

for k = 1:numel(nomi_prove)

    for j = 1:numel(segnali)

        risposte.(nomi_prove{k}).(segnali{j}) = ...
            simulazioni{k}.get(segnali{j});

    end

end

%% Salvataggio dei risultati
% CORREZIONE 27/10: nel modello il Mux di alpha non lineare riceve [B1, beta1 nominale],
% mentre gli altri 7 segnali sono [beta1 nominale, B1]: si riporta l'ordine comune (il .slx non e' modificato).
for k = 1:numel(nomi_prove)
    risposte.(nomi_prove{k}).alpha_0_non_lin.Data = risposte.(nomi_prove{k}).alpha_0_non_lin.Data(:, [2 1]);
end
correzione_alpha = true;
save(fullfile(cartella_risultati, 'simulazioni_basso.mat'), 'correzione_alpha', ...
    'risposte', 'u_step_0', 'u_sin_0', 'u_libera_0', ...
    'perturbazione_gradi', 'x0_libera', 'file_matrici');

disp('Risposte recuperate e salvate correttamente.');

%% Generazione dei grafici nella sottocartella 'immagini'
salva_immagini_confronto(risposte, cartella_risultati);


%% Cartella di destinazione delle nuove simulazioni e immagini

timestamp = datestr(now, 'yyyymmdd_HHMMSS');

cartella_risultati = fullfile(cartella, ...
    'RISULTATI_LINEARI', 'Risultati_Confronti', ...
    'pendolo_sopra', timestamp);

if ~exist(cartella_risultati, 'dir')
    mkdir(cartella_risultati);
end


%% Configurazione confronto equilibrio inferiore
modello_pi = 'confronti_pi';
open_system(modello_pi)
blocchi_u = find_system(modello_pi, ...
    'SearchDepth',1,'BlockType','FromWorkspace');

blocco_u = blocchi_u{1};
set_param(modello_pi,'ReturnWorkspaceOutputs','on');
set_param(modello_pi,'StopTime','10');

%% Gradino
t = (0:0.001:10)';
u = 1e-5*(t >= 1);
u_step_pi = timeseries(u,t);
u_test_pi=u_step_pi;

x0_up_3=[0;0;0;0];
x0_up_b1=[0;0;0;0];
x0_up_3_non_lin = [0;pi;0;0];
x0_up_b1_non_lin = [0;pi;0;0];

% Gradino: nessuna interpolazione e mantenimento del valore finale
set_param(blocco_u, ...
    'Interpolate','off', ...
    'OutputAfterFinalValue','Holding final value');

% Simulazione di 10 secondi
out_pi_step = sim(modello_pi);

%% Sinusoide
t = (0:0.001:10)';
u = 1e-5*sin(pi*t);
u_sin_pi = timeseries(u,t);
u_test_pi=u_sin_pi;

x0_up_3=[0;0;0;0];
x0_up_b1=[0;0;0;0];
x0_up_3_non_lin = [0;pi;0;0];
x0_up_b1_non_lin = [0;pi;0;0];

set_param(blocco_u,'Interpolate','on');

out_pi_sin = sim(modello_pi);

%% Risposta Libera
t = (0:0.001:10)';
u = zeros(size(t));
u_libera_pi = timeseries(u,t);
u_test_pi=u_libera_pi;

perturbazione_gradi = 20;
x0_libera = [0; deg2rad(perturbazione_gradi); 0; 0];
x0_up_3 = x0_libera;
x0_up_b1 = x0_libera;
% CORRETTO 27/10: il modello non lineare ha alpha = pi in alto (come nelle prove a gradino e seno)
x0_up_3_non_lin = x0_libera + [0; pi; 0; 0];
x0_up_b1_non_lin = x0_libera + [0; pi; 0; 0];

set_param(blocco_u,'Interpolate','off');

out_pi_libera = sim(modello_pi);

%% Le tre simulazioni eseguite
simulazioni = {out_pi_step, out_pi_sin, out_pi_libera};
nomi_prove = {'step', 'sin', 'libera'};

%% Segnali registrati dai blocchi To Workspace
segnali = {
    'theta_pi'
    'alpha_pi'
    'theta_dot_pi'
    'alpha_dot_pi'
    'theta_pi_non_lin'
    'alpha_pi_non_lin'
    'theta_dot_pi_non_lin'
    'alpha_dot_pi_non_lin'
};

%% Recupero di tutte le risposte
risposte = struct();

for k = 1:numel(nomi_prove)

    for j = 1:numel(segnali)

        risposte.(nomi_prove{k}).(segnali{j}) = ...
            simulazioni{k}.get(segnali{j});

    end

end

%% Salvataggio dei risultati
% CORREZIONE 27/10: nel modello il Mux di alpha non lineare riceve [B1, beta1 nominale],
% mentre gli altri 7 segnali sono [beta1 nominale, B1]: si riporta l'ordine comune (il .slx non e' modificato).
for k = 1:numel(nomi_prove)
    risposte.(nomi_prove{k}).alpha_pi_non_lin.Data = risposte.(nomi_prove{k}).alpha_pi_non_lin.Data(:, [2 1]);
end
correzione_alpha = true;
save(fullfile(cartella_risultati, 'simulazioni_alto.mat'), 'correzione_alpha', ...
    'risposte', 'u_step_pi', 'u_sin_pi', 'u_libera_pi', ...
    'perturbazione_gradi', 'x0_libera', 'file_matrici');

disp('Risposte recuperate e salvate correttamente.');

%% Generazione dei grafici nella sottocartella 'immagini'
salva_immagini_confronto(risposte, cartella_risultati, '_pi');