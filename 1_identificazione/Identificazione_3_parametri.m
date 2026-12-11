%% IDENTIFICA_QUBE3_MULTI_RUN.m
% QUBE-Servo 3 Virtual: stima di Fv1, Fv2, K e validazione su piu' esperimenti.
%   A = stima sul solo Run 3, B = stima combinata Run 3-6, validazione su Run 7-8.
% Inerzie: tutte nominali (parametri_nominali.m). Coppia: tau = Kt*i (corrente registrata).
% Stima: forma debole di Lagrange (funzioni test sin^4, nessuna accelerazione).
% Validazione: simulazione della sola meccanica con la coppia misurata in ingresso;
% la f.c.e.m. e' gia' nella corrente, quindi Kt*Kb/Ra non va aggiunto.
% Risultati: STIMA ESPLORATIVA - NON VALIDATA FISICAMENTE.
clear; close all; clc;

%% Impostazioni
modello = 'Identificazione';      % modello Simulink, serve solo a trovare la cartella
runA = 3;  runB = 3:6;  runVal = 7:8;
Ts = 0.5;  passo = 0.01;          % durata della funzione test e passo [s]
soglia = [1 0.35];                % RMSE ammessi braccio/pendolo [deg] (criterio preliminare)

%% Cartelle
base = fileparts(mfilename('fullpath'));
if isempty(base) && exist('bdIsLoaded', 'file') && bdIsLoaded(modello)
    base = fileparts(get_param(modello, 'FileName'));
end
if isempty(base), base = pwd; end
if ~isfile(fullfile(base, 'parametri_nominali.m'))
    error('parametri_nominali.m non trovato in %s', base);
end
radiceRis = getenv('QUBE3_RISULTATI');  if isempty(radiceRis), radiceRis = fullfile(base, 'Risultati'); end   % 27/10: radice dei risultati impostabile da START_identificazione
out = fullfile(radiceRis, 'Step_2', 'Identificazione', datestr(now, 'yyyymmdd_HHMMSS'));
mkdir(out);  diary(fullfile(out, 'riepilogo.txt'));

%% Parametri nominali e dati
P = leggiNominali(fullfile(base, 'parametri_nominali.m'));
elenco = dir(fullfile(radiceRis, 'Step_1', 'Dati', '**', '*.mat'));
R = struct('n', {}, 'nome', {}, 'D', {});
for f = elenco'
    D = leggiRun(fullfile(f.folder, f.name), P, Ts);
    if ~isempty(D), R(end+1) = struct('n', D.n, 'nome', f.name, 'D', D); end %#ok<SAGROW>
end
[n, ~, j] = unique([R.n]);
doppi = n(accumarray(j(:), 1) > 1);
if ~isempty(doppi), error('Piu'' file per i Run %s: lasciarne uno solo.', mat2str(doppi)); end
mancanti = setdiff([runA runB runVal], [R.n]);
if ~isempty(mancanti), error('Run mancanti: %s', mat2str(mancanti)); end
fprintf('Run trovati: %s\n', mat2str([R.n]));
fprintf('Lp = %.3f m, beta1 = %.3e kg m^2 (nominali)\n\n', P.Lp, P.beta1);

%% Stima A, B e stabilita' (B senza un Run alla volta)
A = stima(R, runA, P, Ts, passo);
[B, cB] = stima(R, runB, P, Ts, passo);
LOO = zeros(numel(runB), 3);
for k = 1:numel(runB), LOO(k,:) = stima(R, setdiff(runB, runB(k)), P, Ts, passo); end
disp_ = (max(LOO) - min(LOO))./abs(B);
fprintf('%-24s %11s %11s %11s\n', '', 'Fv1', 'Fv2', 'K');
fprintf('%-24s %11.3e %11.3e %11.3e\n', 'A (Run 3)', A, 'B (Run 3-6)', B);
fprintf('%-24s %10.0f%% %10.0f%% %10.0f%%\n', 'dispersione B (LOO)', 100*disp_);
fprintf('condizionamento del regressore del braccio (B, colonne scalate): %.2f\n\n', cB);

