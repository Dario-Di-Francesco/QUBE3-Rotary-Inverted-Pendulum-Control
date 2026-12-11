% Blocco: QUBE3_SWINGUP_LQR/SWITCH_LQR_D3
function [u, q, uLQR, eAlpha] = SWITCH_LQR_D3(uSU, x, pLQ)
% Switch swing-up -> LQR D3 in tensione (B1, ingresso V). v1 26/10/2026
% x   = [theta; alpha; thetaDot; alphaDot] (tag X, alpha = 0 in basso)
% pLQ = [abilita, K1..K4, eIn, aDotIn, thIn, thDotIn, eOut, thOut]
% Il latch e il comando LQR sono calcolati SEMPRE (anche ad abilita = 0, "ombra");
% solo con abilita = 1 il comando LQR sostituisce lo swing-up.
persistent qPrev
if isempty(qPrev)
    qPrev = false;
end
theta = x(1); alpha = x(2); thetaDot = x(3); alphaDot = x(4);
eAlpha = mod(alpha, 2*pi) - pi;          % errore dalla verticale, in [-pi, pi)
uLQR = -(pLQ(2)*theta + pLQ(3)*eAlpha + pLQ(4)*thetaDot + pLQ(5)*alphaDot);
cIn  = abs(eAlpha) < pLQ(6) && abs(alphaDot) < pLQ(7) && abs(theta) < pLQ(8) && abs(thetaDot) < pLQ(9);
cOut = abs(eAlpha) > pLQ(10) || abs(theta) > pLQ(11);
qNow = (qPrev && ~cOut) || (~qPrev && cIn);
qPrev = qNow;
q = double(qNow);
if pLQ(1) > 0.5 && qNow
    u = uLQR;
else
    u = uSU;
end
