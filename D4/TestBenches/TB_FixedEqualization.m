%% This simulation tests the rejection rate of the system
%% for different transmission rates to study its impacts
%% on the overall performance.

clear

%% Simulation parameters
Eq = 2;    % selected data rate for all the users (1:'zf', 2:'dfe')
Limit = 2; % 4 - {40k,400k,4M,40M}
           % 3 - {400k,4M,40M}
           % 2 - {4M,40M}


%% Simulation
rxs = {'zf', 'dfe'};
rx = rxs{Eq};

[K_40k,rej_40k] = d4_perfs_students('40k', rx);
[K_400k,rej_400k] = d4_perfs_students('400k', rx);
[K_4M,rej_4M] = d4_perfs_students('4M', rx);
[K_40M,rej_40M] = d4_perfs_students('40M', rx);

%% Plot
clf; hold on;
LW   = 1.4;
FS   = 14;

if Limit == 4
    plot(K_40k, rej_40k, 'r--', 'LineWidth',LW);
elseif Limit == 3
    plot(K_400k, rej_400k, 'g--', 'LineWidth',LW);
end
plot(K_4M, rej_4M, 'b--', 'LineWidth',LW);
plot(K_40M, rej_40M, 'm--', 'LineWidth',LW);
xlabel('Number of users K');
ylabel('Rejection rate');
grid on;
title(sprintf('Rejection rate vs K, rx=%s', rx));
if Limit == 4
    legend('40k','400k','4M','40M');
elseif Limit == 3
    legend('400k','4M','40M');
else
    legend('4M','40M');
end
ylim([0 1]);