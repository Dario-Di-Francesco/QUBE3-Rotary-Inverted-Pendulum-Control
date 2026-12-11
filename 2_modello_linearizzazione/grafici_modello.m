function grafici_modello(cartSotto, cartSopra)
%GRAFICI_MODELLO Mostra e SALVA i grafici del capitolo del modello. Non lancia simulazioni.
%   Salva in una NUOVA cartella RISULTATI_LINEARI\Figure_Modello\<data_ora>\ :
%   le 7 figure (.png a 300 dpi e .fig) e la tabella degli scostamenti (scostamenti_lin_non_lin.csv).
%   grafici_modello                        usa le simulazioni piu' recenti di
%                                          RISULTATI_LINEARI\Risultati_Confronti
%   grafici_modello(cartSotto, cartSopra)  usa due cartelle precise (pendolo_sotto\<data>, pendolo_sopra\<data>)
%
% Figure (7):
%   1    autovalori dei 4 modelli lineari (beta1 nominale e B1, in basso e in alto)
%   2-4  pendolo in basso: gradino, seno, evoluzione libera da 20 gradi
%   5-7  pendolo in alto:  gradino, seno, evoluzione libera da 20 gradi
% In ogni figura di confronto: theta, alpha, thetaDot, alphaDot; linea continua = modello
% lineare, tratteggiata = modello non lineare; blu = beta1 nominale (variante a 3 parametri),
% arancio = B1 (beta1 stimato, il modello usato nel progetto).
% In alto l'equilibrio e' instabile: i grafici sono mostrati solo finche' il pendolo non lineare
% resta entro sogliaAlto = 30 gradi dalla verticale, l'intervallo in cui il confronto ha senso.
% Stampa anche una tabella dello scostamento massimo lineare/non lineare per theta e alpha.

qui  = fileparts(mfilename('fullpath'));
base = fullfile(qui, 'RISULTATI_LINEARI');
if nargin < 2
    cartSotto = ultimaCartella(fullfile(base, 'Risultati_Confronti', 'pendolo_sotto'));
    cartSopra = ultimaCartella(fullfile(base, 'Risultati_Confronti', 'pendolo_sopra'));
end
S0 = load(fullfile(cartSotto, 'simulazioni_basso.mat'));
S1 = load(fullfile(cartSopra, 'simulazioni_alto.mat'));
% Nei modelli confronti_0.slx e confronti_pi.slx il Mux di alpha NON lineare riceve gli ingressi in
% ordine inverso rispetto agli altri 7 segnali ([B1, beta1 nominale] invece di [beta1 nominale, B1]).
% confronti_lin_non_lin.m corregge l'ordine dal 27/10 e lo segnala con correzione_alpha = true.
% Le simulazioni salvate prima di quella correzione vengono riordinate qui.
S0.risposte = ordinaAlpha(S0, 'alpha_0_non_lin', cartSotto);
S1.risposte = ordinaAlpha(S1, 'alpha_pi_non_lin', cartSopra);
M  = load(fullfile(base, 'Matrici_Sistema', '20261021_184444', 'matrici_linearizzate.mat'));
fprintf('Grafici da:\n  %s\n  %s\n', cartSotto, cartSopra);
cartFig = fullfile(base, 'Figure_Modello', char(datetime('now', 'Format', 'yyyyMMdd_HHmmss')));
assert(~isfolder(cartFig));  mkdir(cartFig);
figure_salvate = cell(0, 2);

blu = [0 0.447 0.741];  ara = [0.85 0.325 0.098];
sogliaAlto = 30;    % [deg] finestra dei confronti in alto

