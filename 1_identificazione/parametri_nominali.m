mr = 0.095;           % kg, massa del braccio
a1 = 0.085;           % m, lunghezza del braccio
mp = 0.024;           % kg, massa del pendolo
Jm = 1.4e-6;          % kg*m^2, inerzia del rotore
Jh = 0.6e-6;          % kg*m^2, inerzia del mozzo
Ra = 7.5;             % ohm, resistenza del motore
Kt = 0.0422;          % N*m/A, costante di coppia
Kb = 0.0422;          % V*s/rad, forza controelettromotrice
La = 1.15e-3;         % H, induttanza DOCUMENTATA ma trascurata
g  = 9.81;            % m/s^2, gravita' convenzionale
Lp = 0.129;  % m, 'pivot-to-tip' pagina prodotto


l     = Lp/2;               % m, distanza perno-baricentro
Jr    = mr*a1^2/3;        % kg*m^2, inerzia braccio al perno
I2zz  = mp*Lp^2/3;       % kg*m^2, pendolo AL PERNO
m2Cx  = mp*l;            % kg*m, primo momento pendolo
beta1 = Jr + mp*a1^2 +Jm + Jh; % kg*m^2
a1mu  = a1*m2Cx;         % kg*m^2
mu_g  = g*m2Cx;          % N*m

% Motore DC ridotto: La*di/dt trascurata COME IPOTESI esplicita.
% Smorzamento elettromagnetico distinto dall'ignoto Fv1 meccanico.
motorTorquePerVolt        = Kt/Ra;       % N*m/V
motorElectromagneticDamping = Kt*Kb/Ra; % N*m*s/rad
electricalTimeConstant   = La/Ra;       % s

% Ipotesi sullo zero di theta, DA VERIFICARE su futura acquisizione.
% Non e' un quarto coefficiente da identificare nella presente baseline.
theta_ref = 0;              % rad, riferimento modellistico

% Metadati utili, non correzioni da applicare alla dinamica.
encoderCountsPerRev = 2048; % da verificare per il canale QLabs
deadbandNominalVoltage = 0.65; % V; NON compensare senza misura
revisionMatchesSetup = false;
LpPivotToTipConfirmed = false;
unknownParameters = {'Fv1','Fv2','K'};

% H11 = beta1 + I2zz*sin(alpha)^2;
% H12 = -a1*m2Cx*cos(alpha); H22 = I2zz.
% det(H) = detMin + (I2zz^2+a1mu^2)*sin(alpha)^2.
inertiaDeterminantMinimum = beta1*I2zz - a1mu^2;
inertiaPositiveDefinite = beta1 > 0 && I2zz > 0 && ...
inertiaDeterminantMinimum > 0;
if ~inertiaPositiveDefinite
    error('QUBE3:Inertia', 'Matrice di inerzia non definita positiva.');
end
