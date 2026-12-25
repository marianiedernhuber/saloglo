#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Wed Feb 12 14:24:11 2020

@author: mn473
"""
import os, pickle, numpy as np    
#import matplotlib.pyplot as plt

def convtimes(times):
    
    train, test = times
    
 #   import pdb; pdb.set_trace()
    
    outtimes = list(map(lambda x: x*4, [train[0], test[0]]))
    
    return(outtimes)
    
def findmaxauc(): 
    allsc = list()
    for part in os.listdir('saloglo_tempgen_stats'): 
        this = pickle.load(open(os.path.join('saloglo_tempgen_stats', part), 'rb'))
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

    #import pdb; pdb.set_trace()
    # get p values 
    pval = this.get('p_values')
    
    tval = this.get('t_values')
    
    # cluster t 
    
   # import pdb; pdb.set_trace()
    if len(tval) <= 175: 
        t_values = tval[pval]
    else: 
        t_values = tval
    
    # mean t-value
    tval_mean = np.round(np.mean(t_values), 3)
    
    # std deviation t-value
    tval_std = np.round(np.std(t_values), 3)
    
    # get crossvalidation scores 
    scores = this.get('scores')
    
   # import pdb; pdb.set_trace()
    # get only significant crossvalidation scores 
    pmask = pval < 0.05
  #  import pdb; pdb.set_trace()
    if pmask.any(): 
        if len(scores) == 30: 
            scores = np.mean(scores, axis = 0)
            
        sigscores = scores[pmask]
        
        # Mean and std dev scores in significant cluster 
        meanscore = np.round(np.mean(sigscores), 3)
        stddevscore = np.round(np.std(sigscores, dtype = np.float64), 3)
        
        # get peak
        maxsigscore = np.round(max(sigscores), 3) 
 
        # where is peak
        times = np.where(scores == max(sigscores))
        outtimes = convtimes(times)
        
     #   import pdb; pdb.set_trace()
        resp = ['(mean AUC = ' + str(round(meanscore, 2)) + 
                ' \u00B1 ' + 
                str(round(stddevscore, 2)) + ', ' + 
                'max. AUC = ' + 
                str(round(maxsigscore, 2)) + 
                ' at ' + str(outtimes[0]) + ' ms' + 
                ' training time and ' + 
                str(outtimes[1]) + ' ms'
                ' testing time, mean cluster t = ' +
                str(round(tval_mean, 2)) + 
                ' \u00B1 ' + 
                str(round(tval_std, 2)) + ', p < 0.05)' ]
        
       # import pdb; pdb.set_trace()
        with open(os.path.join(statfolder, thisperm + '.txt'), "w") as text_file:
            text_file.write(resp[0])
   # 'saloglo_tempgen_permutations' or ''t.endswith('saloglo_saliency_difftemp_permutations') or 
directories = [t for t in os.listdir() if t.endswith('saloglo_saliency_difftemp_permutations') or t.endswith('saloglo_tempgen_permutations')]
#minmax = findmaxauc()

for thisdir in directories: 
    for thisperm in os.listdir(thisdir):
        getstat(thisperm, thisdir)