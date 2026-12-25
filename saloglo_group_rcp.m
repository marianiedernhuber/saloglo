%% saloglo__group_rcp
% performs a random cluster permutation for the somatosensory-auditory
% local-global oddball paradigm in a group with a within-subjects contrast based on
% based on http://www.fieldtriptoolbox.org/tutorial/cluster_permutation_timelock

% the random cluster permutation will save a struct with the output of the
% random clustering (i.e., p-values, t-values etc.) to a struct stored in
% the current working folder and it will output a figure stored in a folder

%%% input 
% thiscond ~ char: trialtype (global_deviant_1 , etc )
% wmod ~ char: sensory modality (auditory, somatosensory)
function saloglo_group_rcp(thiscond, wmod, isblock0)

dbstop if error;

% load paths
addpath(genpath('/rds/project/tb419/rds-tb419-bekinschtein/Maria/Programming/Matlab_misc/Matlab_scripts'));
allproj_dir;
addpath(genpath(fullfile(cdir.saloglo,'saloglo_DataAnalysis' , 'saloglo_misc')));
saloglo_loadpaths;

% make directory for plots and p-and t-values
projectinfo.plotdir = fullfile(cd, 'saloglo_group_randomclusterpermutation_plots');
projectinfo.ptvaldir = fullfile(cd, 'saloglo_group_randomclusterpermutation_ptvalues');
dirs = [{projectinfo.plotdir}, {projectinfo.ptvaldir}];
for directory = dirs
    if ~isfolder(char(directory))
        mkdir(char(directory))
    end
