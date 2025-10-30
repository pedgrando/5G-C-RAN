%% [H] = toeplitz_matrix(h,L)
%%
%% Calculate every possible syndrome for a given error correction capacity
%% and saves it in a file.
%%
%% Arguments:
%% h = impulse response of the channel
%% L = length of the impulse response
%% N = matrix size
%%
%% Return:
%% H = Toeplitz matrix
%%

%% Author : Pedro Antonio Bruno Grando; Matheus Violaro Bellini
%% Location : Telecom Paris

function [H] = toeplitz_matrix(h,L,N)

  H = zeros(N);     

  for i = 1:N             
    for j = 1:N          
      interval = j - i;   
      if interval >= -L && interval <= L  % Only fill if interval in [-L, L]
          H(i,j) = h(interval + L + 1);
      end
    end
  end
