%% pp_fliplefttoright
% mirrors right electrode activity on the left side 
function pp_flip(projectinfo, filename,varargin)

% load set
EEG.filename = [filename, '.interpolated.set'];
EEG.setname = [filename, '.interpolated.set'];
EEG.filepath = fullfile(projectinfo.eeglabdata_storage, '7 - Interpolated');
EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);

% flip channels 
fprintf('Mirror left-handed cortical activity on the right side ... \n');
EEG=fliplefttoright(projectinfo, EEG);
EEG = stimrename_fliplr(EEG); 

% save set 
if ~isfolder(EEG.filepath)
    mkdir(EEG.filepath);
end

%fprintf('Saving ', filename);
EEG.filename = [filename, '.flipped.set'];
EEG.setname = [filename, '.flipped.set'];
EEG.filepath = fullfile(projectinfo.eeglabdata_storage, '8 - Flipped');
pop_saveset(EEG,'filename', EEG.filename, 'filepath', EEG.filepath);

end

%% stimrename_fliplr
% renames events so that the laterality is removed since all trials are
% flipped to the right now 

%%% input 
% INEEG ~ struct: EEG data with four letter type names, e.g. 'LS10'

%%% output 
% OUTEEG ~ struct: EEG data with three letter type names, e.g. 'S10'

function OUTEEG = stimrename_fliplr(INEEG)

for idx = 1:length({INEEG.event.type})
    INEEG.event(idx).type = INEEG.event(idx).type(2:length(INEEG.event(idx).type));
end

for idx = 1:length({INEEG.epoch.eventtype})
    evt = INEEG.epoch(idx).eventtype{1}; 
    INEEG.epoch(idx).eventtype{1} = evt(2:length(evt));
end

OUTEEG = INEEG; 

end 

%% fliplefttoright 
% looks for epochs in which sensory stimulation occurred on
% the left and flips it to the right 

%%% input 
% INEEG ~ struct: EEG data   

%%% output 
% OUTEEG ~ struct: EEG data 

function  OUTEEG = fliplefttoright(projectinfo, INEEG)

% selecting only trials in which the left hand was stimulated 
EEG_right = saloglo_getdata(projectinfo, INEEG, 'laterality', 'right');
EEG_left = saloglo_getdata(projectinfo, INEEG, 'laterality', 'left');
EEG_left = flipchan(EEG_left);
INEEG=pop_mergeset(EEG_left, EEG_right); 
% eeg_sortepochs(EEG); 

INEEG.saved = 'no';
% [ALLEEG EEG index] = eeg_store(ALLEEG, EEG, CURRENTSET);
% eeglab redraw
fprintf('Channel laterality flipped.\n');
INEEG.flipped='yes';
OUTEEG=INEEG; 
end

%% flipchan 
% flips channels in EEG struct 

%%% input 
% INEEG ~ struct: EEG data

%%% output 
% OUTEEG ~ struct: EEG data 

function OUTEEG = flipchan(INEEG)

load GSN-HydroCel-128-Flipmap.mat

chanlabels = {INEEG.chanlocs.labels};

for f = 1:size(flipmap,1)
    chan1idx = strcmp(flipmap{f,1},chanlabels);
    chan2idx = strcmp(flipmap{f,2},chanlabels);
    if sum(chan1idx) == 1 && sum(chan2idx) == 1
        tmpdata = INEEG.data(chan1idx,:,:);
        INEEG.data(chan1idx,:,:) = INEEG.data(chan2idx,:,:);
        INEEG.data(chan2idx,:,:) = tmpdata;
    end
end

OUTEEG = INEEG; 

end 
