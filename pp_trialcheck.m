%% pp_trialcheck 
% checks whether the blocks and trials in the preprocessed EEG struct match the input in the input struct when
% running the task

%%% input 
% projectinfo ~ struct: data organisation 
% filename ~ char: EEG filename 
% idx ~ double: 1: performs trial check at the end of the preprocessing, 2: performs trial check at the start of the preprocessing 

function pp_trialcheck(projectinfo, filename, idx)

if idx ==1
    % 1: Load file
    EEG.filename=[filename, '.Epochs.set'];
    EEG.filepath= fullfile(projectinfo.eeglabdata_storage, '3 - Epoched');
    EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);
elseif idx==2
    EEG.filename=[filename, '.flipped.set'];
    EEG.filepath= fullfile(projectinfo.eeglabdata_storage, '8 - Flipped'); 
    EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath);
end
% remove stimuli which are not the first in every trial so I can apply the
% same analysis scripts to both conditions
theseevents = [{'A00'}, {'A01'}, {'A02'}, {'A10'}, {'A11'}, {'A12'}, {'S00'}, {'S01'}, {'S02'}, ... 
{'S10'}, {'S11'}, {'S12'}]; 
selectwhich = cell2mat(arrayfun(@(x)EEG.epoch(x).event(1), 1:length(EEG.epoch), 'UniformOutput', 0));
if ~isequal(length(EEG.epoch), length(selectwhich))
    error('epoch size and trial event length not the same'); 
end 

EEG = pop_selectevent(EEG, 'event', selectwhich, 'deleteevents', 'on');
pop_saveset(EEG, EEG.filename, EEG.filepath); 

% check whether the number of trials before cleaning corresponds to the
% number of trials in the experiment

% % get stimulus command file 'saloglo_input' for the stimulation computer
% 
% load(fullfile(projectinfo.behav_storage, 'saloglo_input.mat'));
% 
% % we ran the randomisation for participant 11 on participant 26 due to a
% % human failure
% saloglo_input(26,:)=saloglo_input(11,:);
% 
% % 2: Remove testtrials as well as the first 15 trials which constitute
% % the training phase of the experiment
% 
% % participant number
% ipart=sscanf(filename, 'saloglo_part%d');
% 
% % % need to remove testtrials as well as trials 1-15
% % inputcodes={saloglo_input{ipart,iblock}.stim.trialans};
% % inputcodes_spec=saloglo_input{ipart,iblock};
% disp('Generating input matrix...');
% 
% % produce inputmatrix containing blocknumbers, trialnumbers, modalities, laterality,
% % trialtype and tasktype for all trials in the inputmatrix
% nblock=size(saloglo_input,2);
% trialnames=[];
% saloglo_grandinputstack=[];
% for iblock=3:nblock
%     all_trialnames={saloglo_input{ipart,iblock}.stim.trialname};
%     saloglo_inputstack=[];
%     for ntrial=1:length(all_trialnames)
%         % trialtype
%         curr_ttyp=saloglo_input{ipart,iblock}.stim(ntrial).trialname;
%         % block modality
%         curr_blockmod={saloglo_input{ipart,iblock}.blockmod};
%         % blocktype (0 or 1)
%         curr_blocktype={saloglo_input{ipart,iblock}.blocktype};
%         % block laterality
%         curr_laterality={saloglo_input{ipart,iblock}.laterality};
%         % block task task (count or attend)
%         curr_task={saloglo_input{ipart,iblock}.task};
%         % trialname
%         curr_ttyp={curr_ttyp};
%         % trialnames=[trialnames, curr_tn];
%         trialnumber=ntrial;
%         
%         salogloinputinfo=[curr_blockmod; curr_laterality; {iblock}; curr_blocktype; {trialnumber}; curr_ttyp; ...
%             curr_task];
%         saloglo_inputstack=[saloglo_inputstack,salogloinputinfo];
%     end
%     % remove first 15 trials from inputmatrix
%     saloglo_inputstack=saloglo_inputstack(:,16:size(saloglo_inputstack,2));
%     saloglo_grandinputstack=[saloglo_grandinputstack, saloglo_inputstack];
% end
% 
% % list all removed trials with blocknumber and trialnumber in the EEG
% if isequal(idx,2)
%     % cell array of all trialnumbers in a block in the EEG recording
%     alleeg=cell(1, length(EEG.epoch));
%     for idx=1:length(EEG.epoch)
%         ceeg= EEG.epoch(idx).eventcodes{1};
%         ceeg=ceeg([3,5],2);
%         ceeg=strjoin(cellfun(@(x)num2str(x), ceeg, 'UniformOutput', 0));
%         ceeg=['bnum/tnum: ', ceeg];
%         alleeg{idx} = ceeg;
%     end
%     
%     % cell array of all input trials in the actual input file
%     allinputs=cell(1, length(saloglo_grandinputstack));
%     for jdx=1:length(saloglo_grandinputstack)
%         trinp=saloglo_grandinputstack;
%         cinp=trinp([3,5],jdx);
%         cinp=strjoin(cellfun(@(x)num2str(x), cinp, 'UniformOutput', 0));
%         cinp=['bnum/tnum: ', cinp];
%         allinputs{jdx}=cinp;
%     end
%     
%     % removed trials
%     remtrials=setdiff(allinputs, alleeg);
%     EEG.rejepoch=remtrials;
%     
%     %compare veridical input with events in the EEG .set file
% elseif isequal(idx,1)
%     disp('Comparing input matrix and EEG recording ...');
%     tok=repmat({'0'}, 1, size(saloglo_inputstack,2));
%     for i=1:size(saloglo_inputstack,2)
%         
%         %current input from inputmatrix
%         curr_input=saloglo_grandinputstack(:, i);
%         curr_input=curr_input(1:6);
%         
%         %current EEG trial
%         curr_EEG={EEG.epoch(i).eventcodes{1}{1:6,2}}';
%         
%         % compare current input and EEG trial
%         if~isequal(curr_input, curr_EEG)
%             fprintf(['Input and EEG do not match.\n', ...
%                 'Current trial in inputmatrix:\n %s\t%s\t%d\t%d\t%d\t%s\t\n'], curr_input{:});
%             fprintf('Current EEG trial: \n%s\t%s\t%d\t%d\t%d\t%s\t', curr_EEG{:});
%             tok(i)={'1'};s
%             error('EEG/Input mismatch');
%         end
%     end
%     disp('Input and EEG match. Finalised trialcheck.');
%     
% end

end
