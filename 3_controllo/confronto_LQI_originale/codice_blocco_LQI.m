function [u, q, uLQR, eAlpha] = SWITCH_LQI_ORIGINALE(uSU, x, pLQ)
% LQI ORIGINALE (progetto 23/10, guadagni in COPPIA) con implementazione corretta:
%  - errore del pendolo riportato in [-pi, pi)
%  - stato x = [theta; alpha; thetaDot; alphaDot] verificato (tag X)
%  - coppia convertita in tensione con il modello del motore: V = (Ra/Kt)*tau + Kb*thetaDot
%  - stesse soglie e stesso latch dello schema 1; fuori dal latch passa lo swing-up
%  - integratore come nell'originale: integra (0 - theta), azzerato quando l'LQI e' spento
% Legge originale: tau = -Ki*integrale(0 - theta) - Kp*(X - [0; pi; 0; 0])
% pLQ = [abilita, Kp(1:4), Ki, eIn, aDotIn, thIn, thDotIn, eOut, thOut, Ra/Kt, Kb, Ts]
persistent qPrev zInt
if isempty(qPrev)
    qPrev = false;
    zInt = 0;
end
theta = x(1); alpha = x(2); thetaDot = x(3); alphaDot = x(4);
eAlpha = mod(alpha, 2*pi) - pi;          % errore dalla verticale, in [-pi, pi)
cIn  = abs(eAlpha) < pLQ(7) && abs(alphaDot) < pLQ(8) && abs(theta) < pLQ(9) && abs(thetaDot) < pLQ(10);
cOut = abs(eAlpha) > pLQ(11) || abs(theta) > pLQ(12);
qNow = (qPrev && ~cOut) || (~qPrev && cIn);
qPrev = qNow;
q = double(qNow);
tau = -pLQ(6)*zInt - (pLQ(2)*theta + pLQ(3)*eAlpha + pLQ(4)*thetaDot + pLQ(5)*alphaDot);
uLQR = pLQ(13)*tau + pLQ(14)*thetaDot;  % coppia -> tensione
if qNow
    zInt = zInt + pLQ(15)*(0 - theta);
else
    zInt = 0;
end
if pLQ(1) > 0.5 && qNow
    u = uLQR;
else
    u = uSU;
end
