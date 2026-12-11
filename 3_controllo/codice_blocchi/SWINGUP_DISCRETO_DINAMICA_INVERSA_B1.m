% Blocco: QUBE3_SWINGUP_LQR/SWINGUP_DISCRETO/DINAMICA_INVERSA_B1
function [u_pre, tau_des, D] = ...
    DINAMICA_INVERSA_B1(x, aDes, p_B)
%#codegen

%% 1. Stati

theta     = x(1);
alpha     = x(2);
theta_dot = x(3);
alpha_dot = x(4);

s = sin(alpha);
c = cos(alpha);

%% 2. Matrice di inerzia

H11 = p_B.beta1 + p_B.I2zz*s^2;

H12 = -p_B.a1mu*c;

H22 = p_B.I2zz;

%% 3. Termini centrifughi e Coriolis

C1 = ...
    p_B.I2zz*sin(2*alpha)*theta_dot*alpha_dot ...
    + p_B.a1mu*s*alpha_dot^2;

C2 = ...
    -0.5*p_B.I2zz*sin(2*alpha)*theta_dot^2;

%% 4. Attriti e gravità

h1 = ...
    C1 ...
    + p_B.Fv1*theta_dot ...
    + p_B.K*(theta - p_B.theta_ref);

h2 = ...
    C2 ...
    + p_B.Fv2*alpha_dot ...
    + p_B.mu_g*s;

%% 5. Inerzia equivalente del braccio

D = H11 - H12^2/H22;

%% 6. Coppia desiderata

tau_des = ...
    D*aDes ...
    + h1 ...
    - (H12/H22)*h2;

%% 7. Conversione nell'ingresso del modello

if p_B.ingressoCoppia

    % Modello configurato con ingresso in coppia [N*m]
    u_pre = tau_des;

else

    % Modello configurato con ingresso in tensione [V]
    u_pre = ...
        (p_B.Ra/p_B.Kt)*tau_des ...
        + p_B.Kb*theta_dot;

end

end
