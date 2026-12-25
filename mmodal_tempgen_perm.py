#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Wed Feb 19 10:31:11 2020
** mmodal_tempgen_permutationtes ** 
performs cluster-based permutation test on AUC-ROC scores 

@author: mn473
"""


"""Performs stats across subjects of decoding scores fitted within subjects"""

import sys
sys.path.insert(0, '/home/mn473/rds/hpc-work/Python/')

import numpy as np, os
from mne.stats import (spatio_temporal_cluster_1samp_test, ttest_1samp_no_p)
import pickle, itertools
import seaborn as sns
import matplotlib.pyplot as plt 
import mmodal_paths as mp

def _stat_fun(x, sigma=0, method='relative'):
    """Aux. function of stats"""
    t_values = ttest_1samp_no_p(x, sigma=sigma, method=method)
    t_values[np.isnan(t_values)] = 0
    return t_values

def permutationtest(X, connectivity=None, n_jobs=-1):
    """Cluster statistics to control for multiple comparisons.
    Parameters
    ----------
    X : array, shape (n_samples, n_space, n_times)
        The data, chance is assumed to be 0.
    connectivity : None | array, shape (n_space, n_times)
        The connectivity matrix to apply cluster correction. If None uses
        neighboring cells of X.
    n_jobs : int
        The number of parallel processors.
    """
    X = np.array(X)
    X = X[:, :, None] if X.ndim == 2 else X
    T_obs_, clusters, p_values, H0 = spatio_temporal_cluster_1samp_test(
        X, out_type='mask', stat_fun=_stat_fun, n_permutations=2**12,
        n_jobs=n_jobs, connectivity=connectivity)
    p_values_ = np.ones_like(X[0]).T
    for cluster, pval in zip(clusters, p_values):
        p_values_[cluster.T] = pval

    return np.squeeze(p_values_).T, T_obs_


"""

** decoding_perm ** performs a cluster-based permutation test on AUC-ROC scores from temporal decoding 
and outputs figures and statistics 

*** input 
contrast ~ string: 'mmodal_tempgen_withinmod' for decoding within a condition and ...crossmod for between conditions
sensmod ~ string: sensory modality e.g. 'VV'
cond ~ string: deviant type e.g. 'LD' or 'GD'
"""

def decoding_perm(trainmod, testmod, devtype): 

    sns.set_color_codes()
    
    folder = 'mmodal_tempgen_stats'


    scores = getscores(folder, trainmod, testmod, devtype)
  #  import pdb; pdb.set_trace()
    diffscores = np.array(scores) -0.5
        
    p_values, t_values = permutationtest(diffscores)
    p_sig = p_values < 0.05
    t_sig = t_values[p_sig]
    # if p_sig is not None:

    times = np.arange(0, 0.7, 0.004)
    scores = np.mean(scores, axis=0)

    # absmax = max(np.max(scores) - 0.5, 0.5 - np.min(scores))
    # vmax = 0.5 + absmax
    # vmin = 0.5 - absmax

    fig, t_ax = plt.subplots(1, 1)

    #greymap = cmap_map(lambda x: 0.75 * x + 0.5 , matplotlib.cm.cividis)
    greymap  = sns.diverging_palette(145, 300, as_cmap = True)
    im1 = t_ax.imshow(scores, vmin=0.4, vmax=0.7,
                     cmap= greymap, origin='lower',
                     extent=[min(times), max(times), min(times), max(times)])
    
    newscores = np.ma.masked_where(np.invert(p_sig), scores)
    im2 = t_ax.imshow(newscores, vmin=0.4, vmax=0.7,
                     cmap='RdBu_r', origin='lower',
                     extent=[min(times), max(times), min(times), max(times)])
    t_ax.axhline(0., color='.1', lw=0.7)
    t_ax.axvline(0., color='.1', lw=0.7)
    t_ax.xaxis.set_ticks_position('bottom')
    t_ax.set_xlabel('Testing Time (s)')
    t_ax.set_ylabel('Training Time (s)')
    
   # import pdb; pdb.set_trace()
  #  figtitle = makefigtitle(devtype, [trainmod, testmod])
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  
   # t_ax.set_title(figtitle, pad = 20, loc = "center")
    t_ax.plot(np.array([min(times), max(times)]),
              np.array([min(times), max(times)]),
              color='.1', ls='--', lw=0.7)
    
    plt.colorbar(im2, ax=t_ax, label = 'AUC') 
    plt.colorbar(im1, ax=t_ax) #, pad= 0.5, shrink=1, aspect=30, format='%.2f')
    # cbar.set_label(auclabel)
    
    plt.tight_layout()

    figfolder = 'mmodal_tempgen_figures'
    if not os.path.isdir(figfolder): os.mkdir(figfolder)
    
    
    figfile = '_'.join([trainmod, testmod, devtype]) 

    # save figure
    plt.savefig(os.path.join(figfolder, figfile + '.pdf'), format = 'pdf')
    
    # Save stats results
    out = dict(scores=scores, p_values=p_values, t_values=t_sig)
 
    permfolder = '_'.join(['mmodal_tempgen_permutations'])
    if not os.path.isdir(permfolder): os.mkdir(permfolder)
    
    fname = '_'.join(['perm', trainmod, testmod, devtype])
    fname = os.path.join(permfolder, fname)
    with open(fname, 'wb') as f:
        pickle.dump(out, f)


"""
** getscores ** gets scores for each participants and averages across folds


