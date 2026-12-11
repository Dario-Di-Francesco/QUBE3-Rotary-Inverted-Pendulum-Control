% Blocco: QUBE3_SWINGUP_LQR/CONTROLLO_ROBUSTO_VELOCITA_SU17B
function [uRob, deltaUProposta, deltaUApplicata, omegaRef, erroreOmega] = ...
    CONTROLLO_ROBUSTO_SU17B(uB1, aDes, x, pRB)
%#codegen
% CONTROL LAB - QUBE-Servo 3 VIRTUAL ONLY.
%
% Correzione DISCRETA della velocita' del braccio, additiva al FF B1.
% Da inserire DOPO u_SU (gia' limitato internamente a +/-10 V) e
% PRIMA di g_SU, u_start e della saturazione finale a +/-5 V.
%
% Segnali:
%   uB1             tensione originale di swing-up [V]
%   aDes            accelerazione desiderata del braccio [rad/s^2]
%   x               [theta; alpha; thetaDot; alphaDot] [rad,rad,rad/s,rad/s]
%   pRB             vettore parametri, descritto in PARAMETRI_SU17B.m
%   deltaUProposta  correzione limitata MA NON ANCORA moltiplicata per lambda
%   deltaUApplicata correzione effettiva [V], lambda inclusa
%
% Modalita' iniziale sicura: pRB(2)=lambda=0 => uRob=uB1 ESATTAMENTE.
% Persistenti inizializzati ad ogni nuovo avvio della simulazione.

Ts            = pRB(1);
lambda        = pRB(2);
Kp            = pRB(3);
Ki            = pRB(4);
deltaUMax     = pRB(5);
omegaRefMax   = pRB(6);
erroreMax     = pRB(7);
kLeak         = pRB(8);
thetaGuard    = pRB(9);
thetaGuardBand= pRB(10);
integraleMax  = pRB(11);
uInternoMax   = pRB(12);

theta    = x(1);
thetaDot = x(3);

persistent omegaRefMem integraleMem nPassi
if isempty(nPassi)
    nPassi = 0;
end
tCorrente = nPassi*Ts;
nPassi = nPassi + 1;
avvio = tCorrente < 1.5;   % rampa g_SU completa a 1.5 s: prima nessuna correzione
if isempty(omegaRefMem)
    omegaRefMem = thetaDot;
    integraleMem = 0.0;
end

% 1) Riferimento di velocita' causale da aDes con perdita di memoria.
%    kLeak evita che il riferimento integrato diverga se il braccio
%    non riesce a seguire il B1 (saturazioni, ritardi e dinamica incerta).
aRef = aDes - kLeak * (omegaRefMem - thetaDot);
omegaRefMem = min(omegaRefMax, max(-omegaRefMax, ...
    omegaRefMem + Ts*aRef));
omegaRef = omegaRefMem;
if avvio
    omegaRefMem  = thetaDot;
    omegaRef     = thetaDot;
    integraleMem = 0.0;
end

% 2) Errore di velocita' misurato (NON una derivata numerica rumorosa).
erroreOmega = min(erroreMax, max(-erroreMax, omegaRef-thetaDot));

% 3) Eventuale integrale: inizialmente Ki=0. Anti-windup condizionale.
termineP = Kp*erroreOmega;
if lambda > 0.0 && Ki > 0.0
    provaSaturazione = termineP + Ki*integraleMem;
    puoIntegrare = abs(provaSaturazione) < deltaUMax || ...
        (provaSaturazione > deltaUMax && erroreOmega < 0.0) || ...
        (provaSaturazione < -deltaUMax && erroreOmega > 0.0);
    if puoIntegrare
        integraleMem = min(integraleMax, max(-integraleMax, ...
            integraleMem + Ts*erroreOmega));
    end
else
    integraleMem = 0.0;
end

deltaUNonLimitata = termineP + Ki*integraleMem;
deltaULimitata = min(deltaUMax, max(-deltaUMax, deltaUNonLimitata));

% 4) Diminuzione prudenziale della SOLA correzione vicino al bordo.
%    Non e' un controllo di sicurezza del braccio: il comando B1 originale
%    continua a essere presente, e il limite fisico QLabs resta distinto.
margine = thetaGuard - abs(theta);
attenuazione = min(1.0, max(0.0, margine/thetaGuardBand));
deltaUProposta = attenuazione*deltaULimitata;

% 5) Innesto graduale. A lambda zero, identita' esatta con SU16C.
deltaUApplicata = lambda*deltaUProposta;
if lambda <= 0.0
    uRob = uB1;
else
    % Mantiene anche il limite interno originario, prima della rampa.
    uRob = min(uInternoMax, max(-uInternoMax, ...
        uB1 + deltaUApplicata));
end

end