%% Simulazione a coppia misurata su tutti i Run
PI = [A; B];  T = [];
for r = 1:numel(R)
    D = R(r).D;  R(r).X = cell(1,2);
    for m = 1:2
        p = [P.beta1 P.a1mu P.I2zz P.mu_g PI(m,:)];
        X = simula(p, P, D);
        e = (X(:,1:2) - [D.th D.al])*180/pi;
        [rA, rP] = residui(D, P, Ts, passo, PI(m,:));
        k = D.t >= D.finP(1) & D.t <= D.finP(2);
        T(end+1,:) = [R(r).n, m, sqrt(mean(e.^2)), max(abs(e)), ...
            picco(D.al(k), D.dt), picco(X(k,2), D.dt), norm(rA.r)/rA.dom, norm(rP.r)/rP.dom]; %#ok<SAGROW>
        R(r).X{m} = X;  R(r).res = {rA, rP};
    end
end
ruolo = @(n) tipoRun(n, runB, runVal);  AB = 'AB';
fprintf('Run mod  RMSE th  RMSE al   max th   max al   f mis   f sim  resid.b resid.p   (I=identif., V=valid.)\n');
for k = 1:size(T,1)
    fprintf('%2d%s  %s  %7.2f  %7.3f  %7.2f  %7.3f  %6.3f  %6.3f  %6.3f  %6.3f\n', T(k,1), ruolo(T(k,1)), ...
        AB(T(k,2)), T(k,3:end));
end
fLin = sqrt(max(eig(diag([B(3) P.mu_g]), [P.beta1 -P.a1mu; -P.a1mu P.I2zz])))/(2*pi);
fMis = mean(T(T(:,2)==2 & ~isnan(T(:,7)), 7));
fprintf('\nPendolo: %.2f Hz misurati contro %.2f Hz del modello nominale (%+.0f%%).\n', fMis, fLin, 100*(fLin/fMis - 1));

%% Verdetto (criteri preliminari)
V = T(ismember(T(:,1), runVal), :);
okVal = all(V(V(:,2)==2, 3) < soglia(1)) && all(V(V(:,2)==2, 4) < soglia(2));
okStab = all(disp_ <= [0.25 0.25 0.10]);
okFreq = abs(fLin/fMis - 1) <= 0.05;
fprintf('Validazione Run 7-8 (B): RMSE braccio %s deg, pendolo %s deg -> %s\n', ...
    mat2str(V(V(:,2)==2,3)', 3), mat2str(V(V(:,2)==2,4)', 3), esito(okVal));
fprintf('Stabilita'' fra Run (LOO <= 25%% Fv, 10%% K): %s\n', esito(okStab));
fprintf('Frequenza del pendolo entro 5%%: %s (i nominali non vengono modificati)\n', esito(okFreq));
fprintf('B rispetto ad A sui Run 7-8: RMSE braccio %s contro %s deg\n', mat2str(V(V(:,2)==2,3)',3), mat2str(V(V(:,2)==1,3)',3));
if okVal && okStab && okFreq, fprintf('ESITO: coerente con i dati (resta esplorativo)\n');
else, fprintf('ESITO: NON VALIDATO\n'); end

%% Grafici e salvataggi
nr = ceil(numel(R)/3);  nomi = {'braccio', 'pendolo'};
for g = 1:2
    figure('Color', 'w', 'Position', [50 50 1200 700]);
    for r = 1:numel(R)
        D = R(r).D;  y = [D.th D.al]*180/pi;
        subplot(nr, 3, r);
        plot(D.t, y(:,g), '.', 'Color', [.6 .6 .6]);  hold on;  grid on;
        plot(D.t, R(r).X{1}(:,g)*180/pi, D.t, R(r).X{2}(:,g)*180/pi, 'LineWidth', 1.1);
        title(sprintf('Run %d (%s)', R(r).n, ruolo(R(r).n)));  xlabel('t [s]');  ylabel([nomi{g} ' [deg]']);
        if g == 2, xlim([D.finP(1) D.finP(2)+1]); end
        legend({'misura QLabs (encoder)', 'modello con stima A (solo Run 3)', 'modello con stima B (Run 3-6)'}, 'Location', 'best', 'FontSize', 7);  sgtitle(sprintf('Posizione del %s: misura contro simulazione con la coppia misurata  (I = run della stima, V = validazione, - = diagnostico)', nomi{g}));
    end
    try, theme(gcf, 'light'); catch, end; print(gcf, fullfile(out, ['posizioni_' nomi{g} '.png']), '-dpng', '-r150');
