%% pp_inspectsignals
% manually delete bad channels 

%%% input
% projectinfo ~ struct: data organisation 
% filename ~ char: EEG filename 

function pp_inspectsignals(projectinfo, filename)

% load set
EEG.filename = [filename, '.BadChannels.set'];
EEG.filepath = fullfile(projectinfo.eeglabdata_storage, '4 - Bad channels detected'); 
EEG = pop_loadset('filename', EEG.filename, 'filepath', EEG.filepath); 

%     badChannels = zeros(1, 1:EEG.nbchan);
%     badChannels(EEG.badChan) = 1;
% Detect channels with almost 0 variance
% chandata = reshape(EEG.data,EEG.nbchan,EEG.pnts*EEG.trials); %Get chan x tpts..
% zeroChannels = find(var(chandata,0,2) < 0.5); %Remove zero channels from spec..
% if ~isempty(zeroChannels)
%     disp('Zero activity channels were detected: Loading results');
%     fprintf('--> Channel %d \n',zeroChannels);
% end
%electrodes = setdiff(1:EEG.nbchan, zeroChannels);

%[~, indelec, ~, ~] = priv_rejchan(EEG,'elec',electrodes ,'threshold',[-3 3],'norm','on','measure','spec' ,'freqrange',[1 100]);

% electrodes = setdiff(electrodes, EEG.badChan);


% 2: Review signals
colors = cell(1, EEG.nbchan);
if or(~isfield(EEG, 'rejchan'), isempty(EEG.rejchan))
    EEGrejchan={};
else
    EEGrejchan={EEG.rejchan.labels}; % labels of rejected channels
end

EEGlocs= {EEG.chanlocs.labels}; % labels of all EEG channels
for channelidx = 1 : EEG.nbchan
    if ismember(EEGlocs(channelidx), EEGrejchan)
        colors{channelidx} = 'r'; % marks interpolated channels as red
    else
        colors{channelidx} = 'k'; % leaves others blue
    end
end

%colors = colors(end:-1:1);

assignin('base', 'EEG', EEG);
evalin('base','BadChanDetectionComplete=0;');
%evalin('base','BadChannels=[];');

tmpcom = [ ...
    %'BadChannels = TMPREJELEC;' ...
    'BadChanDetectionComplete=1;' ...
    ] ;


eegplot(EEG.data(1:EEG.nbchan,:,:), 'srate', EEG.srate,...
    'title', 'Scroll component activities -- eegplot()', ...
    'limits', [EEG.xmin EEG.xmax]*1000, 'color', colors, ...
    'winlength', 10, ...
    'dispchans', EEG.nbchan, ...
    'eloc_file', EEG.chanlocs, 'command', tmpcom, ...
    'butlabel','Done');

%Wait until the user has finished reviewing.
reviewFinished=0;
while ~reviewFinished
    reviewFinished=evalin('base','BadChanDetectionComplete');
    %BadChannels =evalin('base','BadChannels');
    pause(0.01);
    
end

wrongInput = 1;
while wrongInput
    additionalbadchannels = input('Mark additional bad channels (E-)? (eg: [1, 2, 3]) ');
    additionalbadchannels = arrayfun(@(x)['E', num2str(x)], additionalbadchannels, 'UniformOutput', 0);
    if ~ismember(false, ismember(additionalbadchannels, {EEG.chanlocs.labels}))
        wrongInput = 0;
    end
end

badchanidx=cellfun(@(x)ismember(x, additionalbadchannels), {EEG.chanlocs.labels}, 'UniformOutput', false);
badchanidx=cell2mat(badchanidx);
[~, additionalbadchannels]=find(badchanidx==1);


EEG.rejchan = [EEG.rejchan EEG.chanlocs(additionalbadchannels)];
for c = 1:length(EEG.rejchan)
    EEG.rejchan(c).badchan = 0;
end


EEG=pop_select(EEG, 'nochannel', {EEG.rejchan.labels}); 

% Save file
if ~isdir(EEG.filepath)
    mkdir(EEG.filepath)
end

pop_saveset(EEG,'filename', EEG.filename, 'filepath', EEG.filepath);

end