clear all; close all;

% IDENTYFIKACJA 

TzewN   = -20;          % oC        Temperatura zewnętrzna
TkzN    =  30;          % oC        Temperatura wprowadzanego powietrza
Tw1N    =  20;          % oC        Temperatura pomieszczenia nr 1
Tw2N    =  15;          % oC        Temperatura pomieszczenia nr 2

PkN     =  10000;       % W         Strumień ciepła z klimatyzatora

sp1     =  30;          % m2        Pole powierzchni pokoju nr 1
hp1     =  3;           % m         Wysokosc pokoju nr 1
Vp1     =  sp1*hp1;     % m3        Objętość pokoju nr 1

sp2     =  20;          % m2        Pole powierzchni pokoju nr 2
hp2     =  3;           % m         Wysokosc pokoju nr 2
Vp2     =  sp2*hp2;     % m3        Objętość pokoju nr 2

a       =  2;           %           Parametr
cpp     =  1000;        % J/(kgK)   Powietrze
rop     =  1.2;         % kg/m3     Powietrze

% Identyfikacja parametrów statycznych

FpN = PkN/(cpp*rop*(TkzN-Tw1N));
Cv1 = cpp * rop * Vp1;
Cv2 = cpp * rop * Vp2;

% Równania dynamiki

Ks2 = PkN/(a*(Tw1N - TzewN) + (Tw2N - TzewN));
Ks1 = a*Ks2;
K0  = (PkN - Ks1 * (Tw1N - TzewN))/(Tw1N-Tw2N);

% WYZNACZANIE PUNKTU PRACY

% Warunki początkowe

% Wejścia

Tkz0    = TkzN + 0;                                                                         % Temperatura początkowa wprowadzanego powietrza [oC]
Fp0     = FpN + 0;                                                                          % Początkowy przepływ powietrza [m3/s]
Tzew0   = TzewN + 0;                                                                        % Temperatura początkowa zewnętrzna [oC]

% Wyjścia

Tw10 = (cpp * rop * Fp0 * Tkz0 + Ks1 * Tzew0 + K0 * (Ks2*Tzew0) ... 
        /(Ks2 + K0)) / (cpp * rop * Fp0 + Ks1 + K0 - power(K0,2)/(Ks2 + K0));               % Temperatura początkowa pomieszczenia nr 1 [oC]
Tw20 = (K0 * Tw10 + Ks2 * Tzew0) / (Ks2 + K0);                                              % Temperatura początkowa pomieszczenia nr 2 [oC]

% Wyświetlanie danych o modelu

fprintf("Początkowe dane o modelu:\n");

fprintf('FpN = %8.4f m3/s\n',  FpN);
fprintf('K0  = %8.2f W/K\n' ,  K0 );
fprintf('Ks1 = %8.2f W/K\n' ,  Ks1);
fprintf('Ks2 = %8.2f W/K\n' ,  Ks2);
fprintf('Cv1 = %8.2f W/K\n' ,  Cv1);
fprintf('Cv2 = %8.2f W/K\n' ,  Cv2);
fprintf('Tw10 = %8.2f oC\n' ,  Tw10);
fprintf('Tw20 = %8.2f oC\n' ,  Tw20);

% Symulacja

czas        = 1200;         % czas symulacji [s]
czas_skok   = 100;          % moment skoku sygnału podczas symulacji [s]
dTkz        = 0;            % skok temperatury wprowadzanego powietrza [oC]
dTzew       = 0;            % skok temperatury zewnetrznej [oC]
dFp         = 0.1;            % skok przeplywu [m3/s]

% Identyfikacja

out = sim('Lab2scheme.slx', czas);

y2 = out.aTwp2;
t = out.tout;

% Przesunięcie wykresu o offset

figure; hold on; grid on;

yOffset = 0.1;
xOffset = 50;
xlim([-xOffset, max(t)]);
ylim([min(y2) - yOffset, max(y2) + yOffset]);

plot(t, y2, 'DisplayName', 'Odpowiedź skokowa obiektu');

y0   = y2(1);                   % wartość początkowa
yust = mean(y2(end-20:end));    % wartość ustalona (średnia z końcówki)

yline(yust, '--', sprintf('\\fontsize{6} Tw2 w stanie ustalonym = %.3f^oC', yust));
yline(y0,   '--', sprintf('\\fontsize{6} Tw2 w stanie początkowym = %.2f^oC', y0));

xline(czas_skok,    '--', '\fontsize{6} Moment skoku');

% Przeskalowanie wartości z rysunku i rysowanie stycznej

% wartości odczytane z właściwości linii dodanej ręcznie w edytorze wykresu

Xstyczna = [ 0.229761904761905, 0.411904761904762 ];
Ystyczna = [ 0.158235668789809, 0.877707006369427 ];

ax  = gca;
pos = ax.InnerPosition;

