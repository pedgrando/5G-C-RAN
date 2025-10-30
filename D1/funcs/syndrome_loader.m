%% [S]=syndrome_loader(code)
%%
%% Load the syndrome matrix from a file
%%
%% Arguments:
%% code = BCH code (Code object)
%%
%% Returns:
%% S = syndrome matrix
%%

%% Author : Pedro Antonio Bruno Grando; Matheus Violaro Bellini
%% Location : Telecom Paris

function [S] = syndrome_loader(code)

% Read syndromes from file
filename = sprintf('./data/syndromes_t%d.mat', code.t);
values = load(filename, 'syndromes'); 
S = values.syndromes;

end
