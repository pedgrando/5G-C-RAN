clear;
close all;
%% Optical fiber rate computation for C-RAN

% Parameters
Ts = 1/(20e6);      % symbol period (30 MHz BW + roll-off 0.5)
q = 10;             % bits/sample for QF
R_sample = 1 / Ts;  % symbol rate (Hz), also sampling rate

% Example data rate mode:
mode = '40M'; % '40k', '400k', '4M', '40M'

if (strcmp(mode, '40k') == 1)
    R = 40e3;
    Kmax = 2000;
elseif (strcmp(mode, '400k') == 1)
    R = 400e3;
    Kmax = 200;
elseif (strcmp(mode, '4M') == 1)
    R = 4e6;
    Kmax = 20;
elseif (strcmp(mode, '40M') == 1)
    R = 40e6;
    Kmax = 2;
end

Kvec = [1:(floor(Kmax/10)+1):Kmax];

R_fiber_DF = Kvec * R;              % bps
R_fiber_QF = Kvec * R_sample * q;   % bps

% Plot
figure;
semilogy(Kvec, R_fiber_DF, 'b-o', 'LineWidth', 2); hold on;
semilogy(Kvec, R_fiber_QF, 'r-s', 'LineWidth', 2);
grid on;
xlabel('Number of users K');
ylabel('Optical fiber raw data rate [bps]');
legend('DF', 'QF (q=10 bits/sample)');
title(sprintf('Fiber data rate vs K (mode = %s)', mode));


% Check bottleneck
C_fiber = 10e9;       % in bps
h = yline(C_fiber,'--k','Bottleneck', ...       
          'LabelHorizontalAlignment','center', ...
          'LabelVerticalAlignment','bottom', ...
          'LineWidth',1.8);
h.Annotation.LegendInformation.IconDisplayStyle = 'off';

fprintf('\n--- Optical Fiber Bottleneck Analysis ---\n');
fprintf('Fiber capacity: %.2f Gbps\n\n', C_fiber/1e9);

for kk = 1:length(Kvec)
    if R_fiber_DF(kk) > C_fiber
        df_status = 'Bottleneck';
    else
        df_status = 'OK';
    end
    
    if R_fiber_QF(kk) > C_fiber
        qf_status = 'Bottleneck';
    else
        qf_status = 'OK';
    end
    
    fprintf('K = %3d | DF rate = %6.2f Gbps (%s) | QF rate = %6.2f Gbps (%s)\n', ...
        Kvec(kk), R_fiber_DF(kk)/1e9, df_status, R_fiber_QF(kk)/1e9, qf_status);
end

