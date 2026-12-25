%% pp_ filtering 
% filters between 0.5 and 30 Hz 

%%% input 
% projectinfo ~ struct: data organisation 
% filename ~ char: filename of EEG structure to be filtered

function pp_filtering(projectinfo, filename)

% load file
EEG = pop_loadset(fullfile(projectinfo.eeglabdata_storage, '1 - Raw', [filename, '.Raw.set']));

% down-sample
EEG = pop_resample(EEG, projectinfo.samplingfrequency);

% % removes test trials and trials 1-15 if necessary 
% for i=1:length(EEG.event)
%     if strcmp(EEG.event(i).type, 'STIM')
%         if ismember(EEG.event(i).codes{5,2}, 1:15)
%             EEG = pop_select(EEG, 'notrial', i);
%         end
%     end
% end

% Filters according to predefined frequency range
fprintf('Low-pass filtering below %dHz...\n', projectinfo.lowPass);
EEG = pop_eegfiltnew(EEG, 0, projectinfo.lowPass);
fprintf('High-pass filtering above %dHz...\n', projectinfo.highPass);
EEG = pop_eegfiltnew(EEG, projectinfo.highPass, 0);

% Applies notch filter
if strcmp(projectinfo.applyNotchFilter, 'yes')
    EEG = pp_removelinenoise(EEG, projectinfo.notchFilterFreq);
end

% Saves the filtered data
EEG.setname = [filename, '.Filtered'];
EEG.filename = [filename, '.Filtered.set'];
EEG.filepath = fullfile(projectinfo.eeglabdata_storage, '2 - Filtered');

fprintf('Saving %s%s.\n', EEG.filepath, EEG.filename);

if ~isdir(EEG.filepath)
    mkdir(EEG.filepath);
end
pop_saveset(EEG,'filename', EEG.filename, 'filepath', EEG.filepath);
end