function salva_immagini_confronto(risposte, cartella_risultati, suffisso)
%SALVA_IMMAGINI_CONFRONTO Salva i grafici lineare/non lineare per la tesina.
%   salva_immagini_confronto(risposte, cartella_risultati)         % pendolo sotto
%   salva_immagini_confronto(risposte, cartella_risultati, '_pi')  % pendolo sopra
%
%   risposte: struttura con campi step, sin e libera; ogni prova contiene
%             theta_0, alpha_0, ... (sotto) oppure theta_pi, alpha_pi, ...
%             (sopra) e i corrispondenti campi con suffisso _non_lin.
%             Ogni timeseries ha due colonne:
%             prima il sistema a 3 parametri, poi il sistema a 4 parametri.
%   cartella_risultati: cartella in cui creare la sottocartella immagini.
%   suffisso: '_0' (default, pendolo sotto) oppure '_pi' (pendolo sopra).
%   Nel caso sopra, alpha del non lineare e` riportato rispetto a pi.
%
%   Genera 12 PNG a sfondo bianco (300 dpi): quattro variabili per tre prove.

    if nargin < 3
        suffisso = '_0';
    end
    if ~ismember(suffisso, {'_0', '_pi'})
        error('Suffisso non valido: usare ''_0'' oppure ''_pi''.');
    end

    cartella_immagini = fullfile(cartella_risultati, 'immagini');
    if ~isfolder(cartella_immagini)
        mkdir(cartella_immagini);
    end

    prove = {'step', 'sin', 'libera'};
    nomi_prove = {'Gradino', 'Sinusoide', 'Risposta libera'};

    variabili = {'theta', 'alpha', 'theta_dot', 'alpha_dot'};
    titoli = { ...
        'Posizione del braccio', ...
        'Posizione del pendolo', ...
        'Velocita'' angolare del braccio', ...
        'Velocita'' angolare del pendolo'};
    etichette_y = { ...
        '\theta [deg]', '\alpha [deg]', ...
        'Velocita'' del braccio [deg/s]', ...
        'Velocita'' del pendolo [deg/s]'};

    legende = { ...
        'Sistema 3 parametri lineare', ...
        'Sistema 3 parametri non lineare', ...
        'Sistema 4 parametri beta_1 lineare', ...
        'Sistema 4 parametri beta_1 non lineare'};

    colore_3 = [0.0000 0.4470 0.7410]; % Blu: identificazione 3 parametri
    colore_4 = [0.8500 0.3250 0.0980]; % Arancio: identificazione 4 parametri

    for k = 1:numel(prove)
        nome_prova = prove{k};
        for j = 1:numel(variabili)
            campo_lin = [variabili{j} suffisso];
            campo_nl = [variabili{j} suffisso '_non_lin'];

            ts_lin = risposte.(nome_prova).(campo_lin);
            ts_nl = risposte.(nome_prova).(campo_nl);

            if ~isa(ts_lin, 'timeseries') || ~isa(ts_nl, 'timeseries') ...
                    || size(ts_lin.Data, 2) ~= 2 || size(ts_nl.Data, 2) ~= 2
                error('Segnali non validi: %s / %s nella prova %s. Attese timeseries Nx2.', ...
                      campo_lin, campo_nl, nome_prova);
            end

            % Nel pendolo invertito gli State-Space esprimono delta-alpha,
            % mentre il non lineare esprime alpha assoluto.
            dati_nl = ts_nl.Data;
            if strcmp(suffisso, '_pi') && strcmp(variabili{j}, 'alpha')
                dati_nl = dati_nl - pi;
            end

            fig = figure('Color', 'w', 'Visible', 'off', ...
                'Units', 'pixels', 'Position', [100 100 1200 650]);
            try, theme(fig, 'light'); catch, end   % 27/10: tema chiaro anche con MATLAB in tema scuro
            ax = axes('Parent', fig);
            set(ax, 'Color', 'w', 'XColor', 'k', 'YColor', 'k', 'GridColor', 'k');
            hold(ax, 'on');

            h1 = plot(ax, ts_lin.Time, rad2deg(ts_lin.Data(:,1)), '-', ...
                'Color', colore_3, 'LineWidth', 1.8);
            h2 = plot(ax, ts_nl.Time, rad2deg(dati_nl(:,1)), '--', ...
                'Color', colore_3, 'LineWidth', 1.8);
            h3 = plot(ax, ts_lin.Time, rad2deg(ts_lin.Data(:,2)), '-', ...
                'Color', colore_4, 'LineWidth', 1.8);
            h4 = plot(ax, ts_nl.Time, rad2deg(dati_nl(:,2)), '--', ...
                'Color', colore_4, 'LineWidth', 1.8);

            grid(ax, 'on');
            box(ax, 'on');
            set(ax, 'FontSize', 12, 'LineWidth', 1);
            xlabel(ax, 'Tempo [s]', 'FontSize', 13);
            if strcmp(suffisso, '_pi') && strcmp(variabili{j}, 'alpha')
                ylabel(ax, '\Delta\alpha [deg]', 'FontSize', 13);
            else
                ylabel(ax, etichette_y{j}, 'FontSize', 13);
            end
            title(ax, [titoli{j} ' - ' nomi_prove{k}], ...
                'FontSize', 14, 'Interpreter', 'none');
            legend(ax, [h1 h2 h3 h4], legende, ...
                'Interpreter', 'none', 'Location', 'southoutside', ...
                'NumColumns', 2, 'FontSize', 10);

            percorso = fullfile(cartella_immagini, ...
                [variabili{j} '_' nome_prova '.png']);
            exportgraphics(fig, percorso, 'Resolution', 300, ...
                'BackgroundColor', 'white');
            close(fig);
        end
    end

    fprintf('Salvate %d immagini nella cartella:\n%s\n', ...
        numel(prove)*numel(variabili), cartella_immagini);
end
