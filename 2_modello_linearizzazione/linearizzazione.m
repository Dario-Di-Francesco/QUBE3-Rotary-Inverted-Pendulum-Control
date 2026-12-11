function [A_down,B_down,C_down,D_down,A_up,B_up,C_up,D_up]=linearizzazione(modello)   
    open_system(modello);
    
    
    x0 = [0;0;0;0];
    u0 = 0;
    
    [X,U,Y,DX,options] = trim(modello,x0,u0,[],1:4,[]);
    disp('Stato di equilibrio X:')
    disp(X)
    
    disp('Ingresso di equilibrio U:')
    disp(U)
    
    disp('Derivate degli stati DX:')
    disp(DX)
    
    disp('Residuo massimo:')
    disp(norm(DX,inf))
    
    %% Linearizzazione CTRL_A - pendolo in basso
    
    [A_down,B_down,C_down,D_down] = linmod(modello,X,U);
    
    % Autovalori della matrice dinamica
    autovalori_down = eig(A_down)
    
    
    %% Equilibrio invertito CTRL_A
    
    x0_up = [0;pi;0;0];
    u0_up = 0;
    
    [X_up,U_up,Y_up,DX_up] = trim(modello,x0_up,u0_up,[],1:4,[]);
    
    disp('Stato di equilibrio X:')
    disp(X_up)
    
    disp('Ingresso di equilibrio U:')
    disp(U_up)
    
    disp('Derivate degli stati DX:')
    disp(DX_up)
    
    disp('Residuo massimo:')
    disp(norm(DX_up,inf))
    
    
    % Verifica dell'equilibrio
    norm(DX_up,inf)
    
    %% Linearizzazione intorno all'equilibrio invertito
    
    [A_up,B_up,C_up,D_up] = linmod(modello,X_up,U_up);
    
    autovalori_up = eig(A_up)

end