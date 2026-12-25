#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Thu Jan 16 13:43:50 2020

@author: mn473
"""

#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Thu Jan 16 13:43:50 2020

@author: mn473
"""
    
import sys
import pickle
import random
import numpy as np
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import LogisticRegression
sys.path.insert(0,'/rds/user/mn473/hpc-work/Python')
import mne, os, saloglo_paths as sp
from mne.decoding import (GeneralizingEstimator, 
                          cross_val_multiscore, LinearModel)
# =============================================================================
# ** prepare  ** selects and merges data from target condition  
# 
# ** input
# subj_epochs ~ mne.epochs.EpochsFIF: MNE epochs
# sensmod ~ string: target sensory modality  
# ttype ~ string: local or global 
# devtype ~ string: trialtype (1 2 or combined)

# ** output 
# X ~ np array : selected data 
# y ~ np array: event labels 
# =============================================================================
def prepare(subj_epochs, sensmod, ttype, devtype, stdid, devid):
    
    # get epochs from sensory modality 
    condepoch = subj_epochs[sensmod]
    
    # combine event ids 
    condepoch = mne.epochs.combine_event_ids(condepoch, 
                                             list(condepoch[ttype + 'std'].event_id.keys()), 
                                             {ttype + 'std': stdid})
    if devtype == 'comb': 
        cond = condepoch[ttype + 'dev1' , ttype + 'dev2']
    else: 
        cond = condepoch[ttype + 'dev' + devtype] 
        

    condepoch = mne.epochs.combine_event_ids(condepoch, 
                                             list(cond.event_id.keys()), 
                                             {ttype + 'dev': devid})
    
  #  import pdb; pdb.set_trace()
        
    # equalise event counts 
    condepoch = condepoch[ttype + 'dev', ttype + 'std']
    mne.Epochs.equalize_event_counts(condepoch, list(condepoch.event_id.keys()))

    return(condepoch)

def selectdata(sensmod, ttype, devtype, istrainmod, nrand): 
      
    if istrainmod: 
        devid = 1 
        stdid = 2
    else: 
        devid = 3
        stdid = 4
        
    parts = os.listdir(sp.prepdata_mne)

    selecteddata = list()
    
    for eegfile in parts: 
        
        # load eeg file 
        subj_epochs = mne.read_epochs(os.path.join(sp.prepdata_mne, eegfile)).crop(tmin = 0.6, tmax = 1.296)
    
        condepoch = prepare(subj_epochs, sensmod, ttype, devtype, stdid, devid)
        
        selectepoch = bootstrap_epochs(condepoch, sensmod, ttype, devtype, nrand)
        
        selecteddata.append(selectepoch)
    
    condepoch = mne.concatenate_epochs(selecteddata)

 #   import pdb; pdb.set_trace()
    #get data and event names 
   # X = condepoch.get_data()
  #  y = condepoch.events[:, 2] 
    
    return(condepoch)

def bootstrap_epochs(condepoch, sensmod, ttype, devtype, nrand): 
    
    stackforavgs = list()
   # import pdb; pdb.set_trace()
    for thistype in [ttype + 'dev', ttype + 'std']: 
        selectepoch_thiscond = condepoch[thistype]          
        for _ in range(nrand): 
            # randomly select 5 epochs from set 
            subset_epoch = selectepoch_thiscond[random.sample(range(len(selectepoch_thiscond)), 5)]
            
          #  import pdb; pdb.set_trace()
            # average epochs
            epochdata = np.mean(subset_epoch.get_data(), axis = 0)
         
            epochdata = epochdata.reshape(1, epochdata.shape[0], epochdata.shape[1])
            
            avg_epoch = mne.EpochsArray(epochdata, 
                                        info= selectepoch_thiscond.info, 
                                        events=selectepoch_thiscond[0].events,
                                        event_id = selectepoch_thiscond[0].event_id)
        
            # append the average to the stack 
            stackforavgs.append(avg_epoch)
            
   # import pdb; pdb.set_trace()
    condepoch = mne.concatenate_epochs(stackforavgs)
    
    return(condepoch)
# =============================================================================
# ** tempgen ** 
# runs a temporal generalisation analysis 

# ** input
# sensmod ~ string: target sensory modality  
# ttype ~ string: local or global 
# devtype ~ string: trialtype (1 2 or combined)
# =============================================================================
def tempgen(trainmod, testmod, ttype, devtype, fname): 

    # define the Temporal generalization object
    clf = make_pipeline(StandardScaler(),
                        LinearModel(LogisticRegression(solver='lbfgs', 
                                                       max_iter = 1000)))
    
    #import pdb; pdb.set_trace()    
    time_gen = GeneralizingEstimator(clf, 
                                     n_jobs=1, 
                                     scoring='roc_auc',
                                     verbose=True)
    
    # number of randomisations 
    nrand = 18 
    modtypes = ["auditory", "somatosensory"]
    # extract data for temporal generalisation  
    if trainmod == testmod: 
        if trainmod == 'all':
           condepoch_stack = list()
           for thismod in modtypes:
              cepoch = selectdata(thismod, ttype, devtype, 1, int(nrand/len(modtypes)))
              condepoch_stack.append(cepoch)
          # import pdb; pdb.set_trace()
           condepoch = mne.concatenate_epochs(condepoch_stack)
        else: 
           condepoch = selectdata(trainmod, 
                                  ttype, 
                                  devtype, 
                                  1, 
                                  nrand)
        
        # get data and event names 
        scores = cross_val_multiscore(time_gen, 
                                      X = condepoch.get_data(), 
                                      y = condepoch.events[:, 2], 
                                      cv=5, n_jobs=1)
    
    else: 
        traincond = selectdata(trainmod, 
                               ttype, 
                               devtype, 
                               1)
        
        testcond = selectdata(testmod, 
                              ttype, 
                              devtype, 
                              0)
        
       # import pdb; pdb.set_trace()
        
        # Fit classifiers 
        print('Fit classifiers on test modality...')
        time_gen.fit(X=traincond.get_data(),
                     y=traincond.events[:,2] == 2)
        
        
        print ('Get generalisation scores...')
        scores = time_gen.score(X=testcond.get_data(),
                                # TRUE and FALSE for cond 1 and 2 
                                y=testcond.events[:,2] == 4)
    
    # Save stats results
    # store in figures folder 
    print ('Save stats...')
    folder = 'saloglo_tempgen_stats'
    filename = os.path.join(folder, fname)

    if not os.path.isdir(folder): os.mkdir(folder)
    
    # store scores in stats folder 
    with open(filename, 'wb') as f:
        pickle.dump(scores, f)
    
    
