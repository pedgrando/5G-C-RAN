%% This simulation tests the rejection rate of the system
%% for different equalization schemes to study its impacts
%% on the overall performance.

clear

%% Simulation parameters
R = 4;    % selected data rate for all the users (1:'40k', 2:'400k', 3:'4M', 4:'40M')

%% Simulation
modes = {'40k', '400k', '4M', '40M'};
mode = modes{R};

[K_zf,rej_zf] = d4_perfs_students(mode, 'zf');
[K_dfe,rej_dfe] = d4_perfs_students(mode, 'dfe');

%% Plot
clf; hold on;
LW   = 1.4;
FS   = 14;

plot(K_zf, rej_zf, 'r--', 'LineWidth',LW);
plot(K_dfe, rej_dfe, 'b--', 'LineWidth',LW);
xlabel('Number of users K');
ylabel('Rejection rate');
grid on;
title(sprintf('Rejection rate vs K, mode=%s', mode));
legend('ZF','DFE');
ylim([0 1]);

