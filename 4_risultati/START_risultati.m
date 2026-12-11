%% START_risultati.m - Risultati: tabella delle 12 prove QLabs e figure della tesina (offline, pochi secondi)
% Uso: da questa cartella  START_risultati   oppure, dalla cartella del progetto,  run 4_risultati\START_risultati
%
% 1) genera_risultati.m legge i .mat delle prove gia' registrate in QLabs (6 con il LQR D3, 6 con l'LQI
%    originale), calcola le metriche e scrive tabella_E1_D3_vs_LQI.csv e figure\ (etichette in inglese).
% 2) Verifica: le metriche ricalcolate devono coincidere con quelle stampate il 27/10/2026 alle 14:16
%    (stesse definizioni, valori arrotondati come nel LEGGIMI)                                  -> ESITO
% Non simula e non serve QLabs. tabella_E1_D3_vs_LQI.csv e figure\ sono file derivati: vengono riscritti.

cd(fileparts(mfilename('fullpath')));
assert(isfile('genera_risultati.m'), 'Manca genera_risultati.m');

fprintf('\n================ 1/2  METRICHE DELLE 12 PROVE REGISTRATE IN QLabs ================\n');
genera_risultati;

fprintf('\n================ 2/2  VERIFICA CONTRO I VALORI DEL 27/10 ================\n');
% prova, aggancio [s], durata latch [s], thMax [deg], sat [%], VmRMS [V], eFin [deg], thFin [deg]
RIS_rif = { ...
 'FB18_LQR_D3_10s',      3.242, 6.760, 26.0,  0.0, 0.18, 0.18, 0.70;
 'FB18R1_LQR_D3_10s',    3.212, 6.790, 30.4,  0.0, 0.17, 0.18, 0.53;
 'FB18R2bis_LQR_D3_10s', 3.230, 6.772, 29.0,  0.0, 0.18, 0.18, 0.70;
 'FB18R3_LQR_D3_10s',    3.214, 6.788, 32.5,  0.0, 0.18, 0.18, 0.53;
 'VERIFICA_CONSEGNA',    3.576, 6.426, 42.9,  0.0, 0.18, 0.18, 0.53;
 'VERIFICA_CONSEGNA_2',  3.224, 6.778, 37.4,  0.0, 0.18, 0.18, 0.53;
 'LQI_01',               3.228, 6.774, 23.6, 27.4, 7.31, 0.53, 2.11;
 'LQI_02',               3.890, 0.272, 54.8,  NaN,  NaN,  NaN,  NaN;
 'LQI_03',               3.224, 6.778, 42.7, 25.7, 7.21, 0.53, 2.29;
 'LQI_04',               3.214, 6.788, 26.7, 27.9, 7.34, 0.53, 2.64;
 'LQI_05',               3.226, 6.776, 27.4, 27.8, 7.35, 0.53, 2.81;
 'LQI_06',               3.232, 0.204, 54.7,  NaN,  NaN,  NaN,  NaN};
RIS_col = {'aggancio', 'durata', 'thMax', 'sat', 'VmRMS', 'eFin', 'thFin'};
RIS_tol = [0.0006, 0.0006, 0.06, 0.06, 0.006, 0.006, 0.006];     % mezza unita' dell'ultima cifra stampata
RIS_ok = true;
for RIS_k = 1:size(RIS_rif, 1)
    RIS_i = find(strcmp(T.prova, RIS_rif{RIS_k, 1}));
    if numel(RIS_i) ~= 1
        fprintf('   %-22s non trovata nella tabella\n', RIS_rif{RIS_k, 1});  RIS_ok = false;  continue
    end
    for RIS_c = 1:numel(RIS_col)
        RIS_a = T.(RIS_col{RIS_c})(RIS_i);  RIS_b = RIS_rif{RIS_k, 1 + RIS_c};
        if ~((isnan(RIS_a) && isnan(RIS_b)) || abs(RIS_a - RIS_b) <= RIS_tol(RIS_c))
            fprintf('   %-22s %-8s ricalcolato %.4f, atteso %.4f\n', RIS_rif{RIS_k, 1}, RIS_col{RIS_c}, RIS_a, RIS_b);
            RIS_ok = false;
        end
    end
end
RIS_d3 = strcmp(T.controllore, 'LQR D3');
fprintf('LQR D3: %d prove, avvio da fermo %d, aggancio tenuto fino a 10 s in %d\n', ...
        sum(RIS_d3), sum(T.avvioOK(RIS_d3)), sum(T.tenuta(RIS_d3)));
fprintf('LQI originale: %d prove, avvio da fermo %d, aggancio tenuto fino a 10 s in %d\n', ...
        sum(~RIS_d3), sum(T.avvioOK(~RIS_d3)), sum(T.tenuta(~RIS_d3)));
RIS_ok = RIS_ok && sum(T.tenuta(RIS_d3)) == 6 && sum(T.tenuta(~RIS_d3)) == 4 && all(T.avvioOK == 1);
if RIS_ok
    fprintf('ESITO: OK - le 12 prove danno le stesse metriche del 27/10 (D3 6/6 tenute, LQI 4/6)\n');
else
    fprintf('ESITO: DIVERSE - vedere le righe sopra\n');
end
fprintf(['Natura dei dati: segnali MISURATI nel gemello virtuale QLabs (non hardware fisico); metriche\n' ...
         'CALCOLATE da genera_risultati.m. Definizioni delle metriche: LEGGIMI.txt di questa cartella.\n']);
clear RIS_*
