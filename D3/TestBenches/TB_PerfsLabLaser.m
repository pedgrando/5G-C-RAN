%% Testbench for getting the laser performances out of the experimental data collected in loco
%%
%%

%% Datasets

% 1 - Voltage and Power measurements
% I1 (mA) : input current to the laser 
% V1 (V)  : voltage across the laser
% P1 (W)  : optical power out of the laser
I1 = [1 2 3.2 5 6.5 8 9.5 11 12.5 14.5 15.4 16.5 18.1 19.5 22 24.2 25.5 28 29.9 32.1 34.1 35.9 37.9 40.1 42.1 44.2 46.2 48.1 49.9 53.2 56.1 59 63.1 66.1 68]; 
V1 = [0.73 0.76 0.77 0.79 0.8 0.81 0.82 0.83 0.83 0.84 0.84 0.85 0.86 0.86 0.87 0.87 0.88 0.88 0.88 0.89 0.89 0.9 0.9 0.9 0.91 0.91 0.91 0.92 0.92 0.93 0.93 0.94 0.95 0.95 0.96];
P1 = [64.4e-9 142.6e-9 263.2e-9 485.6e-9 780.8e-9 1.186e-6 1.796e-6 2.651e-6 3.855e-6 5.697e-6 7.56e-6 9.627e-6 13.44e-6 15.86e-6 25.62e-6 205e-6 386.4e-6 720e-6 957e-6 1.2e-3 1.452e-3 1.790e-3 2.035e-3 2.282e-3 2.508e-3 2.758e-3 2.988e-3 3.20e-3 3.408e-3 3.791e-3 4.102e-3 4.426e-3 4.866e-3 5.205e-3 5.402e-3];

% 2 - Optical spectrum measurements under and over threshold
% I2 (mA)  : input current to the laser
% P2 (dBm) : optical power out of the laser
I2 = [1 2 4 6 8 10 12.5 15 17 19 20 21 22.5 23 23.6 24.1 25.9 28.1 30 32 34 38 45 50 55 60];
P2 = [-70 -68 -66.5 -63.5 -61 -58.7 -55.2 -50 -46.2 -41.58 -39 -36.11 -30.70 -27.79 -22.8 -14.33 -6.02 -3.07 -1.51 -0.33 0.52 1.88 3.52 4.34 5.03 5.57];

% 3 - Optical spectrum measurements for extinction ratio
% I3 (mA)    : input current to the laser
% P3 (dBm)   : optical power out of the laser
% P3_1 (dBm) : left most significant mode of optical power out of the laser
% P3_2 (dBm) : right most significant mode of optical power out of the laser
I3 = [16 19 22 24 27 31 35 40 45 50 55 60];
P3 = [-48.4 -41.8 -33.5 -19.4 -4.62 -1.05 0.81 2.37 3.44 4.21 4.91 5.53];
P3_1 = [-51.3 -46.5 -42.1 -39.7 -40.1 -40.9 -41.3 -41.7 -42.1 -42.5 -42.5 -42.5];
P3_2 = [-50.9 -48.1 -44.5 -42.1 -42.5 -42.5 -42.5 -42.5 -42.5 -42.5 -42.5 -42.5];

% 4 - Optical spectrum measurements for chirp
% I4 (mA)     : input current to the laser
% lambda (nm) : wavelength of the laser
I4 = [17 18 19 21 22 22.5 23 24 25 27 30 33 36 39 42 45 48 51 54 57 60];
lambda = 1556 + 0.01 * [36 33 30 24 22 18 16 14 12 12 14 16 18 18 20 22 22 24 26 28 28];

%% Plots

clf
thr = 25;

% 1 - Voltage and Power measurements
figure(1)
P1 = P1 * 1e3; % convert to mW

[ax, h1, h2] = plotyy(I1, P1, I1, V1);

xlabel('Laser current I (mA)');
ylabel(ax(1), 'Optical Power P (mW)');
ylabel(ax(2), 'Voltage V (V)');
title('Laser Characteristics: Optical Power and Voltage vs. Drive Current');

set(h1, 'LineStyle', '-', 'Marker', 'o', 'LineWidth', 1.2);
set(h2, 'LineStyle', '--', 'Marker', 's', 'LineWidth', 1.2);

legend([h1; h2], {'P', 'V'}, 'Location', 'northwest');

% 2 - Optical spectrum measurements under and over threshold
figure(2)
plot(I2, P2, 'o-', 'LineWidth', 1.2);
xlabel('Laser current I (mA)');
ylabel('Optical Power P (dBm)');
title('Optical Spectrum: Power vs. Drive Current');
grid on;
xlim([min(I2) max(I2)]);

hold on;
yl = ylim();  
line([thr thr], yl, 'Color', 'r', 'LineStyle', '--', 'LineWidth', 1.2);
text(thr + 0.5, yl(1) + 0.05*(yl(2)-yl(1)), 'threshold', 'Color', 'r', 'FontWeight', 'bold');
hold off;

% 3 - Optical spectrum measurements for extinction ratio
figure(3)
P3_avg = (P3_1 + P3_2) / 2;
ER = P3 - P3_avg; % extinction ratio 
plot(I3, ER, 'o-', 'LineWidth', 1.2);
xlabel('Laser current I (mA)');
ylabel('Extinction Ratio (dB)');
title('Extinction Ratio vs. Drive Current');
grid on;
xlim([min(I3) max(I3)]);
hold on;
yl = ylim();
line([thr thr], yl, 'Color', 'r', 'LineStyle', '--', 'LineWidth', 1.2);
text(thr + 0.5, yl(1) + 0.05*(yl(2)-yl(1)), 'threshold', 'Color', 'r', 'FontWeight', 'bold');
hold off;

% 4 - Optical spectrum measurements for chirp
figure(4)
c = 3e8;               % speed of light in m/s
freqs = c ./ (lambda); % frequency in GHz
plot(I4, freqs, 'o-', 'LineWidth', 1.2);
xlabel('Laser current I (mA)');
ylabel('Frequency (GHz)');
title('Frequency vs. Drive Current');
grid on;
xlim([min(I4) max(I4)]);
hold on;
yl = ylim();
line([thr thr], yl, 'Color', 'r', 'LineStyle', '--', 'LineWidth', 1.2);
text(thr + 0.5, yl(1) + 0.05*(yl(2)-yl(1)), 'threshold', 'Color', 'r', 'FontWeight', 'bold');
text((min(I4) + thr) / 2, yl(2) - 0.05*(yl(2)-yl(1)), 'Blue Shift', 'Color', 'k', 'FontWeight', 'bold');
text((max(I4) + thr) / 2, yl(2) - 0.05*(yl(2)-yl(1)), 'Red Shift', 'Color', 'k', 'FontWeight', 'bold');
hold off;

