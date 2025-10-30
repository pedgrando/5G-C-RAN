addpath(genpath('Funcs'))
addpath(genpath('Receiver'))
addpath(genpath('Transmitter'))
addpath(genpath('Channel'))
addpath(genpath('TestBenches'))

set(groot,'DefaultLineLinewidth',2)
set(groot,'DefaultAxesFontSize',16)
set(groot,'DefaultAxesXGrid','on')
set(groot,'DefaultAxesYGrid','on')

isOctave = exist('OCTAVE_VERSION', 'builtin') ~= 0;
if isOctave
    pkg load communications
    pkg load miscellaneous
end
