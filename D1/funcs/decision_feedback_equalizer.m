%%
%% Apply decision feedback equalization to the received signal and comes out with a decision
%%
%% [s_est,loc]=decision_feedback_equalizer(sig,mod,M,H)
%%
%% Arguments:
%% sig = received signal
%% mod = constellation type
%% M = constellation size
%% H = channel matrix
%%
%% Returns:
%% s_est = detected symbol sequence
%% loc = index of symbols in s
%%

%% Author : Pedro Antonio Bruno Grando; Matheus Violaro Bellini
%% Location : Telecom Paris

function [s_est,loc]=decision_feedback_equalizer(sig,mod,M,H)

  % QR Decomposition
  [Q,R] = qr(H);
  Z = Q' * sig;
  [~,col] = size(R);

  % Iterative estimation
  s_est = zeros(col,1);
  for i=col:-1:1
    % Subtract the feedback from already-decided symbols
    feedback = R(i,i+1:col) * s_est(i+1:col);    
        
    % Decide next symbol 
    curr_val = (Z(i) - feedback) / R(i, i);
    s_est(i) = threshold_detector(curr_val, mod, M);
  end
  
  % Index of symbols in s
  loc = 1:col;

end

