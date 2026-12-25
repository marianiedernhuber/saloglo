%% pp_rejectartifacts
% semiautomatically reject bad trials and channels 

%%% input 
% projectinfo ~ char: data organisation
% filename ~ char: EEG filename
% pbadchan ~ double: 1 - delete bad channels; 2 - interpolate bad channels; 3 - do nothing
% refmode ~ double: 1 = common average 2 = laplacian average 3 = linked mastoid 4 = none
% prompt ~ double: 1 = manual mode 0 = automatic
% varsort ~ double; 1 = display channel and trial variance 0 = off
% chanvarthresh ~ double: channel variance threshold, default = 500
% trialvarthresh ~double: trial variance threshold default, default = 250

function pp_rejectartifacts(projectinfo, filename,pbadchan,refmode,prompt,varsort,chanvarthresh,trialvarthresh)

if ~exist('chanvarthresh','var') || isempty(chanvarthresh)
    chanvarthresh = 500;
end

if ~exist('trialvarthresh','var') || isempty(trialvarthresh)
    trialvarthresh = 250;
end

if ~exist('prompt','var') || isempty(prompt)
    prompt = 1;
end

if ~exist('varsort','var') || isempty(varsort)
    varsort = 1;
end

if ~exist('refmode','var')
    refmode = [];
end

% remove bad channels before ICA
if isequal(pbadchan, 1)
    %     EEG.setname = [filename, '.Epochs.set'];
    %     EEG.filename = [filename, '.Epochs.set'];
    %     EEG.filepath = fullfile(projectinfo.prepdatadir, '/3 - Epoched/');
    %
    EEG.setname = [filename, '.BadChannels.set'];
    EEG.filename = [filename, '.BadChannels.set'];
    EEG.filepath = fullfile(projectinfo.eeglabdata_storage, '4 - Bad channels detected');
    % interpolate after ICA
elseif isequal(pbadchan, 2)
    EEG.filename = [filename, '.ICA.pruned.set'];
    EEG.setname= [filename, '.ICA.pruned.set'];
    EEG.filepath =fullfile(projectinfo.eeglabdata_storage, '6 - ICA components removed');
    EEGold =  pop_loadset('filename', [filename, '.Epochs.set'], 'filepath', [projectinfo.eeglabdata_storage, '/3 - Epoched']); 
end

% load set
EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);

% % exclude channels
% if and(~isempty(projectinfo.excludechannels), ~isequal(EEG.nbchan, 92))
%     fprintf('Removing excluded channels.\n');
%     EEG = pop_select(EEG, 'nochannel', projectinfo.excludechannels);
% end

%% ARTIFACT REJECTION

if varsort
    assignin('base','EEG',EEG);
    uiwait(markartifacts(EEG,chanvarthresh,trialvarthresh));
    EEG = evalin('base','EEG');
end

if prompt
    evalin('base','eeglab');
    assignin('base','EEG',EEG);
    evalin('base','[ALLEEG EEG index] = eeg_store(ALLEEG,EEG,0);');
    VisEd(EEG,1,['[' num2str(1:EEG.nbchan) ']'],{});
    set(gcf,'Name', filename);
    uiwait
    EEG = evalin('base','EEG');
end

%% DEAL WITH BAD CHANNELS AND TRIALS

badchannels = find(cell2mat({EEG.chanlocs.badchan}));
badtrials = find(EEG.reject.rejmanual);

if prompt && (~exist('pbadchan','var') || isempty(pbadchan))
    pbadchanmodes = {'Delete','Interpolate','Do Nothing'};
    [pbadchan,ok] = listdlg('ListString',pbadchanmodes,'SelectionMode','single','Name','Bad Channels',...
        'PromptString','Process bad channels?');
    
    if ~ok
        return;
    end
end

if pbadchan == 1 || pbadchan == 2
    if isfield(EEG,'rejchan')
        for c = 1:length(EEG.rejchan)
            EEG.rejchan(c).badchan = 1;
        end
    else
        EEG.rejchan = [];
    end
    
    if ~isempty(badchannels)
        fprintf('\nDeleting bad channels...\n');
        EEG.rejchan = [EEG.rejchan EEG.chanlocs(badchannels)];
        EEG = pop_select(EEG,'nochannel',badchannels);
    end
    
    for c = 1:length(EEG.rejchan)
        EEG.rejchan(c).badchan = 0;
    end
    
    if pbadchan == 2
        fprintf('\nInterpolating bad channels...\n');
        EEG = eeg_interp(EEG,EEGold.chanlocs, 'spherical');
    end
else
    EEG.rejchan = [];
    fprintf('No channels deleted.\n');
end


if ~isempty(badtrials)
    fprintf('\nDeleting bad trials...\n');
    EEG = pop_select(EEG, 'notrial', badtrials);
    if isfield(EEG,'rejepoch')
        EEG.rejepoch = [EEG.rejepoch badtrials];
    else
        EEG.rejepoch = badtrials;
    end
else
    EEG.rejepoch = [];
    fprintf('\nNo trials deleted.\n');
end

%% RE-REFERENCING
EEG = rereference(EEG,refmode);
%
% if prompt && exist([EEG.filepath EEG.filename],'file')
%     choice = questdlg(sprintf('Overwrite %s?',EEG.filename),...
%         mfilename,'Yes','No','Yes');
%
%     if ~strcmp(choice,'Yes')
%         return;
%     end
% end

% baseline removal 
EEG = pop_rmbase(EEG, projectinfo.blcorr); 

% save set
EEG.filename=[filename, '.interpolated.set']; 
EEG.filepath=fullfile(projectinfo.eeglabdata_storage, '7 - Interpolated'); 
if ~isdir(EEG.filepath)
    mkdir(EEG.filepath);
end

fprintf('Saving %s%s.\n', EEG.filepath, EEG.filename);
eeg_checkset(EEG);
pop_saveset(EEG,'filename', EEG.filename, 'filepath', EEG.filepath);

% evalin('base','eeglab');
% assignin('base','EEG',EEG);
% evalin('base','[ALLEEG EEG index] = eeg_store(ALLEEG,EEG,0);');
% evalin('base','eeglab redraw');