end
figure('Color', 'w');
for g = 1:2
    subplot(2,1,g);  bar(reshape(T(:,2+g), 2, [])');  hold on;  grid on;
    plot(xlim, soglia(g)*[1 1], 'r--');
    set(gca, 'XTickLabel', arrayfun(@(n) sprintf('%d%s', n, ruolo(n)), [R.n], 'UniformOutput', false));
    ylabel(['RMSE ' nomi{g} ' [deg]']);  legend({'stima A (solo Run 3)', 'stima B (Run 3-6)', 'soglia del criterio'}, 'Location', 'best');  xlabel('run (I = stima, V = validazione, - = diagnostico)');
end
try, theme(gcf, 'light'); catch, end; print(gcf, fullfile(out, 'rmse.png'), '-dpng', '-r150');
figure('Color', 'w', 'Position', [50 50 1200 700]);
for r = 1:numel(R)
    subplot(nr, 3, r);  rA = R(r).res{1};  rP = R(r).res{2};
    plot(rA.t, rA.r/rA.dom, rP.t, rP.r/rP.dom);  grid on;
    title(sprintf('Run %d (%s)', R(r).n, ruolo(R(r).n)));  xlabel('t [s]');  ylabel('residuo B (normalizzato)');  if isempty(rP.t), legend({'equazione del braccio (pendolo fermo: la sua equazione non e'' usata)'}, 'Location', 'best', 'FontSize', 7); else, legend({'equazione del braccio', 'equazione del pendolo (solo finche'' il pendolo oscilla)'}, 'Location', 'best', 'FontSize', 7); end;  sgtitle('Residui della forma debole con la stima B  (I = run della stima, V = validazione, - = diagnostico)');
end
try, theme(gcf, 'light'); catch, end; print(gcf, fullfile(out, 'residui.png'), '-dpng', '-r150');
figure('Color', 'w', 'Position', [50 50 1000 400]);  nc = {'F_{v1} [N m s/rad]', 'F_{v2} [N m s/rad]', 'K [N m/rad]'};
for q = 1:3
    subplot(1,3,q);  bar([A(q) B(q)]);  hold on;  grid on;
    errorbar(2, B(q), B(q) - min(LOO(:,q)), max(LOO(:,q)) - B(q), 'k');
    set(gca, 'XTickLabel', {'A', 'B'});  ylabel(nc{q});  title('A = Run 3, B = Run 3-6 (barra: LOO)');  legend({'stime A e B', 'dispersione leave-one-out'}, 'Location', 'best', 'FontSize', 7);
end
try, theme(gcf, 'light'); catch, end; print(gcf, fullfile(out, 'coefficienti.png'), '-dpng', '-r150');

fid = fopen(fullfile(out, 'errori_run.csv'), 'w');
fprintf(fid, 'run,ruolo,modello,rmse_th,rmse_al,max_th,max_al,f_mis,f_sim,res_braccio,res_pendolo\n');
for k = 1:size(T,1), fprintf(fid, '%d,%s,%s,%g,%g,%g,%g,%g,%g,%g,%g\n', T(k,1), ruolo(T(k,1)), AB(T(k,2)), T(k,3:end)); end
fclose(fid);
etichetta = 'STIMA ESPLORATIVA - NON VALIDATA FISICAMENTE';
save(fullfile(out, 'risultati.mat'), 'etichetta', 'A', 'B', 'LOO', 'T', 'cB', 'fLin', 'fMis');
fprintf('\nRisultati salvati in %s\n', out);
diary off

%% ---------------------------------------------------------------------
function P = leggiNominali(file)
N = struct('Kb', NaN); %#ok<NASGU>  il file usa N.Kb senza definire N
run(file);
v = who;  P = struct();
for q = 1:numel(v), P.(v{q}) = eval(v{q}); end
end

function D = leggiRun(file, P, Ts)
% Legge e controlla un Run; restituisce [] se il nome non contiene "runN".
[~, nome] = fileparts(file);
tok = regexpi(nome, 'run_?0*(\d+)', 'tokens', 'once');
D = [];  if isempty(tok), return; end
D.n = str2double(tok{1});
S = load(file, 'R', 'prova');  r = S.R;
if isfield(S, 'prova') && isfield(S.prova, 'id') && str2double(regexp(S.prova.id, '\d+', 'match', 'once')) ~= D.n
    error('%s: il nome dice Run %d, prova.id dice %s', nome, D.n, S.prova.id);
end
t = r.t(:);  D.dt = t(2) - t(1);  D.t = t;
assert(all(abs(diff(t) - D.dt) < 1e-9), '%s: campionamento non uniforme', nome);
assert(~any(r.stallDetected), '%s: stall registrato', nome);
c = 2*pi/P.encoderCountsPerRev;
D.th = c*r.BaseEncoder(:);  D.al = c*r.PendulumEncoder(:);
i = r.motorCurrentA(:);  lsb = min(diff(unique(i)));
% zero della corrente: valore piu' frequente prima che |i| superi 3 LSB
k = find(abs(i) >= 3*lsb, 1);  if isempty(k), k = numel(i); end
D.i = i - mode(i(1:max(k - 25, 1)));
% finestre: da Ts prima del primo moto; il pendolo finche' oscilla di almeno 4 count in 1 s
k0 = find(abs(D.i) > lsb/2 | abs(D.th - D.th(1)) > 1.5*c | abs(D.al - D.al(1)) > 1.5*c, 1);
D.finB = [max(t(1), t(k0) - Ts - 0.1), t(end) - 0.2];
w = round(1/D.dt);  kP = find(movmax(D.al, [w 0]) - movmin(D.al, [w 0]) >= 4*c, 1, 'last');
if isempty(kP), D.finP = D.finB([1 1]); else, D.finP = [D.finB(1), min(t(kP), D.finB(2))]; end
D.thd = derivata(D.th, D.dt);  D.ald = derivata(D.al, D.dt);
end

function xd = derivata(x, dt)
% Savitzky-Golay cubica su 41 campioni (bordi estesi con valore costante)
m = 20;  G = pinv((-m:m)'.^(0:3));
xd = conv([x(1)*ones(m,1); x; x(end)*ones(m,1)], flipud(G(2,:)')/dt, 'valid');
end

function W = righeDeboli(D, P, Ts, passo)
% Forma debole: braccio XA*[Fv1;K] = yA, pendolo XP*Fv2 = yP (termini noti in TA, TP)
n = round(Ts/D.dt);  s = (0:n)'*D.dt;  w = pi/(n*D.dt);
f0 = sin(w*s).^4;  f1 = 4*w*sin(w*s).^3.*cos(w*s);  f2 = 4*w^2*(3*sin(w*s).^2.*cos(w*s).^2 - sin(w*s).^4);
q = D.dt*[0.5; ones(n-1,1); 0.5];                       % pesi dei trapezi
righe = @(fin) (find(D.t >= fin(1),1) : round(passo/D.dt) : find(D.t <= fin(2),1,'last') - n)';
J = @(g, x, k) prendi(conv(x, flipud(q.*g), 'valid'), k);   % J(k) = integrale di g(s) x(t_k + s)
th = D.th;  al = D.al;  sa = sin(al);
k = righe(D.finB);
W.tA = D.t(k) + Ts/2;
W.TA = [P.Kt*J(f0,D.i,k), -P.beta1*J(f2,th,k), P.a1mu*J(f2,sa,k), P.I2zz*J(f1,sa.^2.*D.thd,k)];
W.XA = [-J(f1,th,k), J(f0,th - P.theta_ref,k)];
k = righe(D.finP);
W.tP = D.t(k) + Ts/2;
W.TP = -[P.a1mu*(-J(f2,th,k) - J(f1,(1-cos(al)).*D.thd,k) - J(f0,sa.*D.thd.*D.ald,k)), ...
         P.I2zz*(J(f2,al,k) - J(f0,0.5*sin(2*al).*D.thd.^2,k)), P.mu_g*J(f0,sa,k)];
W.XP = -J(f1,al,k);
end

function v = prendi(x, k)
v = x(k);
end

function [p, cnd] = stima(R, runs, P, Ts, passo)
% Minimi quadrati sulle righe di tutti i Run, ognuno con peso 1/sqrt(numero di righe)
XA = [];  yA = [];  XP = [];  yP = [];
for n = runs
    W = righeDeboli(R([R.n] == n).D, P, Ts, passo);
    a = 1/sqrt(size(W.XA,1));  XA = [XA; a*W.XA];  yA = [yA; a*sum(W.TA,2)]; %#ok<AGROW>
    if ~isempty(W.XP)
        b = 1/sqrt(size(W.XP,1));  XP = [XP; b*W.XP];  yP = [yP; b*sum(W.TP,2)]; %#ok<AGROW>
    end
end
sA = vecnorm(XA);  sP = norm(XP);
if isempty(XP) || rank(XA./sA) < 2, error('Regressore a rango insufficiente (Run %s)', mat2str(runs)); end
cnd = cond(XA./sA);
xA = ((XA./sA) \ yA)./sA';  xP = ((XP/sP) \ yP)/sP;
p = [xA(1) xP xA(2)];
end

function [rA, rP] = residui(D, P, Ts, passo, p)
W = righeDeboli(D, P, Ts, passo);
rA = struct('t', W.tA, 'r', sum(W.TA,2) - W.XA*p([1 3])', 'dom', max(vecnorm(W.TA)));
rP = struct('t', W.tP, 'r', sum(W.TP,2) - W.XP*p(2), 'dom', NaN);
if ~isempty(W.XP), rP.dom = max(vecnorm(W.TP)); end
end

function X = simula(p, P, D)
% RK4 con coppia misurata tau = Kt*i (costante fra i campioni). Stato iniziale:
% posizioni misurate, velocita' dalla retta che interpola i primi 0.2 s.
k = D.t <= D.t(1) + 0.2;
v = [ones(sum(k),1), D.t(k) - D.t(1)] \ [D.th(k), D.al(k)];
x = [D.th(1); D.al(1); v(2,:)'];
h = D.dt/4;  X = zeros(numel(D.t), 4);
for k = 1:numel(D.t)
    X(k,:) = x';  u = P.Kt*D.i(k);
    for j = 1:4
        k1 = dinamica(x, u, p, P);  k2 = dinamica(x + h/2*k1, u, p, P);
        k3 = dinamica(x + h/2*k2, u, p, P);  k4 = dinamica(x + h*k3, u, p, P);
        x = x + h/6*(k1 + 2*k2 + 2*k3 + k4);
    end
end
end

function xd = dinamica(x, tau, p, P)
% p = [beta1 a1mu I2zz mu_g Fv1 Fv2 K]
al = x(2);  thd = x(3);  ald = x(4);  s = sin(al);  c = cos(al);
H = [p(1) + p(3)*s^2, -p(2)*c; -p(2)*c, p(3)];
f = [tau - p(3)*sin(2*al)*thd*ald - p(2)*s*ald^2 - p(5)*thd - p(7)*(x(1) - P.theta_ref);
     0.5*p(3)*sin(2*al)*thd^2 - p(6)*ald - p(4)*s];
xd = [thd; ald; H\f];
end

function f = picco(x, dt)
% frequenza del picco FFT; NaN se la finestra contiene meno di 3 periodi
f = NaN;  x = x - mean(x);  n = numel(x);
if n < 10, return; end
N = 2^nextpow2(16*n);  X = abs(fft(x.*(1 - cos(2*pi*(0:n-1)'/(n-1))), N));
[~, k] = max(X(2:N/2));
if k/(N*dt)*n*dt >= 3, f = k/(N*dt); end
end

function s = tipoRun(n, runB, runVal)
if ismember(n, runVal), s = 'V'; elseif ismember(n, runB), s = 'I'; else, s = '-'; end
end

function s = esito(ok)
if ok, s = 'OK'; else, s = 'NO'; end
end
