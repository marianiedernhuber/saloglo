#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Wed Feb 12 14:24:11 2020

@author: mn473
"""
import os, pickle, numpy as np    
import matplotlib.pyplot as plt

def makefigtitle(figname):
    
    sensmod = figname.split('_')[-1]
      
    cond = figname.split('_')[-2]
    
    replacements = list([['glo', 'global '], 
                        ['loc', 'local '], 
                        ['dev', 'deviant ']])
    
    for repl in replacements: cond = cond.replace(repl[0], repl[-1])
    
    part = figname.split('_')[-3].replace('part', 'participant ')
    
    analysis = figname.split('_')[0].upper() + ':'

    
    figtitle = ' '.join([analysis, 
                         sensmod, 
                         cond, 'vs standard in', 
                         part])
    
    import pdb; pdb.set_trace()
    return(figtitle)

def convtimes(times):
    
    train, test = times
    
    outtimes = list(map(lambda x: x*4, [train[0], test[0]]))
    
    return(outtimes)
    
def findmaxauc(): 
    allsc = list()
    for part in os.listdir('mmodal_tempgen_stats'): 
        this = pickle.load(open(os.path.join('mmodal_tempgen_stats', part), 'rb'))
        scores = this.get('scores')
        allsc.append(scores)
        
    minmax = [np.min(allsc), np.max(allsc)]
    
    return(minmax)
        
def getstat(thisperm, thisdir): 
        
    # Save stats results
    # store in figures folder 
    statfolder = thisdir + '_statsumm'
    if not os.path.isdir(statfolder): os.mkdir(statfolder)
    
    # get scores
    this = pickle.load(open(os.path.join(thisdir, thisperm), 'rb'))

    # get p-svalues 
    pval = this.get('p_values')
    
    # get t-valuess
    tval = np.mean(this.get('t_values'), axis = 0)
    tval_std = np.std(this.get('t_values'))
    # get crossvalidation scores 
    scores = this.get('scores')
    
 #   import pdb; pdb.set_trace()
    # get only significant crossvalidation scores 
    pmask = pval < 0.05
    if pmask.any(): 
        sigscores = scores[pmask]
        
        # Mean and std dev scores in significant cluster 
        meanscore = np.mean(sigscores)
        stddev = np.std(sigscores, dtype = np.float64)
        
        # get peak
        maxsigscore = max(sigscores)
        
        # where is peak
        times = np.where(scores == maxsigscore)
        outtimes = convtimes(times)
    
        resp = ['(mean AUC = ' + str(round(meanscore, 3)) + 
                ' \u00B1 ' + 
                str(round(stddev, 3)) + ', ' + 
                'max. AUC = ' + 
                str(round(maxsigscore, 3)) + 
                ' at ' + str(outtimes[0]) + ' ms' + 
                ' training time and ' + 
                str(outtimes[1]) + ' ms'
                ' testing time, mean cluster t = ' +
                str(round(tval, 3)) + 
                ' \u00B1 ' + 
                str(tval_std) + ', p < 0.05' ]
        
        #import pdb; pdb.set_trace()
        with open(os.path.join(statfolder, thisperm + '.txt'), "w") as text_file:
            text_file.write(resp[0])
    
directories = [t for t in os.listdir() if t.endswith('mmodal_tempgen_permutations')]
#minmax = findmaxauc()

for thisdir in directories: 
    for thisperm in os.listdir(thisdir):
        getstat(thisperm, thisdir)