%% Figura 1: autovalori
f = nuovaFigura('Autovalori dei modelli lineari', 1);
figure_salvate(end+1, :) = {f, 'fig1_autovalori'};
casi = {'down', 'In basso (\alpha = 0)'; 'up', 'In alto (\alpha = \pi)'};
for k = 1:2
    ax = subplot(1, 2, k);  hold(ax, 'on');
    e3 = eig(M.(['A_' casi{k,1} '_3']));  eb = eig(M.(['A_' casi{k,1} '_b1']));
    plot(ax, real(e3), imag(e3), 'x', 'Color', blu, 'MarkerSize', 11, 'LineWidth', 2);
    plot(ax, real(eb), imag(eb), 'o', 'Color', ara, 'MarkerSize', 9, 'LineWidth', 2);
    xline(ax, 0, 'k-');  yline(ax, 0, 'k-');
    xlabel(ax, 'Parte reale [1/s]');  ylabel(ax, 'Parte immaginaria [rad/s]');
    if k == 1
        f3 = max(abs(imag(e3)))/(2*pi);  fb = max(abs(imag(eb)))/(2*pi);
        title(ax, {casi{k,2}, sprintf('modo del pendolo %.2f Hz (\\beta_1 nominale), %.2f Hz (B1); misurati 2.62 Hz', f3, fb)});
    else
        title(ax, {casi{k,2}, sprintf('polo instabile %.2f 1/s (\\beta_1 nominale), %.2f 1/s (B1)', max(real(e3)), max(real(eb)))});
    end
    legend(ax, {'\beta_1 nominale (3 parametri)', 'B1 (\beta_1 stimato)'}, 'Location', 'best');
    stile(ax);
end

%% Figure 2-7: confronti lineare / non lineare
prove = {'step', 'gradino di coppia 1e-5 N m a t = 1 s'; ...
         'sin',  'seno di coppia 1e-5 sin(\pi t) N m'; ...
         'libera', 'evoluzione libera da 20 gradi'};
nomiVar = {'theta', 'alpha', 'theta_dot', 'alpha_dot'};
etichY  = {'\theta [deg]', '\alpha [deg]', 'd\theta/dt [deg/s]', 'd\alpha/dt [deg/s]'};
tab = {};
for lato = 1:2
    if lato == 1, R = S0.risposte;  suf = '_0';  nomeLato = 'Pendolo in basso';
    else,         R = S1.risposte;  suf = '_pi'; nomeLato = 'Pendolo in alto';  end
    for p = 1:3
        pr = prove{p,1};
        % finestra temporale: tutto in basso; in alto finche' |delta alpha| non lineare <= sogliaAlto
        tsA = R.(pr).(['alpha' suf '_non_lin']);  dA = tsA.Data;  if lato == 2, dA = dA - pi; end
        tFine = tsA.Time(end);
        if lato == 2
            iOut = find(any(abs(rad2deg(dA)) > sogliaAlto, 2), 1);
            if ~isempty(iOut), tFine = tsA.Time(iOut); end
        end
        f = nuovaFigura(sprintf('%s - %s', nomeLato, pr), 1 + 3*(lato-1) + p);
        nomiLato = {'basso', 'alto'};
        figure_salvate(end+1, :) = {f, sprintf('fig%d_%s_%s', 1 + 3*(lato-1) + p, nomiLato{lato}, pr)}; %#ok<AGROW>
        for v = 1:4
            ax = subplot(2, 2, v);  hold(ax, 'on');
            tL = R.(pr).([nomiVar{v} suf]);  tN = R.(pr).([nomiVar{v} suf '_non_lin']);
            yL = rad2deg(tL.Data);  yN = tN.Data;
            if lato == 2 && v == 2, yN = yN - pi; end
            yN = rad2deg(yN);
            mL = tL.Time <= tFine;  mN = tN.Time <= tFine;
            h = gobjects(4,1);
            h(1) = plot(ax, tL.Time(mL), yL(mL,1), '-',  'Color', blu, 'LineWidth', 1.6);
            h(2) = plot(ax, tN.Time(mN), yN(mN,1), '--', 'Color', blu, 'LineWidth', 1.6);
            h(3) = plot(ax, tL.Time(mL), yL(mL,2), '-',  'Color', ara, 'LineWidth', 1.6);
            h(4) = plot(ax, tN.Time(mN), yN(mN,2), '--', 'Color', ara, 'LineWidth', 1.6);
            xlim(ax, [0 tFine]);  xlabel(ax, 't [s]');
            et = etichY{v};  if lato == 2 && v == 2, et = '\Delta\alpha = \alpha - \pi [deg]'; end
            ylabel(ax, et);  stile(ax);
            legend(ax, h, {'lineare, \beta_1 nominale', 'non lineare, \beta_1 nominale', ...
                           'lineare, B1 (\beta_1 stimato)', 'non lineare, B1 (\beta_1 stimato)'}, 'Location', 'best', 'FontSize', 7);
            % scostamento massimo lineare/non lineare nella finestra (non lineare interpolato sui tempi del lineare)
            for c = 1:2*(v <= 2)          % tabella solo per le posizioni theta e alpha
                [tu, iu] = unique(tN.Time(mN));  yc = yN(mN,c);
                yNi = interp1(tu, yc(iu), tL.Time(mL), 'linear', 'extrap');
                tab(end+1, :) = {nomeLato, pr, nomiVar{v}, c, tFine, max(abs(yL(mL,c) - yNi)), max(abs(yNi))}; %#ok<AGROW>
            end
        end
        if lato == 2 && tFine < tsA.Time(end)
            sgtitle(f, sprintf('%s - %s  (mostrato fino a %.2f s: oltre, il pendolo si allontana piu'' di %d gradi)', ...
                    nomeLato, prove{p,2}, tFine, sogliaAlto), 'FontWeight', 'bold');
        else
            sgtitle(f, sprintf('%s - %s', nomeLato, prove{p,2}), 'FontWeight', 'bold');
        end
    end
