%% [ret]=syndrome_calculator(g)
%%
%% Calculate every possible syndrome for a given error correction capacity
%% and saves it in a file.
%%
%% Arguments:
%% code = BCH code (Code object)
%%

%% Author : Pedro Antonio Bruno Grando; Matheus Violaro Bellini
%% Location : Telecom Paris

function syndrome_calculator(code)

% Shift polynomial to the right
pshift = [0 1];

% Errors
err1      = [1];
err1_init = [1];
err2      = [0 1];
err2_init = [0 1];

% Generate all possible syndromes
syndromes = zeros(code.size, code.size, code.size);

% logic for just 1 error
for i = 1:code.size
  curr_syndrome = mod(modpol(err1,code.g),2);
  syndromes(:,i,i) = [curr_syndrome, zeros(1, code.size - length(curr_syndrome))];
  err1 = conv(err1, pshift);
end

% logic for 2 errors
if (code.t == 2)
  err1 = err1_init;
  for i = 1:code.size-1
    err2 = err2_init;
    for j = i+1:code.size
      err = [err1, zeros(1, code.size - length(err1))] + [err2, zeros(1, code.size - length(err2))];
      curr_syndrome = mod(modpol(err,code.g),2);
      syndromes(:,i,j) = [curr_syndrome, zeros(1, code.size - length(curr_syndrome))];
      err2 = conv(err2, pshift);
    end
    err1 = conv(err1, pshift);
    err2_init = conv(err2_init, pshift);
  end
end


% Write syndromes to file as a matrix
filename = sprintf('./data/syndromes_t%d.mat', code.t);
save(filename, 'syndromes');

end