*** input 
folder ~ character: subject data storage 
sensmod ~ character: sensory modality e.g. 'AA'
devtype ~ character: deviant type e.g. 'GD'
contrast ~ character: condition e.g. 'betweenmod'

*** output
scores ~ np array: scores from decoding
"""


def getscores(folder, trainmod, testmod, devtype): 
    

    scores = list()        
   
    subj_files = [subj for subj in os.listdir(folder) if '__' + devtype + '_' + trainmod + '_' + testmod in subj]
   
  #  import pdb; pdb.set_trace()
    
    for subj_file in subj_files:
        score = pickle.load(open(os.path.join(folder, subj_file), 'rb'))  
        # average for 5 folds of crossvalidation per person 
        if len(score.shape) > 2: 
         #   import pdb; pdb.set_trace()
            score = np.mean(score, axis = 0)
            
        scores.append(score)

        scores = [sc for sc in scores if not np.isnan(sc[0][0])]
    
   # import pdb; pdb.set_trace()

    if len(scores) < 7:
        print('%s: not enough subjects' % ' '.join([trainmod, testmod, devtype]))
        

    return(scores)


"""
**extendabbrev ** extends abbreviations of condition labels 


*** input 
abbrevlabel ~ character: abbreviation 

*** output
outabbrevlabel ~ character: long name 
"""

def extendabbrev(abbrevlabel): 
    
    if len(''.join(set(abbrevlabel))) == 1: 
        outabbrevlabel = ''.join(set(abbrevlabel))
    else: 
        outabbrevlabel = abbrevlabel[0] + '-' + abbrevlabel[1]
    
    abbrevs = ['A', 'M', 'V']
    longvers = ['auditory', 'somatosensory', 'visual']
    for abbrev, longver in zip(abbrevs, longvers): 
    
        outabbrevlabel = outabbrevlabel.replace(abbrev, longver)
        
    return(outabbrevlabel)


"""
**makefigtitle** makes figure title


*** input 
cond ~ character: deviant type e.g. "LD"
sensmod ~ character: sensory modality e.g. 'AA'

*** output
figtitle ~ character: figure title 
"""

def makefigtitle(cond, sensmod): 
    
    # if crossmodal condition, combine conditions
    if isinstance(sensmod, tuple) or isinstance(sensmod, list): 
        sensmod = list(sensmod)
        ttlmods = list(map(lambda x: extendabbrev(x), sensmod))
        ttlmod = ' to '.join(ttlmods)
    else: 
        ttlmod = extendabbrev(sensmod)
        
    if isinstance(cond, tuple) or isinstance(cond, list): 
       if cond == ('LD', 'GD') or cond == ['LD', 'GD']: 
          ftconds = 'Local to global deviation'
       elif cond == ['GD', 'LD'] or cond == ['LD', 'GD']: 
          ftconds = 'Global to local deviation'
    else: 
       if cond == 'LD': 
          ftconds = 'Local deviation'
       elif cond == 'GD': 
          ftconds = 'Global deviation'
       elif cond == 'LD_GD':
          ftconds = 'Local to global deviation'
            
    figtitle = ftconds + '\n' + ttlmod 
    figtitle = figtitle.replace(' ()', '')
   # import pdb; pdb.set_trace()
    return(figtitle)


"""
performs a cluster-based permutation test on AUC-ROC scores resulting from a temporal generalisation analysis

"""

def run_mmodal_tempgen_perm(isunimodal): 
    
    if isunimodal: 
        condlist = [ "MM", "VV", "AA"]
        devtypes = ['LD_LD', 'GD_GD']
    else: 
        condlist = ['AV', 'VA', 'MV', 'VM', 'MA', 'AM'] # ["AA", "MM", "MM", "VV", "AA", "VV", "AA", "VV", "MM", "all"] 
        conds = [p for p in itertools.product(condlist, repeat = 2)]
        devtypes = ['GD_LD', 'LD_GD', 'LD_LD', 'GD_GD']
        
        for thiscond in ['allcrossmod', 'allunimod']: 
            conds.append((thiscond, thiscond))
        
        for thiscond in conds: 
            for devtype in devtypes: 
                decoding_perm(thiscond[0], thiscond[1],  devtype)
            

for isunimodal in [True, False]: 
    run_mmodal_tempgen_perm(isunimodal)