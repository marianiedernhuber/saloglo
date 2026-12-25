%% import_data
% converts data from .mff to .set

%%% input
% projectinfo ~ struct: data organisation
% basename ~ char: participant identifier

function pp_importdata(projectinfo, basename)

% chanlocfile = 'GSN-HydroCel-129.sfp';

rawstorage = fullfile(fullfile(projectinfo.EEGdata_storage, 'saloglo_EEG_raw'));
filename = dir(fullfile(rawstorage, numbersconverter(basename), 'saloglo*'));
files = {filename.name};

if isempty(files)
    error('No files found to import!\n');
end

for file = files
    
    EEG = pop_readegimff(fullfile(rawstorage, numbersconverter(basename), char(file)));
    
    EEG = eeg_checkset(EEG);
    
    % exclude channels
    if ~isempty(projectinfo.excludechannels)
        fprintf('Removing excluded channels.\n');
        EEG = pop_select(EEG, 'nochannel', projectinfo.excludechannels);
    end
    
    % renames event types
    % the first event in the trial is now called 'AUDI' for auditory trials and
    % 'SOMA' for somatosensory trials
    % renames the 2-5 eventmarkers for the somatosensory stimuli in the
    % local-global tactile oddball paradigm to 'REST'
    
    for idx=1:length(EEG.event)
        if strcmp(EEG.event(idx).type, 'STIM')
            if strcmp(EEG.event(idx).codes{1,2},'somatosensory')
                % if the stimulusnumber is one of 2-5
                if EEG.event(idx).codes{7,2}==1
                    EEG.event(idx).type='SOMA';
                    if ismember(EEG.event(idx).codes{7,2}, 2:5)
                        EEG.event(idx).type = 'REST';
                    end
                end
            elseif strcmp(EEG.event(idx).codes{1,2},'auditory')
                EEG.event(idx).type = 'AUDI';
            end
        end
    end
    
    % % removes test trials and trials 1-15 and testblocks
    % for idx=1:length(EEG.event)
    %     if strcmp(EEG.event(idx).type, 'STIM')
    %         if or(ismember(EEG.event(idx).codes{5,2}, 1:15), ...
    %                 ismember(EEG.event(idx).codes{3,2}, 1:2))
    %             EEG = pop_select(EEG, 'notrial', idx);
    %         end
    %     end
    % end
    
    % Store the raw EEGLAB signal
    EEG.subject = basename;
    EEG.setname = [filename, '.Raw'];
    EEG.filename = [filename, '.Raw.set'];
    EEG.filepath = fullfile(projectinfo.prepdatadir, '0_Rawseparated', basename);
    
    if ~isfolder(EEG.filepath)
        mkdir(EEG.filepath);
    end
    
    pop_saveset(EEG,'filename', EEG.filename, 'filepath', EEG.filepath);
end
end


function outbasename = numbersconverter(basename)

sephere = regexp(basename, 't0[0-9]$');
if ~isempty(sephere)
    basename(sephere+1) = [];
end

outbasename = basename;
end