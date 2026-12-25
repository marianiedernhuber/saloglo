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

function pp_stimrename(projectinfo, filename)

EEG.filename = [filename, '.Raw.set'];
EEG.filepath = fullfile(projectinfo.eeglabdata_storage, '1 - Raw');
EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);

for cidx = 1:size(EEG.event, 2)
    
    if ~isempty(EEG.event(cidx).codes)
        if isequal(size(EEG.event(cidx).codes,1), 6)
            
            EEG = renamethisevent(EEG, cidx);
            
        elseif and(isequal(size(EEG.event(cidx).codes,1), 8), ...
                isequal(EEG.event(cidx).codes{7,2},1))
            
            EEG = renamethisevent(EEG, cidx);
            
        end
    end
    
end
OUTEEG = EEG;
pop_saveset(OUTEEG, EEG.filename, EEG.filepath);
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
    stimname{4} = num2str(3);
end

stimname = strjoin(stimname, '');
OUTEEG = INEEG; 
OUTEEG.event(cidx).type = stimname;

end