%%
%% Apply zero-forcing equalization to the received signal and comes out with a decision
%%
%% [s_est,loc]=zero_force_equalizer(sig,mod,M,H)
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

function [s_est,loc]=zero_force_equalizer(sig,mod,M,H)
  sig_zf      = pinv(H)*sig;
  [s_est,loc] = threshold_detector(sig_zf,mod,M);
end