end
if ischar(isblock0)
    isblock0 = logical(isblock0(:)'-'0');
    ttail = -1; % directed hypothesis such that deviant is more negative than standard
else
    ttail = 0; 
end

% add fieldtrip to path
addpath(fullfile(cdir.packages, 'eeglab'));
eeglab;
addpath(fullfile(cdir.packages, 'fieldtrip'));
ft_defaults; 

% choose timewindow for clustering
lat =  make_latencies(thiscond, wmod, isblock0);

% perform clustering
stat = saloglo_group_comperp(projectinfo, ...
    thiscond, ...
    wmod, ...
    lat, ...
    isblock0, ...
    'ttesttail', 0);

% save .mat output of random clustering
if isblock0
    sfname= strrep(['stat_devvsstd_', char(wmod), '_', char(stat.condlist),'_0.mat'], ' ', '_');
else
    sfname= strrep(['stat_devvsstd_', char(wmod), '_', char(stat.condlist),'.mat'], ' ', '_');
end
stat_filename = fullfile(projectinfo.ptvaldir, sfname);
save(stat_filename, 'stat', '-v7.3');

% plots clusters
saloglo_group_plotclusters(projectinfo, stat, 0);

end

%% make_latencies
% makes struct with latencies for local and global effect
% you can choose whether you want to divide up the local effect into two
% parts (early negativity and late positivity)

% all timewindows are in ms, referring to the onset of the 5th stimulus in a trial

%%% input
% cond ~ cell : trialtype (e.g., {'local_deviant_2'}
% hastwocomponents ~ boolean: true if the local effect is divided up in an
% early negativity and a late positivity

%%% output
% saloglo_latencies ~ struct: has fields with the timewindows for each the
% local and the global effect
function saloglo_latencies = make_latencies(cond, wmod, isblock0)

if isblock0
    if strcmp(wmod, 'somatosensory')
        saloglo_latencies = {[100, 180]};
    else 
        saloglo_latencies = {[100, 150]};
    end 
else
    
    if contains(cond, 'local')
        if strcmp(wmod, 'somatosensory')
            % timewindow for local effect
            saloglo_latencies = {[50 150]};
        else
            % timewindow for two components
            saloglo_latencies={[50 250]};
        end
    end
end

if contains(cond, 'global')
    % timewindow for global effect in ms
    saloglo_latencies = {[250 700]};
    
end

end

%% saloglo_group_comperp

%%% input
% projectinfo ~ struct: specific project directories
% cdir ~ struct: all directories for projects and toolboxes etc
% cond ~ char: condition (e.g., 'global_deviant_1')
% wmod ~ string: sensory modality
% latency ~ double array: time window for clustering in s
% varargin defines alpha, number of randomisations and whether to do a
% one-sided or two-sided t-test
% ztrans ~ boolean: 1 to perform temporal z-transformations

%%% output
% stat ~ struct: contains results of random cluster permutation (sum t, p
% and latency at which difference was maximal)

function stat = saloglo_group_comperp(projectinfo, cond, wmod, latency, isblock0, varargin)

param = finputcheck(varargin, {
    'alpha' , 'real' , [], 0.05; ...
    'numrand', 'integer', [], 3000; ...
    'ttesttail', 'integer', [-1 0 1], 0; ...
    });

timeshift = 0.6; %seconds

% make a list of participants
participants = dir(fullfile(projectinfo.preprocesseddata_storage, '*.set'));
participants = {participants.name};

% initialise cell matrix to store EEG data
% in conddata, every line contains data for one participant
% the first cell in a line is the deviant-std difference for the
% somatosensory condition and the second cell is the deviant-standard
% difference for the auditory condition
tldata = cell(length(participants), 2);

%% load and prepare individual subject datasets
for cpart_idx = 1:length(participants)
    
    current_participant = participants(cpart_idx);
    
    % load current participant
    disp(['Load participant ', char(current_participant)]);
    EEG = pop_loadset('filename', char(current_participant), ...
        'filepath', projectinfo.preprocesseddata_storage);
    
    % sort channels
    disp('Sort channels...');
    EEG = sortchan(EEG);
    
    % reference to average
    disp('Rereference to average...');
    EEG = rereference(EEG,1); %rereferenced to average
    EEG.icachansind = 1:EEG.nbchan;
    
    % baseline correction
    disp('Baseline-correction to 100ms before onset of 5th stimulus');
    bcwin = [-100 0];
    bcwin = bcwin+(timeshift*1000);
    EEG = pop_rmbase(EEG,bcwin);
    
    % rename channel locations
    chanlocs = EEG.chanlocs;
    
    % get a EEG dataset pair of deviants and standards
    disp(['Select datasets for ', char(cond)]);
    temp_conddata = getdatasets(projectinfo, EEG, wmod, cond, isblock0);
    
    % equalise trialnumbers in deviant and standard condition
    equalised_conddata = equalisetrialnumbers(temp_conddata);
    
    % convert eeglab sets to fieldtrip
    fieldtrip_data = cellfun(@(x)convertoft(x), equalised_conddata, 'UniformOutput', 0);
    
    % average fieldtrip data
    cfg = [];
    cfg.keeptrials = 'no'; % 'yes';
    cfg.feedback = 'textbar';
    fieldtrip_avg_data = cellfun(@(x)ft_timelockanalysis(cfg, x), fieldtrip_data, 'UniformOutput', 0);
    
    % store averaged fieldtrip data for current participant (first cell is
    % deviant, second cell is standard)
    tldata(cpart_idx, :) = fieldtrip_avg_data;
    
end

%% prepare configuration file for random clustering
cfg = [];
% use the Monte Carlo ('montecarlo') method to calculate the significance probability
cfg.method = 'montecarlo';
% use clustering
cfg.correctm = 'cluster';
% test statistic that will be evaluated under the permutation distribution
cfg.clusterstatistic = 'maxsum';
% set alpha level of the permutation test
% choose one-sided or two-sided test (1~onesided or 0~twosided (default = 0));
cfg.clustertail = param.ttesttail;
cfg.tail = cfg.clustertail;
if param.ttesttail == 0
    cfg.alpha = param.alpha/2;
else
    cfg.alpha = param.alpha;
end
% alpha level of the sample-specific test statistic that will be used for thresholding
cfg.clusteralpha = param.alpha;
% number of draws from the permutation distribution
cfg.numrandomization = param.numrand;

%% determine what sensors may form clusters
% (we've used
% the same electrode positions for all participants)
cfg_neighb.method    = 'distance';
cfg_neighb.neighbourdist = 4;
cfg.neighbours       = ft_prepare_neighbours(cfg_neighb,convertoft(temp_conddata{1,1}));
cfg.minnbchan = 2;               % minimum number of neighborhood channels that is required for a selected

%% group statistics: we will perform within-subject comparison of subject averages
% make grandaverage across participants
ttesttype = 'depsamplesT';
cfg_ga = [];
cfg_ga.keepindividual = 'yes';
cond1data = ft_timelockgrandaverage(cfg_ga, tldata{:,1});
cond2data = ft_timelockgrandaverage(cfg_ga, tldata{:,2});
cond1data.avg = squeeze(mean(cond1data.individual,1));
cond2data.avg = squeeze(mean(cond2data.individual,1));
diffcond = cond1data;
diffcond.cond1avg = cond1data.avg;
diffcond.cond2avg = cond2data.avg;
diffcond.avg = cond1data.avg - cond2data.avg;

% create a design matrix
design = zeros(2,2*size(tldata,1));
design(1,:) = [ones(1,size(tldata,1)) ones(1,size(tldata,1))+1];
design(2,:) = [1:size(tldata,1) 1:size(tldata,1)];
cfg.ivar     = 1;
cfg.uvar     = 2;
cfg.design = design;
cfg.statistic = ttesttype;
% time interval over which the experimental conditions must be compared (in seconds)
cfg.latency = latency{:}*0.001 + timeshift;
cfg.feedback = 'textbar';

% compare the data structures between conditions
% outputs the statistics results of the clustering
stat = ft_timelockstatistics(cfg, cond1data, cond2data);
stat.chanlocs = chanlocs;
stat.cfg = cfg;
stat.condlist = char(cond);
stat.diffcond = diffcond;
stat.timeshift = timeshift;
stat.statmode = 'group';
stat.subjinfo = 'deviant vs standard';
stat.latency = latency;
stat.tldata = tldata;
stat.sensmod = char(wmod);

end

%% converttrialtype
% convert full trialtype names to abbreviations, e.g., 'local_deviant_1',
% to 'locdev 1'

%%% input
% trialtype ~ char: full name of trialtype, e.g. 'global_deviant_2'
% tostd ~ boolean: convert a long **deviant** name to a short **standard** name
% ('local_deviant_1', to 'locstd')

%%% output
% newlabel ~ char: newlabel: abbreviation of trialtype, e.g., 'glodev2'

function newlabel = converttrialtype(trialtype, tostd)

if tostd
    newlabel = [trialtype(1:3), 'std'];
    
else
    newtype = strsplit(trialtype, '_');
    
    result = [cell(1, length(newtype)-1), newtype(length(newtype))];
    for ctype_idx = 1:length(newtype)-1
        ctype = newtype(ctype_idx);
        res = ctype{:}(1:3);
        result{ctype_idx} = res;
    end
    newlabel = strjoin(result, '');
end
if contains(newlabel , '3')
    newlabel = ['all', newlabel(1:length(newlabel)-1)];
end
newlabel = strrep(newlabel, ' ', '_'); 
end
%% equalisetrialnumbers
% equalises trialnumbers in two datasets

%%% input
% oldconddata ~ cellarray (of length 2): each cell contains an EEG dataset

%%% output
% conddata ~ cellarray (of length 2): cells contain an EEG dataset with
% equal trialnumbers

function newconddata = equalisetrialnumbers(oldconddata)

newconddata = oldconddata;

if newconddata{1}.trials > newconddata{2}.trials
    disp('Equalising trials');
    randtrials = randperm(newconddata{1}.trials);
    newconddata{1} = pop_select(newconddata{1},'trial',randtrials(1:newconddata{2}.trials));
elseif newconddata{2}.trials > newconddata{1}.trials
    disp('Equalising trials');
    randtrials = randperm(newconddata{2}.trials);
    newconddata{2} = pop_select(newconddata{2},'trial',randtrials(1:newconddata{1}.trials));
end

end

%% getdatasets

%%% input
% projectinfo ~ char: data organisation directories
% EEG ~ struct: EEG dataset
% wmod ~ string: sensory modality
% cond ~ char: defines which deviant vs standard
% ztrans ~ boolean: z-transform dataset?

%%% output
% temp_conddata ~ cell: deviant trials data EEG struct + standard trials
% data EEG struct

function temp_conddata = getdatasets(projectinfo, EEG, wmod, cond, isblock0)

% initialise storage for deviant vs standard EEG dataset combinations
temp_conddata = cell(1, 2);

% 1 gets standards, 0 gets deviants
condl = 0:1;
for devstdidx = 1:length(condl)
    
    % gets the deviant - standard differences
    % get indices for all trials for the deviant condition
    OUTEEG = saloglo_getdata(projectinfo, EEG, 'modality', char(wmod), 'trialtype', converttrialtype(char(cond), condl(devstdidx)));
    
    if isblock0
        OUTEEG = saloglo_getdata(projectinfo, EEG, 'modality', char(wmod), 'trialtype', converttrialtype(char(cond), condl(devstdidx)), 'blocktype', '0');
    end
    temp_conddata{devstdidx} = OUTEEG;
end

end

%% saloglo_somavsaudi_group_plotclusters
% plots ERPs

%%% inputs
% projectinfo ~ struct: data organisation paths
% stat ~ struct: stats from the cluster algorithm
% ztrans ~ boolean: z transform data or not

function saloglo_group_plotclusters(projectinfo, stat, ztrans, varargin)

colorlist = {
    'somatosensory local standard' [0.7500    0.7500    0]
    'somatosensory local_deviant_1'    [0         0    1.0000]
    'somatosensory local_deviant_2'     [0    0.5000         0]
    'somatosensory global standard'      [0    0.5000    0.5000]
    'somatosensory global_deviant_1'  [0.5000    0    0.5000]
    'somatosensory global_deviant_2'      [0    0.2500    0.7500]
    'auditory local standard'  [0.7500    0    0.7500]
    'auditory local_deviant_1'   [1.0000    0         0]
    'auditory local_deviant_2'    [0    0.7500    0.7500]
    'auditory global standard'   [0.5000    0.5000    0]
    'auditory global_deviant_1'    [0.2500    0.5000    0]
    'auditory global_deviant_2'    [0.2500    0.7500    0]
    };

% set(0,'DefaultFigureVisible','off'); % switches off that figures are displayed

thislegend = sprintf('%s %s', stat.sensmod, stat.condlist);
thislegend = {thislegend, regexprep(thislegend, 'deviant \d+', 'standard')};
param = finputcheck(varargin, {
    'legendstrings', 'cell', {}, thislegend; ...
    'legendposition', 'string', {}, 'NorthWest'; ...
    'ylim', 'real', [], [-5 5]; ...
    'title','string', {}, ' '; ...
    });


fontname = 'Helvetica';
fontsize = 20;
linewidth = 2;

%% plot significant clusters

% get positive clusters
posclustidx = [];
if isfield(stat,'posclusters') && ~isempty(stat.posclusters)
    for cidx = 1:length(stat.posclusters)
        if stat.posclusters(cidx).prob < stat.cfg.alpha && isempty(posclustidx) ...
                || (~isempty(posclustidx) && stat.posclusters(cidx).prob < stat.posclusters(posclustidx).prob)
            posclustidx = cidx;
        end
    end
end

% get negative clusters
negclustidx = [];
if isfield(stat,'negclusters') && ~isempty(stat.negclusters)
    for cidx = 1:length(stat.negclusters)
        if stat.negclusters(cidx).prob < stat.cfg.alpha && isempty(negclustidx) ...
                || (~isempty(negclustidx) && stat.negclusters(cidx).prob < stat.negclusters(negclustidx).prob)
            negclustidx = cidx;
        end
    end
end

% plot positive clusters
if stat.cfg.tail >= 0
    fprintf('Plotting positive clusters.\n');
    
    % figure fileanme
    if ztrans
        figfile = sprintf('%s-%s-%s-%s-pos', stat.sensmod, stat.subjinfo, stat.condlist, 'ztrans');
    else
        figfile = sprintf('%s-%s-%s-pos', stat.sensmod, stat.subjinfo, stat.condlist);
    end
    
    % figure title
    figure('Name',sprintf('%s %s: Positive Clusters',stat.subjinfo,stat.condlist),'Color','white','FileName',[figfile '.fig']);
    figpos = get(gcf,'Position');
    figpos(4) = figpos(3);
    set(gcf,'Position',figpos);
    
    curcolororder = get(gca,'ColorOrder');
    colororder = zeros(length(param.legendstrings),3);
    for str = 1:length(param.legendstrings)
        cidx = strcmp(param.legendstrings{str},colorlist(:,1));
        if sum(cidx) == 1
            colororder(str,:) = colorlist{cidx,2};
        else
            colororder(str,:) = curcolororder(str,:);
        end
    end
    
    clust_t = stat.diffcond.avg(:,find(min(abs(stat.diffcond.time-stat.cfg.latency(1))) == abs(stat.diffcond.time-stat.cfg.latency(1))):...
        find(min(abs(stat.diffcond.time-stat.cfg.latency(2))) == abs(stat.diffcond.time-stat.cfg.latency(2))));
    
    if ~isempty(posclustidx)
        clust_t(~(stat.posclusterslabelmat == posclustidx)) = 0;
    end
    [maxval,maxidx] = max(clust_t);
    [~,maxmaxidx] = max(maxval);
    maxchan = maxidx(maxmaxidx);
    maxtime = find(stat.time(maxmaxidx) == stat.diffcond.time);
    
    subplot(2,1,1);
    plotvals = stat.diffcond.avg(:,maxtime);
    
    if ~isempty(posclustidx)
        topoplot(plotvals,stat.chanlocs, 'maplimits', 'absmax', 'electrodes','off', 'emarker2',{maxchan,'o','green',14,1}, 'pmask',stat.posclusterslabelmat(:,maxmaxidx)==posclustidx);
    else
        topoplot(plotvals,stat.chanlocs, 'maplimits', 'absmax', 'electrodes','off', 'emarker2',{maxchan,'o','green',14,1},...
            'numcontour',0);
    end
    
    colorbar('FontName',fontname,'FontSize',fontsize);
    title(param.title,'FontName',fontname,'FontSize',fontsize);
    
    subplot(2,1,2);
    set(gca,'ColorOrder',cat(1,colororder,[0 0 0]));
    hold all;
    
    plot(stat.diffcond.time-stat.timeshift,...
        [stat.diffcond.cond1avg(maxchan,:); ...
        stat.diffcond.cond2avg(maxchan,:)]', ...
        'LineWidth',linewidth*1.5);
    
    ylim = get(gca,'YLim');
    ylim = ylim*2;
    ylim = param.ylim;
    set(gca,'YLim',ylim,'XLim',[stat.diffcond.time(1) stat.diffcond.time(end)]-stat.timeshift,'XTick',stat.diffcond.time(1)-stat.timeshift:0.2:stat.diffcond.time(end)-stat.timeshift,...
        'FontName',fontname,'FontSize',fontsize);
    [leg,labelhandles,outH,outM]= legend(param.legendstrings, 'Location',param.legendposition);
    
    line([stat.diffcond.time(1) stat.diffcond.time(end)]-stat.timeshift,[0 0],'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([-0.60 -0.60],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([-0.45 -0.45],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([-0.30 -0.30],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([-0.15 -0.15],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([    0     0],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([stat.diffcond.time(maxtime) stat.diffcond.time(maxtime)]-stat.timeshift,ylim,'LineWidth',linewidth,'LineStyle','--','Color','red');
    xlabel('Time relative to 5th tone (sec) ','FontName',fontname,'FontSize',fontsize);
    ylabel('Amplitude (uV)','FontName',fontname,'FontSize',fontsize);
    box off
    if ~isempty(posclustidx)
        clustwinidx = find(maxval);
        rectangle('Position',[stat.time(clustwinidx(1))-stat.timeshift ylim(1) ...
            stat.time(clustwinidx(end))-stat.time(clustwinidx(1)) ylim(2)-ylim(1)],'LineStyle','--','EdgeColor','black','LineWidth',linewidth);
        line([stat.time(clustwinidx(1)) stat.time(clustwinidx(end))]-stat.timeshift,[0 0],'Color','blue','LineWidth',8);
        title(sprintf('Cluster @ %.3f sec (t = %.2f, p = %.3f)', stat.diffcond.time(maxtime)-stat.timeshift,stat.posclusters(posclustidx).clusterstat,stat.posclusters(posclustidx).prob),...
            'FontName',fontname,'FontSize',fontsize);
    else
        title(sprintf('%.3f sec', stat.diffcond.time(maxtime)-stat.timeshift),'FontName',fontname,'FontSize',fontsize);
        
    end
    set(gcf,'Color','white');
    figfile=fullfile(projectinfo.plotdir, figfile);
    % saveas(gcf, figfile, 'epsc');
    saveas(gcf, figfile, 'png');
    
else
    fprintf('No significant positive clusters found.\n');
end

if stat.cfg.tail <= 0
    fprintf('Plotting negative clusters.\n');
    
    if ztrans
        figfile = sprintf('%s-%s-%s-%s-neg', stat.sensmod, stat.subjinfo, stat.condlist, 'ztrans');
    else
        figfile = sprintf('%s-%s-%s-neg',  stat.sensmod, stat.subjinfo, stat.condlist);
    end
    
    figure('Name',sprintf('%s %s: Negative Clusters',stat.subjinfo,stat.condlist),'Color','white','FileName',[figfile '.fig']);
    figpos = get(gcf,'Position');
    figpos(4) = figpos(3);
    set(gcf,'Position',figpos);
    
    curcolororder = get(gca,'ColorOrder');
    colororder = zeros(length(param.legendstrings),3);
    for str = 1:length(param.legendstrings)
        cidx = strcmp(param.legendstrings{str},colorlist(:,1));
        if sum(cidx) == 1
            colororder(str,:) = colorlist{cidx,2};
        else
            colororder(str,:) = curcolororder(str,:);
        end
    end
    
    set(gca,'ColorOrder',cat(1,colororder,[0 0 0]));
    hold all;
    
    clust_t = stat.diffcond.avg(:,find(min(abs(stat.diffcond.time-stat.cfg.latency(1))) == abs(stat.diffcond.time-stat.cfg.latency(1))):...
        find(min(abs(stat.diffcond.time-stat.cfg.latency(2))) == abs(stat.diffcond.time-stat.cfg.latency(2))));
    if ~isempty(negclustidx)
        clust_t(~(stat.negclusterslabelmat == negclustidx)) = 0;
    end
    [minval,minidx] = min(clust_t);
    [~,minminidx] = min(minval);
    minchan = minidx(minminidx);
    mintime = find(stat.time(minminidx) == stat.diffcond.time);
    
    subplot(2,1,1);
    plotvals = stat.diffcond.avg(:,mintime);
    %plot cluster with mask
    if ~isempty(negclustidx)
        topoplot(plotvals,stat.chanlocs, 'maplimits', 'absmax', 'electrodes','off', 'emarker2',{minchan,'o','green',14,1}, ...
            'pmask',stat.negclusterslabelmat(:,minminidx)==negclustidx);
    else
        topoplot(plotvals,stat.chanlocs, 'maplimits', 'absmax', 'electrodes','off', 'emarker2',{minchan,'o','green',14,1},...
            'numcontour',0);
    end
    
    colorbar('FontName',fontname,'FontSize',fontsize);
    title(param.title,'FontName',fontname,'FontSize',fontsize);
    
    subplot(2,1,2);
    set(gca,'ColorOrder',cat(1,colororder,[0 0 0]));
    hold all;
    
    plot(stat.diffcond.time-stat.timeshift,[stat.diffcond.cond1avg(minchan,:); stat.diffcond.cond2avg(minchan,:)]','LineWidth',linewidth*1.5);
    ylim = get(gca,'YLim');
    ylim = ylim*2;
    ylim = param.ylim;
    set(gca,'YLim',ylim,'XLim',[stat.diffcond.time(1) stat.diffcond.time(end)]-stat.timeshift,'XTick',stat.diffcond.time(1)-stat.timeshift:0.2:stat.diffcond.time(end)-stat.timeshift,...
        'FontName',fontname,'FontSize',fontsize);
    [leg,labelhandles,outH,outM]=legend(param.legendstrings,'Location',param.legendposition);
    line([stat.diffcond.time(1) stat.diffcond.time(end)]-stat.timeshift,[0 0],'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([-0.60 -0.60],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([-0.45 -0.45],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([-0.30 -0.30],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([-0.15 -0.15],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([    0     0],ylim,'LineWidth',linewidth,'Color','black','LineStyle',':');
    line([stat.diffcond.time(mintime) stat.diffcond.time(mintime)]-stat.timeshift,ylim,'LineWidth',linewidth,'LineStyle','--','Color','red');
    xlabel('Time relative to stimulus onset (sec) ','FontName',fontname,'FontSize',fontsize);
    ylabel('Amplitude (uV)','FontName',fontname,'FontSize',fontsize);
    box off
    if ~isempty(negclustidx)
        clustwinidx = find(minval);
        rectangle('Position',[stat.time(clustwinidx(1))-stat.timeshift ylim(1) ...
            stat.time(clustwinidx(end))-stat.time(clustwinidx(1)) ylim(2)-ylim(1)],'EdgeColor','black','LineStyle','--','LineWidth',linewidth);
        line([stat.time(clustwinidx(1)) stat.time(clustwinidx(end))]-stat.timeshift,[0 0],'Color','blue','LineWidth',8);
        title(sprintf('Cluster @ %.3f sec (t = %.2f, p = %.3f)', stat.diffcond.time(mintime)-stat.timeshift,stat.negclusters(negclustidx).clusterstat,stat.negclusters(negclustidx).prob),...
            'FontName',fontname,'FontSize',fontsize);
        
        % needed to extract for later plot in somatosensory auditory
        % local-global oddball
        
    else
        title(sprintf('%.3f sec', stat.diffcond.time(mintime)-stat.timeshift),'FontName',fontname,'FontSize',fontsize);
    end
    set(gcf,'Color','white');
    figfile=fullfile(projectinfo.plotdir, figfile);
    % saveas(gcf, figfile, 'epsc');
    saveas(gcf, figfile, 'png');
    
else
    fprintf('No significant negative clusters found.\n');
end

close all;
end