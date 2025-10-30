%% 
%% Code class defining the parameters of the BCH code and its methods
%%

%% Author : Pedro Antonio Bruno Grando; Matheus Violaro Bellini
%% Location : Telecom Paris

classdef Code
  properties
    size = 31;         % Codeword size
    t;                 % Error correction capacity
    g;                 % Generator polynomial
  end

  methods

    %% Constructor function
    %%
    %% Arguments:
    %% t = error correction capacity [ 1 2 ]
    %%
    %% Returns:
    %% code = Code object
    %%
    function obj = Code(t)
      obj.t = t;

      % Minimal polynomials
      p1 = [1 0 1 0 0 1]; 
      p2 = [1 0 1 1 1 1]; 

      % Generator polynomials
      g1 = p1;
      g2 = mod(conv(p1, p2),2);

      if (t == 1)
        obj.g = g1;
      elseif (t == 2)
        obj.g = g2;
      else
        error('Invalid error correction capacity! t should be either 1 or 2. It is %d.', t);
      end
    end

    %% Encode a message m using a BCH code with error correction capacity t.
    %%
    %% Arguments:
    %% m = unenconded message
    %%
    %% Returns:
    %% c = codeword
    %%
    function c = encode(obj, m)
      c = zeros(1, obj.size);
      
      % Encoding
      gen_order = length(obj.g) - 1;
      m_s = conv([zeros(1, gen_order), 1], m);  % x^(n-k)*m
      m_c = modpol(m_s, obj.g);

      m_c = [m_c, zeros(1, obj.size-length(m_c))];
      m_s = [m_s, zeros(1, obj.size-length(m_s))];
      c = mod((m_c + m_s), 2);
    end
    
    %% Decode a received codeword r using maximum likelihood decoding. 
    %%
    %% Arguments:
    %% r = received codeword
    %%
    %% Returns:
    %% m = decoded message
    %%
    function m = decode(obj, r)
      S = syndrome_loader(obj);                         % Syndrome matrix
      err = mod(modpol(r,obj.g),2);       
      err = [err, zeros(1, obj.size-length(err))];      % Error vector
      hdist = obj.size;                                 % Hamming distance  
      imin = [0 0];                                     % Index of the minimum syndrome
      c_detected = r;                                   % Detected codeword

      % Find error vector in syndrome matrix
      if (sum(err) == 0)

      elseif (obj.t == 1)
        
        % Search for the syndrome at minimum Hamming distance
        for i = 1:obj.size
          curr_hdist = sum(S(:,i,i) ~= err');
          if (curr_hdist < hdist)
            hdist = curr_hdist;
            imin = [i i];
          end
        end

        c_detected(imin(1)) = c_detected(imin(1)) + 1;

      else % obj.t == 2

        % Search for the syndrome at minimum Hamming distance
        for i = 1:obj.size
          for j = i:obj.size
            curr_hdist = sum(S(:,i,j) ~= err');
            if (curr_hdist < hdist)
              hdist = curr_hdist;
              imin = [i j];
            end
          end
        end

        if (imin(1) == imin(2))
          c_detected(imin(1)) = c_detected(imin(1)) + 1;
        else
          c_detected(imin(1)) = c_detected(imin(1)) + 1;
          c_detected(imin(2)) = c_detected(imin(2)) + 1;
        end

      end
      
      % Return decoded message
      m = mod(c_detected(length(obj.g):end),2);

    end

  end
end
