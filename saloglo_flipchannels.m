function saloglo_flipchannels(projectinfo, filename)

EEG.filename =[filename, '.interpolated.set'];
EEG.filepath = fullfile(projectinfo.eeglabdata_storage, '7 - Interpolated');
EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);

EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);
EEG = flipchan(EEG);

pop_saveset(EEG, EEG.filename, EEG.filepath); 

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