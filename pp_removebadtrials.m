%% pp_removebadtrials
% visually identify bad trials and remove them 

%%% input 
% projectinfo ~ struct: data organisation 
% filename ~ char: EEG filename

function pp_removebadtrials(projectinfo, filename)

% load set 
EEG.setname = [filename, '.BadChannels.set'];
EEG.filename = [filename, '.BadChannels.set'];
EEG.filepath = fullfile(projectinfo.eeglabdata_storage, '4 - Bad channels detected');
EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);


% detectbadtrials(EEG,1,1);
%         % Identify bad trials using Sri's script
%         opts.reject = 0; opts.recon = 1;
%         opts.threshold = 0; opts.slope = 1;
%         badtrials = preprocess_managebadtrials(EEG,opts);

evalin('base','manualdetect = 0;');

evalin('base','badtrials = [];');

eegplot(EEG.data, 'command', 'badtrials = TMPREJ; manualdetect = 1');

% pop_eegplot(EEG, 'typerej', 0, 'superpose',1, 'reject',1);
assignin('base', 'EEG', EEG);

% evalin('base','BadChanDetectionComplete=0;');
%     %evalin('base','BadChannels=[];');
% 
%     tmpcom = [ ...
%         %'BadChannels = TMPREJELEC;' ...
%         'BadChanDetectionComplete=1;' ...
%     ] ;
    
%Wait until the user has finished reviewing.
done = 0;
while ~done
    done=evalin('base','manualdetect');
    badtrials =evalin('base','badtrials');
    pause(0.01);
end

if ~isempty(badtrials)
    badtrials = eegplot2trial(badtrials,EEG.pnts,EEG.trials);
    badtrials = find(badtrials==1);
end

% Remove bad trials
disp(['Removing noisy trials: ', num2str(badtrials)]);
EEG = pop_select(EEG, 'notrial', badtrials);

% Save the clean data
if ~isdir(EEG.filepath)
    mkdir(EEG.filepath);
end
% EEG.rejepoch = union(EEG.rejepoch, badtrials);

pop_saveset(EEG, 'filename', EEG.filename, 'filepath', EEG.filepath); 
end