function [S_out, Ts_out] = TXRX_channel(S, Ts, B, params)
  %% Outputs samples of optical field after passing through a propagation channel with attenuation
  %% and chromatic dispersion.
  %%
  %% Arguments:
  %% * S (vector):		  samples of the optical field, in units of √W.
  %% * Ts (seconds):		sampling period.
  %% * B (Hz):          signal baseband frequency.
  %% * params (struct): channel parameters, from make_channel().
  %%
  %% Return values:
  %% * S_out (vector):	  samples of the optical field, in units of √W.
  %% * Ts_out (seconds):	sampling period.
  %%
  %% If params.B2 and params.B3 are different than zero, there will be
  %% chromatic dispersion.  
  %%
  %% The output sample Ts_out rate is the same as the input sample rate Ts.
  %%
  %% The output samples are the input samples multiplied by the attenuation and
  %% the chromatic dispersion.  The attenuation is given by params.Att, in dB/km,
  %% and the chromatic dispersion is given by params.B2 and params.B3, in ps/nm/km.

  %% Zero padding
  B2     = params.B2 * 1e-24; % Convert from ps^2/km to s^2/km
  B3     = params.B3 * 1e-36; % Convert from ps^3/km to s^3/km
  Fs     = 1/Ts;                                                        % Sampling frequency
  DTau   = (abs(B2)*(2*pi*B) + abs(B3/2)*(2*pi*B).^2)*params.L;         % Dispersion time
  safety = 1.5;                                                         % Safety factor
  Npad   = max(ceil(safety*DTau*Fs), 1024);                             % Number of points to pad
  Spad   = [zeros(Npad,1); S'; zeros(Npad,1)];
  
  % Signal spectral parameters
  Nfft  = 2^nextpow2(length(Spad));                    % Number of points in the FFT
  Bins  = (0:Nfft-1);                                  % Frequency bins
  Omega = 2*pi*(Bins - (Bins >= Nfft/2)*Nfft)*Fs/Nfft; % Frequency vector

  %% Chromatic dispersion
  if params.B2 == 0 && params.B3 == 0
    H = 1;                                                      % No chromatic dispersion
  else
    H = exp(-1i*((B2/2)*Omega.^2 + (B3/6)*Omega.^3)*params.L);  % Chromatic dispersion filter
  end

  % Correcting Spad size if needed
  if (length(H') >= length(Spad))
    Spad = [Spad; zeros(length(H) - length(Spad'),1)];
  end
 
  S_out = ifft(fft(Spad).*H');                                 % Apply the filter

  %% Zero padding removal
  S_out = S_out(Npad+1:Npad+length(S));    % Remove the padding

  %% Attenuation
  Att    = 10.^(-(params.Att*params.L)/20); % Attenuation factor
  S_out  = S_out .* Att;                    % Apply the attenuation
  Ts_out = Ts;

end
