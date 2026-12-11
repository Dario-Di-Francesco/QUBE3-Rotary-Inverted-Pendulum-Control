% Blocco: QUBE3_SWINGUP_LQR/SWINGUP_DISCRETO/POMPAGGIO_E_RICENTRAGGIO
function [aDes, aPump, aSeed, gTheta] = ...
    POMPAGGIO_E_RICENTRAGGIO(x, t, eE, H12, p_B, p_SU)
%#codegen
% Variante S2: errore energetico dall'ultimo apice del pendolo.
% p_SU.usaApice = 0;  -> comportamento IDENTICO alla versione originale.
% p_SU.usaApice = 1 -> eE sostituito da eE_apice = (1 + cos(alpha_apice))/2,
%                      indipendente da I2zz e mu_g (B1 non usato per l'energia).

%% 1. Stati
theta     = x(1);
alpha     = x(2);
theta_dot = x(3);
alpha_dot = x(4);

% Angolo del pendolo rispetto al basso, riportato in (-pi, pi]
errore_basso = atan2(sin(alpha), cos(alpha));

%% 1b. Stima dell'energia dall'ultimo apice
% All'apice alpha_dot = 0, quindi E/Eref = (1 - cos(alpha_apice))/2:
% nessuna dipendenza da I2zz o mu_g.
alphaApiceMin = 10*pi/180;   % sotto 10 gradi non si registrano apici (rumore al basso)

persistent alphaDotPrec eEApice
if isempty(alphaDotPrec)
    alphaDotPrec = 0;
    eEApice      = 1;        % prima del primo apice: pendolo considerato in basso
end

% Apice = cambio di segno di alpha_dot con il pendolo lontano dal basso
if (alphaDotPrec*alpha_dot < 0) && (abs(errore_basso) > alphaApiceMin)
    eEApice = 0.5*(1 + cos(alpha));      % = 1 - E_apice/Eref, in [0, 1]
end
if alpha_dot ~= 0
    alphaDotPrec = alpha_dot;
end

% Fasi: neutri eESogliaAlto=0.75 (60 gradi), eESogliaFin=-1 (mai), aMaxFin=aMaxAlto, kThetaDotFin=kThetaDotAlto
ampioAlto = (eEApice < p_SU.eESogliaAlto);   % ultimo apice oltre la soglia del regime alto
ampioFin = (eEApice < p_SU.eESogliaFin);     % ultimo apice oltre la soglia finale
if ampioFin
    aMaxEff = p_SU.aMaxFin;
    kThetaDotEff = p_SU.kThetaDotFin;
    kThetaEff = p_SU.kThetaFin;
elseif ampioAlto
    aMaxEff = p_SU.aMaxAlto;
    kThetaDotEff = p_SU.kThetaDotAlto;
    kThetaEff = p_SU.kThetaAlto;
else
    aMaxEff = p_SU.aMax;
    kThetaDotEff = p_SU.kThetaDot;
    kThetaEff = p_SU.kTheta;
end
if p_SU.usaApice > 0.5
    eEUsato = eEApice;    % mai negativo: niente frenata prima della verticale
else
    eEUsato = eE;         % formula originale
end

% Limite inferiore dell'energia dalla sola altezza attuale: E >= Epot -> eE <= (1+cos(alpha))/2.
% Neutro: usaEELive = 0.
if p_SU.usaEELive > 0.5
    eEUsato = min(eEUsato, 0.5*(1 + cos(alpha)));
end

%% 2. Controllo energetico adattativo (identico, con eEUsato al posto di eE)
q = 1.0 - abs(eEUsato) / p_SU.eBand;
q = max(0.0, min(1.0, q));
s = q*q*(3.0 - 2.0*q);
kEeff = p_SU.kE + (p_SU.kENear - p_SU.kE)*s;

termine_energetico = ...
    eEUsato * ...
    (H12 / p_SU.Hscale) * ...
    (alpha_dot / p_SU.omegaScale);

aPump = -aMaxEff * tanh(kEeff * termine_energetico);
if (p_SU.alphaPompaMin > 0) && ampioAlto && (abs(errore_basso) < p_SU.alphaPompaMin)
    aPump = 0;   % finestra: niente pompaggio nel passaggio dal basso
end

%% 3. Attenuazione vicino al limite del braccio (invariata)
distanza_limite = p_SU.thetaLimit - abs(theta);
gTheta = distanza_limite / p_SU.thetaMargin;
gTheta = max(0, min(1, gTheta));

%% 4. Ricentraggio del braccio (invariato)
aCentro = -kThetaEff * (theta - p_B.theta_ref) ...
          -kThetaDotEff * theta_dot;
% Centraggio per fase (solo regime alto): peso 1 vicino agli apici, 0 nel passaggio veloce dal basso.
% Neutro: wCentro1 <= wCentro0 -> peso 1.
vFase = abs(cos(alpha)*alpha_dot);
if p_SU.wCentro1 > p_SU.wCentro0
    qC = (vFase - p_SU.wCentro0)/(p_SU.wCentro1 - p_SU.wCentro0);
    qC = max(0.0, min(1.0, qC));
    pesoC = 1.0 - qC*qC*(3.0 - 2.0*qC);
else
    pesoC = 1.0;
end
if ampioAlto
    aCentro = pesoC*aCentro;
end

%% 5. Eccitazione iniziale (invariata)
vicino_basso  = abs(errore_basso) < p_SU.seedAngle;
quasi_fermo   = abs(alpha_dot) < p_SU.seedOmega;
fase_iniziale = t < p_SU.seedMaxTime;
if vicino_basso && quasi_fermo && fase_iniziale
    aSeed = p_SU.seedAcc * sin(2*pi*p_SU.seedFreq*t);
else
    aSeed = 0;
end

%% 6-7. Accelerazione totale e saturazione (invariate)
aRichiesta = gTheta*aPump + aCentro + aSeed;
aDes = max(-aMaxEff, min(aMaxEff, aRichiesta));
% Guadagno di inseguimento vicino alla verticale: la DI B1 sottocomanda il braccio sopra circa 110 gradi.
% Neutro: gAltoTop = 0.
if p_SU.gAltoTop > 0
    qT = (abs(errore_basso) - p_SU.alphaTop0)/(p_SU.alphaTop1 - p_SU.alphaTop0);
    qT = max(0.0, min(1.0, qT));
    wT = qT*qT*(3.0 - 2.0*qT);
    aDes = aDes*(1.0 + p_SU.gAltoTop*wT);
end
end
