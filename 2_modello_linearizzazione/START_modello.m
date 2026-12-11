%% START_modello.m - Capitolo del modello: tutto in un comando, senza QLabs (circa 1-2 minuti)
% Uso: da qualunque cartella,  run('...\2_modello_linearizzazione\START_modello.m')  oppure, da 2_modello_linearizzazione,  START_modello
%
% 1) LINEARIZZAZIONE  lancia_Qube_Servo_3_Non_lineare
%    legge i parametri identificati da ..\1_identificazione (parametri_nominali.m e le due stime
%    storiche del 20/10), linearizza in basso e in alto, verifica raggiungibilita'/osservabilita'
%    -> crea RISULTATI_LINEARI\Matrici_Sistema\<data_ora>\matrici_linearizzate.mat
% 2) VERIFICA         le matrici appena calcolate devono coincidere con quelle di riferimento
%                     (RISULTATI_LINEARI\Matrici_Sistema\20261021_184444), usate nel progetto
% 3) CONFRONTO        confronti_lin_non_lin: lineare contro non lineare (gradino, seno, evoluzione
%                     libera) in basso e in alto (le figure salvate come PNG non vengono mostrate)
%    -> crea RISULTATI_LINEARI\Risultati_Confronti\pendolo_sotto\<data_ora>\ (simulazioni_basso.mat + 12 PNG)
%    -> crea RISULTATI_LINEARI\Risultati_Confronti\pendolo_sopra\<data_ora>\ (simulazioni_alto.mat + 12 PNG)
%
% 4) GRAFICI         grafici_modello: 7 figure a schermo, sfondo bianco (autovalori; 3 prove in basso;
%                     3 prove in alto) e tabella dello scostamento lineare/non lineare
%    -> crea RISULTATI_LINEARI\Figure_Modello\<data_ora>\ (7 figure .png e .fig + scostamenti_lin_non_lin.csv)
%    Per rifarle in seguito senza rifare le simulazioni:  grafici_modello
%
% ATTENZIONE: gli script chiamati iniziano con "clear all, close all": il workspace viene svuotato.
% Ogni esecuzione crea NUOVE cartelle datate; i file di riferimento non vengono modificati.

cd(fileparts(mfilename('fullpath')));
assert(isfile(fullfile('..', '1_identificazione', 'parametri_nominali.m')), ...
    'Manca ..\1_identificazione: la linearizzazione usa i parametri identificati li''.');
assert(isfile(fullfile('RISULTATI_LINEARI', 'Matrici_Sistema', '20261021_184444', 'matrici_linearizzate.mat')), ...
    'Manca la linearizzazione di riferimento del 21/10.');

%% 1) Linearizzazione
fprintf('\n================ 1/3  LINEARIZZAZIONE ================\n');
lancia_Qube_Servo_3_Non_lineare        % contiene clear all: da qui in poi le variabili vanno ricalcolate

%% 2) Verifica contro il riferimento
fprintf('\n================ 2/3  VERIFICA CONTRO IL RIFERIMENTO ================\n');
START_cartM = fullfile(pwd, 'RISULTATI_LINEARI', 'Matrici_Sistema');
START_d = dir(START_cartM);
START_d = START_d([START_d.isdir] & ~cellfun('isempty', regexp({START_d.name}, '^\d{8}_\d{6}$', 'once')));
START_nomi = sort({START_d.name});
START_nuova = START_nomi{end};
assert(~strcmp(START_nuova, '20261021_184444'), 'La linearizzazione non ha creato una nuova cartella.');
START_M0 = load(fullfile(START_cartM, '20261021_184444', 'matrici_linearizzate.mat'));
START_M1 = load(fullfile(START_cartM, START_nuova, 'matrici_linearizzate.mat'));
fprintf('Riferimento: 20261021_184444 | appena calcolata: %s\n', START_nuova);
START_f = fieldnames(START_M0);  START_f = START_f(~startsWith(START_f, 'p_'));
START_peggiore = 0;
for START_k = 1:numel(START_f)
    START_a = START_M0.(START_f{START_k});  START_b = START_M1.(START_f{START_k});
    START_r = max(abs(START_a(:) - START_b(:))) / max(1, max(abs(START_a(:))));
    START_peggiore = max(START_peggiore, START_r);
    fprintf('  %-10s differenza relativa max %.2e\n', START_f{START_k}, START_r);
end
START_parOK = isequal(START_M0.p_A, START_M1.p_A) && isequal(START_M0.p_B, START_M1.p_B);
if START_peggiore < 1e-9 && START_parOK
    fprintf('ESITO: OK - matrici e parametri coincidono con il riferimento usato nel progetto.\n');
else
    warning('ESITO: DIVERSE (differenza max %.2e, parametri uguali = %d). Controllare 1_identificazione.', ...
            START_peggiore, START_parOK);
end
fprintf('Autovalori in alto con B1 (atteso: -16.37, 16.05, -0.0435 +/- 0.994j):\n');
disp(eig(START_M1.A_up_b1).');

%% 3) Confronto lineare / non lineare
fprintf('\n================ 3/3  CONFRONTO LINEARE / NON LINEARE ================\n');
confronti_lin_non_lin                  % contiene clear all

%% Riepilogo dei file creati
fprintf('\n================ FILE CREATI ================\n');
START_cart = {};
for START_lato = {'pendolo_sotto', 'pendolo_sopra'}
    START_c = fullfile(pwd, 'RISULTATI_LINEARI', 'Risultati_Confronti', START_lato{1});
    START_d = dir(START_c);
    START_d = START_d([START_d.isdir] & ~cellfun('isempty', regexp({START_d.name}, '^\d{8}_\d{6}$', 'once')));
    START_nomi = sort({START_d.name});
    START_ult = fullfile(START_c, START_nomi{end});
    START_cart{end+1} = START_ult;
    fprintf('%s: %s  (%d immagini)\n', START_lato{1}, START_ult, numel(dir(fullfile(START_ult, 'immagini', '*.png'))));
end
fprintf(['Nota: in alto l''equilibrio e'' instabile, lineare e non lineare divergono entrambi;\n' ...
         'il confronto e'' significativo solo finche'' il pendolo resta vicino alla verticale.\n']);

%% 4) Grafici (7 figure, mostrate e salvate) e tabella dello scostamento lineare / non lineare
fprintf('\n================ GRAFICI ================\n');
grafici_modello(START_cart{1}, START_cart{2});
clear START_*
