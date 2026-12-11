%% 1) Avvia QLabs solo se non è già aperto
nomeProcesso = 'QLabs-Win64-Shipping.exe'; % verifica il nome esatto in Gestione attività
[~, lista] = system(sprintf('tasklist /FI "IMAGENAME eq %s" /FO CSV /NH', nomeProcesso));

if ~contains(lista, nomeProcesso, 'IgnoreCase', true)
    QLabs.launch;   % se non hai l'add-on, usa la riga sotto con il tuo percorso
    % system('start "" "C:\percorso\a\Quanser Interactive Labs.exe"');
    disp('QLabs avviato: apri Qube 3 - Pendulum. Attendo 30 s...')
    pause(30)
else
    disp('QLabs già aperto.')
end

%% 2) Apri il modello Simulink solo se non è già caricato
modello = 'Identificazione';
if ~bdIsLoaded(modello)
    open_system(modello)
end

% Righe intermedie per ciascun ciclo (numero di righe variabile)
segnale = {
    [0.8 0; 1.0 0.10; 1.2 0; 8 0];     % 1 - Positivo debole
    [0.8 0; 1.0 -0.10; 1.2 0; 8 0];    % 2 - Negativo debole

    [0.8 0; 1.0 0.20; 1.2 0; 8 0];     % 3 - Positivo maggiore
    [0.8 0; 1.0 -0.20; 1.2 0; 8 0];    % 4 - Negativo maggiore

    [0.8 0; 1.0 0.15; 1.2 0; ...
     2.8 0; 3.0 -0.15; 3.2 0; 8 0];    % 5 - Positivo poi negativo

    [0.8 0; 1.0 -0.15; 1.2 0; ...
     2.8 0; 3.0 0.15; 3.2 0; 8 0];     % 6 - Negativo poi positivo

    [0.8 0; 1.1 0.12; 1.5 0; ...
     4.0 0; 4.3 -0.12; 4.7 0; 8 0];   % 7 - VALIDAZIONE

    [1.8 0; 2.1 -0.18; 2.35 0; ...
     5.0 0; 5.2 0.10; 5.5 0; 8 0]     % 8 - VALIDAZIONE
};

% Variabili che devono essere presenti in ogni out{k}
campiObbligatori = {'q3log_motorCommandV', 'q3log_motorCurrentA', 'q3log_stall', ...
                    'q3log_baseEncoder', 'q3log_baseTach', ...
                    'q3log_pendEncoder', 'q3log_pendTach', 'tout'};
if strcmp(get_param(modello, 'SignalLogging'), 'on')
    campiObbligatori{end+1} = 'logsout';
end

N      = numel(segnale);
out    = cell(N,1);
errore = [];

% Cartella in cui si trova questo script
cartellaScript = fileparts(mfilename('fullpath'));

% Fallback: se lo script è eseguito per sezioni/selezione, usa la cartella del modello
if isempty(cartellaScript) || ~isfolder(cartellaScript)
    cartellaScript = fileparts(get_param(modello, 'FileName'));
end

radiceRis = getenv('QUBE3_RISULTATI');  if isempty(radiceRis), radiceRis = fullfile(cartellaScript, 'Risultati'); end   % 27/10: impostabile da START_identificazione
cartellaBase  = fullfile(radiceRis, 'Step_1');
cartellaDati  = fullfile(cartellaBase, 'Dati');
cartellaImmag = fullfile(cartellaBase, 'Immagini');

if ~isfolder(cartellaDati),  mkdir(cartellaDati);  end
if ~isfolder(cartellaImmag), mkdir(cartellaImmag); end

