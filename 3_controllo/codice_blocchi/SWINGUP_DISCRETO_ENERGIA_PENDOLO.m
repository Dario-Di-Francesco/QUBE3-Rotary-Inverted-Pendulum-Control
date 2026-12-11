% Blocco: QUBE3_SWINGUP_LQR/SWINGUP_DISCRETO/ENERGIA_PENDOLO
function [Ep, Eref, eE, H12] = ENERGIA_PENDOLO(x, p_B)
%#codegen

% Stati del sistema
alpha     = x(2);
alpha_dot = x(4);

% Energia cinetica del pendolo
Ec = 0.5 * p_B.I2zz * alpha_dot^2;

% Energia potenziale rispetto alla posizione inferiore
Ev = p_B.mu_g * (1 - cos(alpha));

% Energia parziale totale del pendolo
Ep = Ec + Ev;

% Energia della posizione verticale superiore
Eref = 2 * p_B.mu_g;

% Errore energetico normalizzato
eE = (Eref - Ep) / Eref;

% Termine di accoppiamento dinamico
H12 = -p_B.a1mu * cos(alpha);

end
