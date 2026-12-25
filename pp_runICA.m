%% pp_runICA 
% run independent component analysis ('runica' algorithm) 

%%% input 
% projectinfo ~ struct: data organisation 
% filename ~ char: EEG filename 

function EEG = pp_runICA(projectinfo,filename) % ,icatype,pcacheck)

% 3: Find and remove bad channels
% if isfield(EEG,'badChannels')
%     badchannels = find(cell2mat({EEG.badChannels}));
%     if ~isempty(badchannels)
%         fprintf('\nFound %d bad channels: ', length(badchannels));
%         for ch=1:length(badchannels)-1
%             fprintf('%s,',EEG.chanlocs(badchannels(ch)).labels);
%         end
%         fprintf('%s\n',EEG.chanlocs(badchannels(end)).labels);
%         EEG = pop_select(EEG,'nochannel',badchannels);
%     else
%         fprintf('No bad channel info found.\n');
%     end
% end

if ~exist('icatype','var') || isempty(icatype)
    icatype = 'runica';
end

if (strcmp(icatype,'runica') || strcmp(icatype,'binica') || strcmp(icatype,'mybinica')) && ...
    (~exist('pcacheck','var') || isempty(pcacheck))
    pcacheck = true;
end

if ischar(filename)
% 2: Load file
     EEG = pop_loadset('filename', [filename, '.BadChannels.set'], 'filepath', [projectinfo.prepdatadir, '/4 - Bad channels detected']); 
   % EEG = pop_loadset('filename', sprintf('%s.set', filename), 'filepath', filepath);
else
    EEG = filename;
end

% % find and remove bad channels
% if isfield(EEG.chanlocs,'badchan')
%     badchannels = find(cell2mat({EEG.chanlocs.badchan}));
%     if ~isempty(badchannels)
%         fprintf('\nFound %d bad channels: ', length(badchannels));
%         for ch=1:length(badchannels)-1
%             fprintf('%s,',EEG.chanlocs(badchannels(ch)).labels);
%         end
%         fprintf('%s\n',EEG.chanlocs(badchannels(end)).labels);
%         EEG = pop_select(EEG,'nochannel',badchannels);
%     else
%         fprintf('No bad channel info found.\n');
%     end
% end

if strcmp(icatype,'runica') || strcmp(icatype,'binica') || strcmp(icatype,'mybinica')
    if pcacheck
        kfactor = 60;
        pcadim = round(sqrt(EEG.pnts*EEG.trials/kfactor));
        if EEG.nbchan > pcadim
            fprintf('Too many channels for stable ICA. Data will be reduced to %d dimensions using PCA.\n',pcadim);
            icaopts = {'extended' 1 'pca' pcadim};
        else
            icaopts = {'extended' 1};
        end
    else
        icaopts = {'extended' 1};
    end
else
    icaopts = {};
end

if strcmp(icatype,'mybinica')
    EEG = mybinica(EEG);
else
    EEG = pop_runica(EEG, 'icatype',icatype,'dataset',1,'chanind',1:EEG.nbchan,'options',icaopts);
end

% 5: Save data
if ischar(filename) && ~isempty(EEG.icaweights)
    EEG.saved = 'no';
    EEG.setname = [filename, '.ICA'];
    EEG.filename = [filename, '.ICA.set'];
    EEG.filepath = [projectinfo.prepdatadir, '/5 - ICA/'];
    if ~isdir(EEG.filepath)
        mkdir(EEG.filepath);
    end
   pop_saveset(EEG,'filename', EEG.filename, 'filepath', EEG.filepath);
end