%%
%% Returns parameters of a propagation channel.
%%
%% Arguments (as a series of 'parameter_name', parameter_value, ...) specify:
%% * Att (dB/km):	    Spatial attenuation of the propagation channel (default 0.2 dB/km).
%% * L (km):           Length of the propagation channel               (default 1 km).
%% * B2 (ps^2/km): Second-order dispersion coefficient                 (default -21.66 ps^2/km).
%% * B3 (ps^3/km): Third-order dispersion coefficient                  (default 0.146 ps^3/km).
%%

function s = make_channel(varargin)
  s = make_param_struct(varargin,      ...
			{{'Att', 0.2, 'real'},       ...
             {'L', 1, 'real'},         ...
			 {'B2', -21.66, 'real'},   ...
			 {'B3', 0.146, 'real'}});
end
