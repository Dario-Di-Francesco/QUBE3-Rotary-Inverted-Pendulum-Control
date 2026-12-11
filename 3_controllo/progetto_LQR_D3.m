%% progetto_LQR_D3.m
% Riproduce il progetto del controllore di bilanciamento (LQR "D3") dal modello fisico B1.
% Non apre modelli e non lancia simulazioni. Richiede Control System Toolbox (c2d, dlqr).
%
% Passi:
%   1) linearizzazione di B1 attorno al pendolo in verticale (alpha = pi), ingresso in coppia;
%   2) conversione dell'ingresso in TENSIONE: tau = (Kt/Ra)*(V - Kb*thetaDot);
%   3) discretizzazione ZOH a Ts = 2 ms;
%   4) dlqr con pesi di Bryson;
%   5) verifica della stabilita' con 0-4 campioni di ritardo e guadagno d'ingresso diverso dal nominale.

if ~exist('p_B','var') || ~exist('Ts','var'), parametri_qube3; end
P = p_B;

% 1) Linearizzazione in alto. Stato x = [theta; e_alpha; thetaDot; alphaDot], e_alpha = alpha - pi.
%    Matrice d'inerzia in alto: [beta1, a1mu; a1mu, I2zz]
M  = [P.beta1, P.a1mu; P.a1mu, P.I2zz];
Kq = [-P.K, 0; 0, P.mu_g];          % rigidezza: molla del cavo sul braccio, gravita' (instabile) sul pendolo
Dq = [-P.Fv1, 0; 0, -P.Fv2];        % attriti viscosi
A  = [zeros(2), eye(2); M\Kq, M\Dq];
B  = [0; 0; M\[1; 0]];               % ingresso: coppia sul braccio

% 2) Ingresso in tensione
kv = P.Kt/P.Ra;
Av = A - B*kv*P.Kb*[0 0 1 0];
Bv = B*kv;

% 3) Discretizzazione
sysd = c2d(ss(Av, Bv, eye(4), 0), Ts, 'zoh');
Ad = sysd.A;  Bd = sysd.B;

% 4) LQR con pesi di Bryson: |theta| 0.5 rad, |e_alpha| 0.1 rad, velocita' 5 rad/s, tensione 5 V
Q = diag([1/0.5^2, 1/0.1^2, 1/5^2, 1/5^2]);
R = 1/5^2;
K = dlqr(Ad, Bd, Q, R);
fprintf('K progettato     = [%s]\n', num2str(K, '%9.3f'));
fprintf('K nel modello    = [%s]\n', num2str(p_LQ_vec(2:5), '%9.3f'));

% 5) Robustezza: ritardo di nd campioni sull'ingresso e guadagno d'ingresso g
fprintf('\nRaggio spettrale dell''anello chiuso (< 1 = stabile)\n');
fprintf('%-10s', 'g \ nd'); fprintf('%8d', 0:4); fprintf('\n');
for g = [0.3 0.6 1.0 1.4 2.0]
    fprintf('%-10.1f', g);
    for nd = 0:4
        fprintf('%8.4f', max(abs(eig(anello_con_ritardo(Ad, Bd, K, nd, g)))));
    end
    fprintf('\n');
end

function Mcl = anello_con_ritardo(Ad, Bd, K, nd, g)
% Stato aumentato [x; u(k-nd) ... u(k-1)]; ingresso applicato = g*u(k-nd)
if nd == 0
    Mcl = Ad - g*Bd*K;  return
end
n = 4 + nd;  Mcl = zeros(n);
Mcl(1:4,1:4) = Ad;  Mcl(1:4,5) = g*Bd;
for i = 1:nd-1, Mcl(4+i, 5+i) = 1; end
Mcl(n, 1:4) = -K;
end
