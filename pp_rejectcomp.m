%% pp_rejectcomp 
% reject bad independent components  

%%% input
% projectinfo ~ struct: data organisation 
% filename ~ char: EEG filename

function pp_rejectcomp(projectinfo, filename,varargin)

param = finputcheck(varargin, { ...
    'reject' , 'string' , {'on','off'}, 'on'; ...
    'skip' , 'string' , {'on','off'}, 'off'; ...
    'sortorder', 'integer', [], []; ...
    'prompt' , 'string' , {'on','off'}, 'on'; ...
    });

% specify file
destname = [filename '.ICA.pruned'];
destfile = [filename '.ICA.pruned.set'];
EEG = pop_loadset('filename', [filename, '.ICA.set'], 'filepath', fullfile(projectinfo.eeglabdata_storage, '5 - ICA')); 
% eegplot(EEG.data); 
if strcmp(param.skip,'off')
    if isempty(EEG.icaweights)
        EEG = computeic(EEG);
        if ~isfield(EEG.reject,'gcompreject') || isempty(EEG.reject.gcompreject)
            EEG.reject.gcompreject = zeros(1,size(EEG.icaweights,1));
        end
        EEG.saved = 'no';
        pop_saveset(EEG, 'savemode', 'resave');
    end
    
    evalin('base','eeglab');
    assignin('base','EEG',EEG);
    evalin('base','[ALLEEG EEG index] = eeg_store(ALLEEG,EEG,0);');
    
    if strcmp(param.reject,'on')
        
        if isempty(param.sortorder)
            param.sortorder = 1:size(EEG.icaweights,1);
        end
        
        EEG = VisEd(EEG,2,['[' num2str(param.sortorder) ']'],{});
        comptimefig = gcf;
        set(comptimefig,'Name',filename);
        g = get(comptimefig, 'UserData');
        badchan_old = cell2mat({g.eloc_file.badchan});
        
        for comp = 1:35:length(param.sortorder);
            if strcmp(param.prompt,'on')
                choice = questdlg(sprintf('Plot component maps %d-%d?',comp,min(comp+34,length(param.sortorder))),...
                    mfilename,'Yes','No','Yes');
                if ~strcmp(choice,'Yes')
                    break;
                end
            elseif comp > 35
                break;
            end
            pop_selectcomps(EEG, param.sortorder(comp:min(comp+34,length(param.sortorder))));
            uiwait;
            EEG = evalin('base','EEG');
            
            if ishandle(comptimefig)
                g = get(comptimefig, 'UserData');
                badchan_new = cell2mat({g.eloc_file.badchan});
                
                for c = 1:length(badchan_old)
                    if badchan_old(c) == 0 && (badchan_new(c) == 1 || EEG.reject.gcompreject(param.sortorder(c)) == 1)
                        g.eloc_file(c).badchan = 1;
                    elseif badchan_old(c) == 1 && (badchan_new(c) == 0 || EEG.reject.gcompreject(param.sortorder(c)) == 0)
                        g.eloc_file(c).badchan = 0;
                    end
                end
                set(comptimefig, 'UserData', g);
                eegplot('drawp',0,[],comptimefig);
            end
        end
        
        if ishandle(comptimefig)
            uiwait(comptimefig);
        end
        
        EEG = evalin('base','EEG');
        
        EEG.saved = 'no';
        
        if strcmp(param.prompt,'on')
            choice = questdlg(sprintf('Overwrite %s?',EEG.filename),...
                mfilename,'Yes','No','Yes');
            
            if ~strcmp(choice,'Yes')
                return;
            end
        end
        
        fprintf('Resaving to %s%s.\n',EEG.filepath,EEG.filename);
        pop_saveset(EEG, 'savemode', 'resave');
    end
    
    rejectics = find(EEG.reject.gcompreject);
    fprintf('\n%d ICs marked for rejection: ', length(rejectics));
    save(fullfile([projectinfo.prepdatadir, '/5 - ICA/', filename, '_rejectics.mat']), 'rejectics');
    
    fprintf('comp%d, ',rejectics(1:end));
    fprintf('\n');
    
    if strcmp(param.prompt,'on')
        choice = questdlg(sprintf('Reject marked ICs and overwrite %s?',destfile),...
            mfilename,'Yes','No','Yes');
        
        if ~strcmp(choice,'Yes')
            return;
        end
    end
    
    if ~isempty(rejectics)
        fprintf('Rejecting marked ICs\n');
        EEG = pop_subcomp( EEG, rejectics, 0);
        EEG = eeg_checkset(EEG);
    end
end

EEG.setname = destname;
EEG.filename = destfile;
fprintf('Finally saving %s%s.\n', EEG.filepath, EEG.filename);
EEG.filepath = [projectinfo.prepdatadir, '/6 - ICA components removed/'];
if ~isdir(EEG.filepath)
    mkdir(EEG.filepath);
end
pop_saveset(EEG,'filename', EEG.filename, 'filepath', EEG.filepath);

fprintf('\n');

evalin('base','eeglab');
assignin('base','EEG',EEG);
evalin('base','[ALLEEG EEG index] = eeg_store(ALLEEG,EEG,0);');
evalin('base','eeglab redraw');