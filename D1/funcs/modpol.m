%%
%% Apply shift registers to take the mod of two polynomials
%%
%% [p]=modpol(p1,p2)
%%
%% Arguments:
%% p1 = polynomial 1
%% p2 = polynomial 2
%%
%% Returns:
%% p = p1 mod p2
%%

%% Author : Pedro Antonio Bruno Grando; Matheus Violaro Bellini
%% Location : Telecom Paris

function [p] = modpol(p1,p2)

p2_order   = length(p2) - 1;
p1_reverse = p1(end:-1:1);
p          = zeros(1,p2_order);
p_old      = zeros(1,p2_order);

for i = 1:length(p1)
    p(1) = p1_reverse(i) + p2(1)*p_old(p2_order);
    for j = 2:p2_order
        p(j) = p2(j)*p_old(p2_order) + p_old(j-1);
    end
    p_old = p;
end

end

