function START_TUTTO
%START_TUTTO  Riproduce tutto il progetto SENZA QLabs, una parte dopo l'altra, e riassume gli esiti.
%   Uso: da questa cartella   START_TUTTO        (circa 5 minuti; serve solo MATLAB/Simulink R2025b
%                                                 con Control System Toolbox)
%   1_identificazione          stime rifatte sui dati QLabs del 20/10, confrontate con quelle usate nel progetto
%   2_modello_linearizzazione  linearizzazione rifatta e confrontata con quella usata; lineare contro non lineare
%   3_controllo                progetto del LQR D3 rifatto e confrontato con lo schema; prova registrata FB18
%   4_risultati                metriche delle 12 prove QLabs ricalcolate dai dati salvati; figure della tesina
%   Alla fine stampa una tabella OK / DIVERSE / ERRORE per parte. Ogni parte crea nuove cartelle datate
%   o file derivati e non modifica i dati e i riferimenti usati nel progetto.
%   Le prove in QLabs si lanciano dai singoli START (vedi LEGGIMI.txt).
%   Attenzione: le parti svuotano il workspace di base e chiudono le figure aperte.

radice = fileparts(mfilename('fullpath'));
parti = {'1_identificazione',         'START_identificazione.m';
         '2_modello_linearizzazione', 'START_modello.m';
         '3_controllo',               'START_controllo.m';
         '4_risultati',               'START_risultati.m'};
for k = 1:size(parti, 1)
    assert(isfile(fullfile(radice, parti{k,1}, parti{k,2})), 'Manca %s\\%s', parti{k,1}, parti{k,2});
end
ts = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
cartLog = fullfile(tempdir, ['QUBE3_START_TUTTO_' ts]);
mkdir(cartLog);
setenv('QUBE3_SOLO_OFFLINE', '1');                     % gli START saltano le domande su QLabs
ripristina = onCleanup(@() setenv('QUBE3_SOLO_OFFLINE', ''));

esito = cell(size(parti, 1), 1);  nota = cell(size(parti, 1), 1);  durata = zeros(size(parti, 1), 1);
for k = 1:size(parti, 1)
    fileLog = fullfile(cartLog, sprintf('%d_%s.txt', k, parti{k,1}));
    fprintf('\n################ START_TUTTO - parte %d di %d: %s ################\n', k, size(parti, 1), parti{k,1});
    setenv('QUBE3_ESITO', '');                         % START_identificazione scrive qui il suo esito
    diary(fileLog);
    t0 = tic;
    errore = '';
    try
        % nel workspace di base, come se il comando fosse scritto a mano (Simulink legge da li' le variabili)
        evalin('base', sprintf('run(''%s'');', strrep(fullfile(radice, parti{k,1}, parti{k,2}), '''', '''''')));
    catch err
        errore = err.message;
        fprintf(2, 'ERRORE in %s: %s\n', parti{k,2}, errore);
    end
    durata(k) = toc(t0);
    diary off
    cd(radice);
    testo = fileread(fileLog);
    nOK = numel(strfind(testo, 'ESITO: OK'));  nDiv = numel(strfind(testo, 'ESITO: DIVERSE'));
    % gli script di stima dell'identificazione usano a loro volta diary (riepilogo.txt) e lo spengono:
    % per quella parte l'esito arriva dalla variabile d'ambiente impostata da START_identificazione
    esEnv = getenv('QUBE3_ESITO');
    if strcmp(esEnv, 'DIVERSE'), nDiv = nDiv + 1; elseif strcmp(esEnv, 'OK') && nOK == 0, nOK = 1; end
    if ~isempty(errore),  esito{k} = 'ERRORE';   nota{k} = errore;
    elseif nDiv > 0,      esito{k} = 'DIVERSE';  nota{k} = sprintf('%d verifiche OK, %d DIVERSE', nOK, nDiv);
    elseif nOK > 0,       esito{k} = 'OK';       nota{k} = sprintf('%d verifiche OK', nOK);
    else,                 esito{k} = '?';        nota{k} = 'nessuna riga ESITO trovata';
    end
end
clear ripristina
setenv('QUBE3_ESITO', '');

fprintf('\n=====================================================================================\n');
fprintf('START_TUTTO - QUBE-Servo 3 (QLabs virtuale) - Dario Di Francesco\n');
fprintf('%-28s %-8s %8s   %s\n', 'parte', 'esito', 'durata', 'dettaglio');
for k = 1:size(parti, 1)
    fprintf('%-28s %-8s %6.0f s   %s\n', parti{k,1}, esito{k}, durata(k), nota{k});
end
fprintf('Output completo di ogni parte: %s\n', cartLog);
fprintf(['Prove in QLabs (facoltative): run 1_identificazione\\START_identificazione  (rispondere SI)\n' ...
         '                              run 3_controllo\\START_controllo              (rispondere SI)\n']);
fprintf('=====================================================================================\n');
end
