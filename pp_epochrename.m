%% pp_stimrename
% renames stimuli
% every stimulus consist of four letters each representing one condition or
% trialtype

% 'L'/'R' : stimulus presentation starts on the left/right hand
% 'A'/'S' : auditory or somatosensory
% '0'/'1' : blocktype 0 or 1
% '0'/'1'/'2': global standard, global deviant 1, global deviant 2

%%% input
% projectinfo ~ struct: paths
% filename ~ char: filename

function pp_epochrename(projectinfo, filename)

EEG.filename = [filename, '.interpolated.set'];
EEG.filepath = fullfile(projectinfo.eeglabdata_storage, '7 - Interpolated');
EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);
if ismember({'SOMA'}, [EEG.epoch.eventtype])
    evttype = {EEG.event.type};
    evttype(find(ismember(evttype, {'STIM'}))) = [];
    if ~isequal(numel({EEG.epoch.eventtype}), numel(evttype))
        eventcodes = {EEG.event.codes};
        remove_evtindices = ones(1, length(eventcodes));
        for evtidx = 1:length(eventcodes)
            if isequal(size(eventcodes{evtidx}, 1), 8)
                if ~isequal(eventcodes{evtidx}{7,2}, 1)
                    remove_evtindices(evtidx) = 0;
                end
            end
        end
        evttype =  evttype(logical(remove_evtindices));
    end
    if ~isequal(numel({EEG.epoch.eventtype}), numel(evttype))
        error('event and epoch numebrs not the same')
    end
    for cidx = 1:size(EEG.epoch, 2)
        
        if ~isempty(EEG.epoch(cidx).eventtype{1})
            EEG.epoch(cidx).eventtype(1)= evttype(cidx);
        end
        
    end
    OUTEEG = EEG;
    pop_saveset(OUTEEG, EEG.filename, EEG.filepath);
end
end

%% renamethisevent
% renames an individual event 

%%% input 
% INEEG ~ struct: EEG data
% cidx ~ double: current event index

%%% output
% OUTEEG ~ struct: EEG data

function OUTEEG = renamethisevent(INEEG, cidx)

stimname = cell(1,4);

if strcmp(INEEG.event(cidx).codes{2,2}, 'left')
    stimname{1} = 'L';
elseif strcmp(INEEG.event(cidx).codes{2,2}, 'right')
    stimname{1} = 'R';
end

if strcmp(INEEG.event(cidx).codes{1,2}, 'somatosensory')
    stimname{2} = 'S';
elseif strcmp(INEEG.event(cidx).codes{1,2}, 'auditory')
    stimname{2} = 'A';
end

if isequal(INEEG.event(cidx).codes{4,2}, 1)
    stimname{3} = '1';
elseif isequal(INEEG.event(cidx).codes{4,2}, 0)
    stimname{3} = '0';
end

% glostd : 0
% glodev1 : 1
% glodev2 : 2
if strcmp(INEEG.event(cidx).codes{6,2}, 'glostd')
    stimname{4} = num2str(0);
elseif strcmp(INEEG.event(cidx).codes{6,2}, 'glodev1')
    stimname{4} = num2str(1);
elseif strcmp(INEEG.event(cidx).codes{6,2}, 'glodev2')
    stimname{4} = num2str(2);
end

stimname = strjoin(stimname, '');
OUTEEG = INEEG; 
OUTEEG.event(cidx).type = stimname;

end