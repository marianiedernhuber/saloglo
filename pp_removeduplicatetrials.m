%% pp_removeduplicatetrials
% how to handle duplicate data from netstation crashes etc.
% sometimes there are several mff files for one participant
% I go through all of them and see which of the data to keep
% this function produces one EEG file per participant and puts them in the
% 1 - Raw folder 

%%% input 
% projectinfo ~ struct: data organisation 

function pp_removeduplicatetrials(projectinfo)
disp('Extracting files from target folder ...');

% storage directory of multiple raw files of the same participant 
files=dir([projectinfo.eeglabdata_storage, '/0 - Raw separated/', '*.set']);
files={files.name};

eegidx=cellfun(@(x)sscanf(x, 'saloglo_part%d'), files, 'UniformOutput', 0);
eegidx=cell2mat(eegidx);
partidx=unique(eegidx);

for i=1:length(partidx)
    loc=find(eegidx==partidx(i));
    [ALLEEG EEG CURRENTSET ALLCOM] = eeglab;
    for k=1:length(loc)
        filename=char(files(loc(k)));
        disp(['Loading ', filename]);
        EEG=pop_loadset(fullfile(projectinfo.eeglabdata_storage, '0 - Raw separated', filename));
        EEG = eeg_checkset(EEG); 
        [ALLEEG EEG index] = eeg_store(ALLEEG, EEG);
    end
    %index duplicate trials
    for j=1:length(ALLEEG)-1
        disp(['Checking for duplicates in ', ALLEEG(j).setname, ' and ', ALLEEG(j+1).setname]);
        EEG=compEEGcodes(ALLEEG(j), ALLEEG(j+1));
        disp(['Merging ', ALLEEG(j).setname, ' and ', ALLEEG(j+1).setname]);
        EEG = eeg_checkset(EEG); 
        [ALLEEG EEG index] = eeg_store(ALLEEG, EEG, j+1);
        disp(['Storing new dataset as ' ALLEEG(j+1).setname]); 
    end
    
    fname=['saloglo_part', num2str(partidx(i)), '.Raw.set'];
    disp(['Finally saving as ', fname]);
    EEG=pop_saveset(EEG, 'filename', fname, 'filepath', [projectinfo.eeglabdata_storage, '/1 - Raw/']);
end

end 

%% compEEGcodes
% compares whether 2 EEG datasets contains trials with the same codes and
% removes the duplicate trials in the older EEG set and combines the two
% datasets

%%% input
% EEG1 ~ struct: EEG data
% EEG2 ~ struct: EEG data

%%% output 
% EEG_comb ~ struct: merged EEG data

function [EEG_comb]= compEEGcodes(EEG1, EEG2)

if and(isempty(EEG1.event), isempty(EEG2.event))
    error('Both EEGs are empty');
elseif isempty(EEG1.event)
    EEG_comb = EEG2;
elseif isempty(EEG2)
    EEG_comb = EEG1;
else
    
    eeg1codes={EEG1.event.codes};
    eeg2codes={EEG2.event.codes};
    
    % extract trial and block numbers
    tbn_eeg1=extract_tbnumbers(eeg1codes);
    tbn_eeg1=tbn_eeg1';
    tbn_eeg2=extract_tbnumbers(eeg2codes);
    tbn_eeg2=tbn_eeg2';
    
    % boolean
    [doubletrials]=ismember(tbn_eeg1, tbn_eeg2, 'rows');
    excl_trialidx=find(doubletrials==1);
    
    % picks the newer dataset
    if str2num(get_setidx(EEG1.setname))<str2num(get_setidx(EEG2.setname))
        EEG1=pop_selectevent(EEG1, 'omitevent', excl_trialidx, 'deleteevents', 'on');
        EEG_comb=pop_mergeset(EEG1, EEG2);
        EEG_comb.setname=EEG2.setname;
    end
end
end

%% extract_tbnumbers
% gets an EEG dataset from the bimodal hierarchical oddball paradigm 
% extracts the trialnumbers from the event codes (eeglab) 

%%% input 
% eegcodes ~ cell matrix: event codes from the eeglab set file
% (as obtained using an EEG struct in EEG lab and performing {EEG.event.codes})

% output: 
% coll_eegcodes ~ double array: trialnumbers and block numbers
% the first row represents the block numbers and the second row the trial
% numbers

function coll_eegcodes= extract_tbnumbers(eegcodes)

% trial number
coll_eegcodes=cell(2,length(eegcodes)); 
for i=1:length(eegcodes)
    if ~isempty(eegcodes{i})
        coll_eegcodes{1,i}=eegcodes{i}{3,2};
        coll_eegcodes{2,i}=eegcodes{i}{5,2};
    else
        coll_eegcodes{1,i}=0;
        coll_eegcodes{2,i}=0;
    end
end
coll_eegcodes=cell2mat(coll_eegcodes); 
end