xd = ax.XLim(1) + (Xstyczna - pos(1)) / pos(3) * diff(ax.XLim);
yd = ax.YLim(1) + (Ystyczna - pos(2)) / pos(4) * diff(ax.YLim);

line(ax, xd, yd, 'DisplayName', 'Styczna w punkcie przegięcia'); % styczna

xlabel('t [s]'); ylabel('Tw2 [^oC]');
title("Identyfikacja parametrów modelu FOTD metodą stycznej.");

% Przecięcia stycznej z poziomami

m  = diff(yd) / diff(xd);                 % nachylenie stycznej [oC/s]
x0 = xd(1) + (y0   - yd(1)) / m;          % przecięcie z poziomem bazowym [s]
x1 = xd(1) + (yust - yd(1)) / m;          % przecięcie z poziomem ustalonym [s]

% Parametry modelu

T0  = x0 - czas_skok;                     
T   = x1 - x0;                             
k   = (yust-y0)/(dFp);

out2 = sim('Lab2scheme2.slx', czas);

ymodel  = out2.amodel;
t2      = out2.tout;

% Pionowe linie przerywane

xline(ax, x0, '--');
xline(ax, x1, '--');

% Strzałki dwustronne na stałym poziomie

yarr = 14.95;                             % wysokość strzałek
dyt  = 0.005;                             % odstęp podpisu od strzałki

% T_0: od momentu skoku do przecięcia z poziomem bazowym

plot(ax, [czas_skok x0], [yarr yarr], 'k-', 'HandleVisibility', 'off');
plot(ax, czas_skok, yarr, 'k<', 'MarkerFaceColor', 'k', 'MarkerSize', 5, 'HandleVisibility', 'off');
plot(ax, x0,        yarr, 'k>', 'MarkerFaceColor', 'k', 'MarkerSize', 5, 'HandleVisibility', 'off');
text(ax, (czas_skok + x0)/2, yarr + dyt, 'T_0', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');

% T: od przecięcia z poziomem bazowym do przecięcia z poziomem ustalonym

plot(ax, [x0 x1], [yarr yarr], 'k-', 'HandleVisibility', 'off');
plot(ax, x0, yarr, 'k<', 'MarkerFaceColor', 'k', 'MarkerSize', 5, 'HandleVisibility', 'off');
plot(ax, x1, yarr, 'k>', 'MarkerFaceColor', 'k', 'MarkerSize', 5, 'HandleVisibility', 'off');
text(ax, (x0 + x1)/2, yarr + dyt, 'T', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');

% Pionowa strzałka: od wartości początkowej do ustalonej

dxv = 50;                                   % odsunięcie od linii przecięcia z poziomem ustalonym
xv  = x1 + dxv;                             % położenie strzałki na osi czasu

if yust >= y0
    mGora = '^'; mDol = 'v';                % ustalona powyżej początkowej -> strzałka na odwrót
else
    mGora = 'v'; mDol = '^';
end

plot(ax, [xv xv], [y0 yust], 'k-', 'HandleVisibility', 'off');
plot(ax, xv, yust, ['k' mGora], 'MarkerFaceColor', 'k', 'MarkerSize', 5, 'HandleVisibility', 'off');
plot(ax, xv, y0,   ['k' mDol],  'MarkerFaceColor', 'k', 'MarkerSize', 5, 'HandleVisibility', 'off');
text(ax, xv + 10, (y0 + yust)/2, sprintf('k'), ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');

% Wypisanie parametrów w konsoli

fprintf('\nParametry odpowiedzi skokowej Tw2:\n');
fprintf('Moment skoku        = %8.2f s\n',      czas_skok);
fprintf('Poziom bazowy y0    = %8.4f oC\n',     y0);
fprintf('Poziom ustalony     = %8.4f oC\n',     yust);
fprintf('Nachylenie stycznej = %8.5f oC/s\n',   m);
fprintf('Przecięcie z y0  t0 = %8.2f s\n',      x0);
fprintf('Przecięcie z yust   = %8.2f s\n',      x1);
fprintf('T_0                 = %8.2f s\n',      T0);
fprintf('T                   = %8.2f s\n',      T);
fprintf('k                   = %8.2f s\n',      k);


% Rysowanie drugiego wykresu - porównanie odpowiedzi obiektu vs modelu

% Przesunięcie wykresu o offset

figure; hold on; grid on;

yOffset = 0.1;
xOffset = 50;
xlim([-xOffset, max(t)]);
ylim([min(y2) - yOffset, max(y2) + yOffset]);

plot(t,     y2, 'DisplayName', 'Odpowiedź obiektu');
plot(t2,    y0 + ymodel, 'Color', 'k', 'LineStyle','--', 'DisplayName', 'Odpowiedź modelu FOTD');
legend('show', 'Location','bestoutside'); xlabel('t [s]'); ylabel('Tw2 [^oC]');
title("Porównanie odpowiedzi obiektu oraz modelu FOTD.");