end

%% Tabella dello scostamento
fprintf('\nScostamento massimo |lineare - non lineare| nella finestra mostrata (unita'': deg o deg/s)\n');
fprintf('%-17s %-7s %-10s %-16s %8s %12s %14s\n', 'equilibrio', 'prova', 'variabile', 'modello', 'fino a', 'scostamento', 'max non lin.');
nomiMod = {'beta1 nominale', 'B1'};
for k = 1:size(tab, 1)
    fprintf('%-17s %-7s %-10s %-16s %7.2fs %12.4g %14.4g\n', tab{k,1}, tab{k,2}, tab{k,3}, nomiMod{tab{k,4}}, ...
            tab{k,5}, tab{k,6}, tab{k,7});
end

%% Salvataggio di figure e tabella
for k = 1:size(figure_salvate, 1)
    fk = figure_salvate{k,1};  nk = fullfile(cartFig, figure_salvate{k,2});
    exportgraphics(fk, [nk '.png'], 'Resolution', 300, 'BackgroundColor', 'white');
    savefig(fk, [nk '.fig']);
end
T = cell2table(tab, 'VariableNames', {'equilibrio', 'prova', 'variabile', 'colonna', 'fino_a_s', 'scostamento_max', 'max_non_lineare'});
T.modello = nomiMod(T.colonna)';  T.colonna = [];
writetable(T, fullfile(cartFig, 'scostamenti_lin_non_lin.csv'), 'Delimiter', ';');
fprintf('\nSalvate %d figure (.png e .fig) e la tabella in:\n%s\n', size(figure_salvate, 1), cartFig);
end

function R = ordinaAlpha(S, campo, cart)
R = S.risposte;
if isfield(S, 'correzione_alpha') && S.correzione_alpha, return; end
fprintf('Nota: %s salvato prima della correzione dell''ordine di alpha non lineare: riordinato qui.\n', cart);
for pr = fieldnames(R)'
    R.(pr{1}).(campo).Data = R.(pr{1}).(campo).Data(:, [2 1]);
end
end

function c = ultimaCartella(cart)
d = dir(cart);
d = d([d.isdir] & ~cellfun('isempty', regexp({d.name}, '^\d{8}_\d{6}$', 'once')));
assert(~isempty(d), 'Nessuna simulazione in %s: lanciare prima START_modello o confronti_lin_non_lin.', cart);
n = sort({d.name});  c = fullfile(cart, n{end});
end

function f = nuovaFigura(nome, k)
f = figure('Name', nome, 'NumberTitle', 'off', 'Color', 'w', ...
           'Position', [60 + 25*k, 60 + 20*k, 1100, 700]);
try, theme(f, 'light'); catch, end
end

function stile(ax)
set(ax, 'Color', 'w', 'XColor', 'k', 'YColor', 'k', 'GridColor', 'k', 'GridAlpha', 0.25, ...
    'LineWidth', 0.8, 'FontSize', 10, 'Box', 'on');
grid(ax, 'on');
ax.Title.Color = 'k';
end