try
    for k = 1:N
        Profilo_tensione = [0 0; segnale{k}; 10 0];
        in = Simulink.SimulationInput(modello);
        in = in.setVariable('Profilo_tensione', Profilo_tensione);
        out{k} = sim(in);

        mancanti = setdiff(campiObbligatori, out{k}.who);
        if ~isempty(mancanti)
            error('Identificazione:datiMancanti', ...
                  'Simulazione %d di %d: in out mancano %s', ...
                  k, N, strjoin(mancanti, ', '));
        end
        fprintf('Simulazione %d di %d completata, dati completi.\n', k, N);
        R = Estrai_Dati(out{k});
        R.meta.acquisitionModel = modello;

        % Finestre temporali ricavate dal profilo di QUESTO ciclo
        iNZ     = find(Profilo_tensione(:,2) ~= 0);
        tInizio = Profilo_tensione(iNZ(1)-1, 1);    % ultimo istante a 0 V prima dell'impulso
        tFine   = Profilo_tensione(iNZ(end)+1, 1);  % primo istante a 0 V dopo l'impulso
        prima   = R.t <  tInizio;
        durante = R.t >= tInizio & R.t <= tFine;
        dopo    = R.t >  tFine;

        fprintf('--- Run %d di %d ---\n', k, N)
        fprintf('Campioni: %d\n', numel(R.t))
        fprintf('Durata: %.3f s\n', R.t(end)-R.t(1))
        fprintf('Passo: %.6f s\n', R.quality.sampleTimeMedianSeconds)
        fprintf('Comando prima: %.4f V\n',   max(abs(R.motorCommandV(prima))))
        fprintf('Comando durante: %.4f V\n', median(R.motorCommandV(durante)))
        fprintf('Comando dopo: %.4f V\n',    max(abs(R.motorCommandV(dopo))))
        fprintf('Variazione encoder braccio: %g count\n', max(R.BaseEncoder)-min(R.BaseEncoder))
        fprintf('Variazione encoder pendolo: %g count\n', max(R.PendulumEncoder)-min(R.PendulumEncoder))
        fprintf('Corrente minima/massima: %g / %g A\n', min(R.motorCurrentA), max(R.motorCurrentA))
        fprintf('Campioni con stall: %d\n', R.quality.stallSamples)

        % Timestamp unico per questa run: stesso nome per dati e immagini
        ts = string(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));

        f1 = figure('Name', sprintf('Run %d - comando', k));
        try, theme(f1, 'light'); end      % forza tema chiaro (MATLAB R2025a+)
        plot(R.t, R.motorCommandV), grid on
        xlabel('Tempo [s]'), ylabel('Comando motore [V]')
        title(sprintf('Run %d - Profilo comandato', k))
        legend('Tensione comandata al motore (registrata)')   % legenda in ogni grafico (27/10)

        f2 = figure('Name', sprintf('Run %d - encoder', k));
        try, theme(f2, 'light'); end
        plot(R.t, R.BaseEncoder, R.t, R.PendulumEncoder), grid on
        xlabel('Tempo [s]'), ylabel('Encoder [count]')
        legend('Braccio', 'Pendolo')
        title(sprintf('Run %d - Risposta QLabs', k))

        baseImm = fullfile(cartellaImmag, sprintf('Identificazione_run%d_%s', k, ts));
        exportgraphics(f1, baseImm + "_comando.png", 'Resolution', 300, 'BackgroundColor', 'white')
        exportgraphics(f2, baseImm + "_encoder.png", 'Resolution', 300, 'BackgroundColor', 'white')

        prova = struct( ...
            'id', sprintf('RUN%02d', k), ...
            'tipo', 'ESPLORATIVO', ...
            'modello', modello, ...
            'profiloTensione', Profilo_tensione, ...   % il profilo vero di questa run
            'durataS', Profilo_tensione(end,1), ...
            'inizioImpulsoS', tInizio, ...
            'fineImpulsoS', tFine, ...
            'deadbandCompensation', 0.3, ...
            'minDiodeCompensation', 0.3, ...
            'maxDiodeCompensation', 1.5, ...
            'appliedVoltageConfirmed', false);

        nomeFile = fullfile(cartellaDati, sprintf('Identificazione_run%d_%s.mat', k, ts));
        assert(~isfile(nomeFile), 'File già esistente: non sovrascrivere.')
        S = struct('out', out{k}, 'R', R, 'prova', prova);
        save(nomeFile, '-struct', 'S', '-v7.3')
        whos('-file', nomeFile)

        if k < N
            pause(30)   % attesa tra una run e l'altra, non dopo l'ultima
        end
    end
catch ME
    errore = ME;
end

%% 4) Chiudi QLabs e Simulink (anche in caso di errore)
[~, lista] = system(sprintf('tasklist /FI "IMAGENAME eq %s" /FO CSV /NH', nomeProcesso));
if contains(lista, nomeProcesso, 'IgnoreCase', true)
    system(sprintf('taskkill /IM "%s" /F', nomeProcesso));
    disp('QLabs chiuso.')
end

if bdIsLoaded(modello)
    close_system(modello, 0);   % 0 = chiude SENZA salvare le modifiche
    disp('Modello Simulink chiuso.')
end

if ~isempty(errore)
    rethrow(errore);
end