%% pp_epoching
% epochs the data 

%%% input
% projectinfo ~ struct: data organisation 
% filename ~ char: EEG filename 

function pp_epoching(projectinfo, filename)

% selects the events used for epoching from the projectInfo struct 
eventlist = {
    projectinfo.events
    };
eventlist = eventlist{1};

% loads filtered EEG dataset   
if ischar(filename)
    EEG.filename=[filename, '.Filtered.set']; 
    EEG.setname=[filename, '.Filtered.set'];
    EEG.filepath= fullfile(projectinfo.eeglabdata_storage, '2 - Filtered');
    EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);
else
    EEG = filename;
end

% % renames the events in the filtered EEG dataset if necessary to be able to
% % select the first stimulus in a trial sequence 
% for i=1:length(EEG.event)
%     if strcmp(EEG.event(i).type, 'STIM')
%         if strcmp(EEG.event(i).codes{1,2},'somatosensory')
%             % if the stimulusnumber is one of 2-5
%             if EEG.event(i).codes{7,2}==1
%                 EEG.event(i).type='SOMA';
%                 if ismember(EEG.event(i).codes{7,2}, 2:5)
%                     EEG.event(i).type = 'REST';
%                 end
%             end
%         elseif strcmp(EEG.event(i).codes{1,2},'auditory')
%             EEG.event(i).type = 'AUDI';
%         end
%     end
% end

fprintf('Epoching and baselining.\n');

allevents = {EEG.event.type};
selectevents = [];
for e = 1:length(eventlist)
    selectevents = [selectevents find(strncmp(eventlist{e},allevents,length(eventlist{e})))];
end
EEG = pop_epoch(EEG,{},[projectinfo.startepoch projectinfo.endepoch],'eventindices',selectevents);

% remove baseline between 200 ms before trial onset and trial onset 
EEG = pop_rmbase(EEG, [-200 0]);
EEG = eeg_checkset(EEG);

% save set 
EEG.filename = [filename '.Epochs.set'];
EEG.filepath= fullfile(projectinfo.eeglabdata_storage, '3 - Epoched');

fprintf('Saving set %s%s.\n',EEG.filepath,EEG.filename);
pop_saveset(EEG,'filename', EEG.filename, 'filepath', EEG.filepath);

end