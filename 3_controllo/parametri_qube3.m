%% parametri_qube3.m
% Tutte le variabili usate dal modello QUBE3_SWINGUP_LQR. Generato da CREA_CONSEGNA.m il 27/10/2026 10:20.
% Valori identici a quelli delle prove finali (FB18). Non apre modelli e non lancia simulazioni.

%% Generali
Ts = 0.002;                 % passo di campionamento [s]
uLimiteProva = 10;       % saturazione della tensione al motore [V]
thetaStopDeg = 60;       % Stop di sicurezza se |theta| supera questo angolo [deg]

%% Switch e controllore di bilanciamento LQR D3 (progetto in progetto_LQR_D3.m)
lqrAbilita = 1;            % 1 = l'LQR prende il comando dentro il latch; 0 = solo swing-up (switch "in ombra")
K_D3 = [-8.9260000000000002 -75.453999999999994 -3.464 -5.4359999999999999];   % [V/rad, V/rad, V s/rad, V s/rad], stato [theta; e_alpha; thetaDot; alphaDot]
lqrIn  = [0.26179938779914941 5 0.69813170079773179 5];   % entrata (tutte): |e_alpha| < 15 deg, |alphaDot| < 5, |theta| < 40 deg, |thetaDot| < 5
lqrOut = [0.52359877559829882 0.95993108859688125];   % uscita (una): |e_alpha| > 30 deg oppure |theta| > 55 deg
p_LQ_vec = [lqrAbilita, K_D3, lqrIn, lqrOut];

%% Modello fisico B1 (parametri identificati) usato dalla dinamica inversa dello swing-up
p_B = struct();
p_B.beta1 = 0.00022897680614957506;
p_B.I2zz = 0.00013312800000000002;
p_B.a1mu = 0.00013158000000000001;
p_B.mu_g = 0.015185880000000002;
p_B.Kt = 0.042200000000000001;
p_B.Kb = 0.042200000000000001;
p_B.Ra = 7.5;
p_B.theta_ref = 0;
p_B.ingressoCoppia = logical(false);
p_B.Fv1 = 1.9718733939171577e-05;
p_B.Fv2 = 1.1765901905099388e-05;
p_B.K = 0.00022546219298855781;

%% Feedback di velocita' SU17B: p_RB_vec(2) = lambda = 0 -> disattivato
p_RB_vec = double([0.002;0;0.20000000000000001;0;0.5;15;4;2;0.6108652381980153;0.087266462599716474;2;10]);

%% Swing-up energetico (legge v6) - configurazione delle prove finali
p_SU = struct();
p_SU.kE = 8;
p_SU.aMax = 40;   % accelerazione massima del braccio [rad/s^2], regime base
p_SU.kTheta = 15;   % richiamo del braccio verso theta = 0, regime base
p_SU.kThetaDot = 3;   % smorzamento della velocita' del braccio, regime base
p_SU.thetaLimit = 0.87266462599716477;
p_SU.thetaMargin = 0.17453292519943295;
p_SU.Hscale = 0.00013158000000000001;
p_SU.omegaScale = 5;
p_SU.seedAcc = 0;
p_SU.seedFreq = 1;
p_SU.seedMaxTime = 2;
p_SU.seedAngle = 0.087266462599716474;
p_SU.seedOmega = 0.10000000000000001;
p_SU.uMax = 10;
p_SU.kENear = 16;
p_SU.eBand = 0.050000000000000003;
p_SU.usaApice = 1;   % errore energetico dall'ultimo apice del pendolo
p_SU.alphaPompaMin = 0;   % angolo minimo per pompare
p_SU.eESogliaAlto = 0.5;   % soglia di energia del regime alto: apice oltre 90 deg
p_SU.aMaxAlto = 70;   % accelerazione massima nel regime alto
p_SU.kThetaDotAlto = 3;   % smorzamento braccio, regime alto
p_SU.kThetaAlto = 30;   % richiamo braccio, regime alto
p_SU.wCentro0 = 0;   % centraggio per fase (spento)
p_SU.wCentro1 = 0;   % centraggio per fase (spento)
p_SU.eESogliaFin = -1;   % fase finale (spenta: soglia -1)
p_SU.aMaxFin = 70;   % fase finale (non usata)
p_SU.kThetaDotFin = 3;   % fase finale (non usata)
p_SU.kThetaFin = 30;   % fase finale (non usata)
p_SU.gAltoTop = 1;   % guadagno extra vicino alla verticale (1 = raddoppio)
p_SU.alphaTop0 = 1.9198621771937625;   % inizio rampa del guadagno extra [rad]
p_SU.alphaTop1 = 2.4434609527920612;   % fine rampa del guadagno extra [rad]
p_SU.usaEELive = 1;   % energia limitata dall'altezza attuale del pendolo

