%% preprocessing pipeline for somatosensory-auditory local-global oddball
dbstop if error;
clear;
close all;
clc;

% load directories
addpath(genpath('/rds/project/tb419/rds-tb419-bekinschtein/Maria/Programming/Matlab_misc/Matlab_scripts'));
allproj_dir;
addpath(genpath(fullfile(cdir.saloglo,'saloglo_DataAnalysis' , 'saloglo_misc')));
saloglo_loadpaths;
addpath(fullfile(cdir.packages, 'eeglab'));
[ALLEEG EEG CURRENTSET ALLCOM] = eeglab;

% Set sampling frequency in Hz
projectinfo.samplingfrequency = 250;

% Exclude the following channels from ALL pre-processing stages and
% analyses i.e. the 2 outer rings
projectinfo.excludechannels = [1,8,14,17,21,25,32,38,43,44,48,49,56,63,64,68,69,73,74,81,82,88,89,94,95,99,107,113,114,119,120,121,125,126,127,128];

% Filter the data between following frequencies:
projectinfo.highpass = 0.5;
projectinfo.lowpass = 30;

% apply a notch filter (to remove 50 Hz line noise)?
projectinfo.applynotchfilter = 'yes'; % or 'no'
projectinfo.notchfilterfreq = 50; % Hz

% baseline correction
projectinfo.blcorr = [500 600]; % saloglo start of presentation of 5. stimulus at 600ms

% Set event names for epoching
projectinfo.events = {'SOMA', 'AUDI'};
projectinfo.startepoch = -0.2; % Start of epoch / trial in seconds. 0 means that the start of the epoch is stimulus onset
projectinfo.endepoch = 1.3; % End of epoch in seconds

% Specify non-EEG channels (heart and such) if present
projectinfo.nonEEGchannels = [];

% Add mff-import package
% open eeglab and go to:
% File / Manage EEGLAB extensions / Data import extensions
% Click 'MFFimport' and click 'Ok'
% raw data directory

% % generate set files for preprocessing
% % gets filenames for each participant
% % filenames = saloglo_getrawfilenames;
% % import EEG data (convert from mff to set)
% filenames=dir([projectinfo.rawdatastorage, '/saloglo*.mff']);
% filenames={filenames.name}';
% for idx=1:length(filenames)
%     if strcmp(filetype, 'mff')
%         pp_importdata(projectinfo, char(filenames(idx)));
%     end
% end
%
% % remove duplicate trials from repetitions in the recording (e.g. due
% % to a technical error, a block had to be repeated)
% pp_removeduplicatetrials(projectinfo);

%% iterate along all recordings and perform pre-processing steps

% generates a list of filenames for all participants
allfiles = saloglo_generate_participantnames;

for fileidx = 1 : length(allfiles)
    
    pp_importdata(projectinfo, char(allfiles(fileidx))); 
    
    %         % rename event
    %         pp_stimrename(projectinfo, char(allfiles(fileidx)));
    %
    %         % Down-sample
    %         % Filter between highpass and lowpass
    %         % Apply notch filter
    %         pp_filtering(projectinfo, char(allfiles(fileidx)));
    %
    %         % Epoch data
    %         pp_epoching(projectinfo, char(allfiles(fileidx)));
    %
    %         % removes duplicate trials  which might result from recording errors
    %         pp_trialcheck(projectinfo, char(allfiles(fileidx)), 1);
    %
    %         % Detect bad channels
    %         % Rereference to average
    %         pp_rejectartifacts(projectinfo, char(allfiles(fileidx)),1,1, 0, 1, 500,250)
    %
    %         % Remove remaining bad channels manually
    %         pp_inspectsignals(projectinfo, char(allfiles(fileidx)));
    %
    %         % Remove remaining bad trials manually
    %         pp_removebadtrials(projectinfo, char(allfiles(fileidx)));
    %
    %         % Run ICA
    %         pp_runICA(projectinfo, char(allfiles(fileidx)));
    %
    %         % Install VisEd Plugin
    %         % Reject components
    %         pp_rejectcomp(projectinfo, char(allfiles(fileidx)));
    %
    %         % Mark channels as bad and interpolate
    %         % Remove baseline
    %         % interpolate
    %         pp_rejectartifacts(projectinfo, char(allfiles(fileidx)),2,4,0,0);
    %
    %         % rereference to mastoid
    %         pp_rereference(projectinfo, char(allfiles(fileidx)), 3);
    %
    %         % rename epochs
    %         pp_epochrename(projectinfo, char(allfiles(fileidx)));
    
    saloglo_flipchannels(projectinfo, char(allfiles(fileidx)));
    %         % Flip electrodes left -> right
    pp_flip(projectinfo, char(allfiles(fileidx)));
    
    % lists removed trials with blocknumber and trialnumber
    pp_trialcheck(projectinfo, char(allfiles(fileidx)), 2);
    
end