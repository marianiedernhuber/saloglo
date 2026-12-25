#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Fri Nov 13 21:38:20 2020

@author: mn473
"""


#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Wed Nov 11 21:02:50 2020

@author: mn473
"""


#import random 
import numpy as np 
import random, math
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import LogisticRegression

import mne
from mne.decoding import (GeneralizingEstimator, 
                          cross_val_multiscore)
import sys
#import pickle

sys.path.insert(0,'/rds/user/mn473/hpc-work/Python')
import os, mmodal_paths as mp
import pickle
# =============================================================================
# ** prepare  ** selects and merges data from target condition  
# 
# ** input
# subj_epochs ~ mne.epochs.EpochsFIF: MNE epochs
# sensmod ~ string: target sensory modality  ("AA", "AM" etc) 
# ttype ~ string: LD or GD (local or global)

# ** output 
# X ~ np array : selected data 
# y ~ np array: event labels 
# =============================================================================
def prepare(subjepoch, sensmod, ttype, stdid, devid, istrainmod):
    
    # get epochs from sensory modality     
    if istrainmod: 
        addthis = '/TRM'
    else: 
        addthis = '/TEM'
    
    
   # import pdb; pdb.set_trace()
    condepoch = subjepoch[sensmod +'/'+ ttype]
    condepoch_dev = mne.epochs.combine_event_ids(condepoch, 
                                                 list(condepoch[sensmod +'/'+ ttype].event_id.keys()), 
                                                 {sensmod +'/'+ ttype + addthis: devid})   
    if ttype == 'LD': 
        condepoch = subjepoch[sensmod[1]*2 +'/'+ ttype[0]+'S'] 
    else: 
        condepoch = subjepoch[sensmod +'/'+ ttype[0]+'S'] 
    condepoch_std = mne.epochs.combine_event_ids(condepoch, 
                                                 list(condepoch[sensmod[1]*2 +'/'+ ttype[0]+'S'].event_id.keys()), 
                                                 {sensmod[1]*2 +'/'+ ttype[0]+'S' + addthis: stdid})    
    
    condepoch = mne.concatenate_epochs([condepoch_dev, condepoch_std])

  #  import pdb; pdb.set_trace()
    return(condepoch)


# =============================================================================
# ** getepochs  ** selects data for the train and test conditions 
# 
# ** input
# eegfile ~ MNE epoch file: eeg file 
# sensmod ~ string: sensory modality ('AA', 'AM')
# devtype ~ string: LD or GD (local or global)
# istrainmod ~ boolean: is true if the train condition is run 

# ** output 
# condepoch ~ MNE epoch : selected data 

# =============================================================================

def getepochs(eegfile, sensmod, devtype, istrainmod, GDlat, nrands): 
  
    if istrainmod: 
        devid = 100 
        stdid = 200
    else: 
        devid = 300
        stdid = 400

    stackforavgs = list()
    
        
    if GDlat == 'Right': GSlat = 'Left'
    if GDlat == 'Left': GSlat = 'Right'
    
    if devtype == 'GD': 
        Dlat = GDlat 
        Slat = GSlat
    if devtype == 'LD': 
        if GDlat == 'Right': 
           Dlat = 'Left'
           Slat = 'Right'
        elif GDlat == 'Left': 
            Dlat = 'Right'
            Slat = 'Left'
    
    eegfile = eegfile[devtype + '/' + Dlat , devtype[0] + 'S' + '/' + Slat] 
    
    # equalise trial numbers 
    selectepoch = prepare(eegfile, sensmod, devtype, stdid, devid, istrainmod)
    
    conds = [devtype, devtype[0]+"S"]
    ids =  [devid, stdid]

    for thiscond,evtid in zip(conds, ids): 

        selectepoch_thiscond = selectepoch[thiscond]            
        for _ in range(nrands): 
            # randomly select 5 epochs from set 
            subset_epoch = selectepoch_thiscond[random.sample(range(len(selectepoch_thiscond)), 5)]
            
          #  
            # average epochs
            epochdata = np.mean(subset_epoch.get_data(), axis = 0)
     
            epochdata = epochdata.reshape(1, epochdata.shape[0], epochdata.shape[1])
            
            avg_epoch = mne.EpochsArray(epochdata, 
                                        info= selectepoch_thiscond.info, 
                                        events=selectepoch_thiscond[0].events,
                                        event_id = selectepoch_thiscond[0].event_id)
        
            # append the average to the stack 
            stackforavgs.append(avg_epoch)
    
    #
    condepoch = mne.concatenate_epochs(stackforavgs)
    
    return(condepoch)

# =============================================================================
# ** selectdata  ** selects data for the train and test conditions across all participants  
# 
# ** input
# sensmod ~ string: sensory modality ('AA', 'AM')
# devtype ~ string: LD or GD (local or global)
# istrainmod ~ boolean: is true if the train condition is run 

# ** output 
# condepoch ~ MNE epoch : selected data 

# =============================================================================


def selectdata(sensmod, devtype, istrainmod, gdlat, nrands): 
    
    parts = os.listdir(mp.prepdata_mne)

    part_selected = [p for p in parts if '_' + sensmod in p]
    
    gdlats = math.ceil(len(part_selected)/2) * ['Right'] +  math.floor(len(part_selected)/2) * ['Left']
    random.shuffle(gdlats)
  #  import pdb; pdb.set_trace()
    condepochs = list()

    for dt in devtype: 
        selecteddata = list()
        for part, gdlat in zip(part_selected, gdlats): 
            
           # import pdb; pdb.set_trace()
            eegfile = mne.read_epochs(os.path.join(mp.prepdata_mne, part)).crop(tmin = 0.6, tmax = 1.296)
            
           # import pdb; pdb.set_trace()
            # equalise trial numbers 
            #thisselectepoch = prepare(eegfile, sensmod, devtype, stdid, devid)
          #  import pdb; pdb.set_trace()
            selectepoch = getepochs(eegfile, sensmod, dt, istrainmod, gdlat, nrands)
    
            # randepoch = list()
            # for randidx, thisrandepoch in enumerate([thisselectepoch[devtype], thisselectepoch[devtype[0] + 'S']]): 
            #     randomisation = randomisations[randidx]
            #     selecttrials_idx = randomisation[run, partidx, ]
            #     randepoch.append(thisrandepoch[selecttrials_idx])
            
            # selectepoch = mne.concatenate_epochs(randepoch)
            
            selecteddata.append(selectepoch)
        
        condepoch = mne.concatenate_epochs(selecteddata)
        condepochs.append(condepoch)
    
       
    return(condepochs)

"""
** tempgen ** 
performs machine learning across time 

** input 
eegfile ~ string:  eeg filename 
trainmod ~ string: sensory modality for training 
testmod ~ string: sensory modality for testing 
ttype ~ string:  trialtype 
devtype ~ string: deviant type 
"""
def tempgen_cross(trainmod, testmod, ttype, fname): 
            
    print('Make Generalising Estimator...')
    clf = make_pipeline(StandardScaler(), LogisticRegression(solver='lbfgs', max_iter = 1000))
    time_gen = GeneralizingEstimator(clf, 
                                     scoring='roc_auc', 
                                     n_jobs=1,
                                     verbose=True)
    
    if trainmod == testmod: 
      
       if trainmod == 'all':
           condepoch_stack = list()
           for thismod in ["AA", "MM", "VV"]:
              cepoch = selectdata(thismod, ttype, True, 10)
              condepoch_stack.append(cepoch)
          
           condepoch = mne.concatenate_epochs(condepoch_stack)
       elif trainmod == 'allcrossmod':
           condepoch_stack = list()
           for thismod in ['AA', 'MM', 'VV', 'AV', 'VA', 'MV', 'VM', 'MA', 'AM']:
              cepoch = selectdata(thismod, ttype, True, 10)
              condepoch_stack.append(cepoch)
          
           condepoch = mne.concatenate_epochs(condepoch_stack)
       else: 
           
           #import pdb; pdb.set_trace()
           gdlat = random.choice(['Left', 'Right'])
           condepoch = selectdata(trainmod, ttype, True, gdlat, 30)
       #
       scores = cross_val_multiscore(time_gen, 
                                     X=condepoch.get_data(), 
                                     y=condepoch.events[:,2] == 200, 
                                     cv=5, 
                                     n_jobs=1) 

 
    else: 
               
        print('Get conditions...')    
        gdlat = random.choice(['Left', 'Right'])
        traincond = selectdata(trainmod, ttype, True, gdlat, 30)
        testcond  = selectdata(testmod, ttype, False, gdlat, 30)
        
        print('Equalise events...')
        condepoch = mne.concatenate_epochs([traincond, testcond])
        mne.Epochs.equalize_event_counts(condepoch, condepoch.event_id)
        
      #  import pdb; pdb.set_trace()
        
        # Fit classifiers 
        print('Fit classifiers on test modality...')
        trainepoch = condepoch[trainmod + '/'+ttype[0] + 'D/TRM', trainmod[1]*2 + '/'+ttype[0] + 'S/TRM']
        time_gen.fit(X=trainepoch.get_data(),
                     y=trainepoch.events[:,2] == 200)
        
        
        print ('Get generalisation scores...')
        testepoch = condepoch[testmod + '/'+ttype[0] + 'D/TEM', testmod[1]*2 + '/'+ttype[0] + 'S/TEM']
        scores = time_gen.score(X=testepoch.get_data(),
                                # TRUE and FALSE for cond 1 and 2 
                                y=testepoch.events[:,2] == 400)
    
    # Save stats results
    # store in figures folder 
    print ('Save stats...')
    folder = 'mmodal_tempgen_stats'
    filename = os.path.join(folder, fname)

    if not os.path.isdir(folder): os.mkdir(folder)
    
    # store scores in stats folder 
    with open(filename, 'wb') as f:
        pickle.dump(scores, f)
        
        
        
"""
** tempgen ** 
performs machine learning across time 

** input 
eegfile ~ string:  eeg filename 
trainmod ~ string: sensory modality for training 
testmod ~ string: sensory modality for testing 
ttype ~ string:  trialtype 
devtype ~ string: deviant type 
"""
def tempgen(trainmod, testmod, ttype, fname): 
            
    print('Make Generalising Estimator...')
    clf = make_pipeline(StandardScaler(), LogisticRegression(solver='lbfgs', max_iter = 1000))
    time_gen = GeneralizingEstimator(clf, 
                                     scoring='roc_auc', 
                                     n_jobs=1,
                                     verbose=True)
   # import pdb; pdb.set_trace()
    if trainmod == testmod: 
      
       if trainmod == 'all':
           condepoch_stack = list()
           for thismod in ["AA", "MM", "VV"]:
              cepoch = selectdata(thismod, ttype, True, 10)
              condepoch_stack.append(cepoch)
          
           condepoch = mne.concatenate_epochs(condepoch_stack)
       elif trainmod == 'allcrossmod':
           condepoch_stack = list()
           for thismod in ['AA', 'MM', 'VV', 'AV', 'VA', 'MV', 'VM', 'MA', 'AM']:
              cepoch = selectdata(thismod, ttype, True, 10)
              condepoch_stack.append(cepoch)
          
           condepoch = mne.concatenate_epochs(condepoch_stack)
       else: 
           
           gdlat = random.choice(['Left', 'Right'])
           condepoch = selectdata(trainmod, ttype, True, gdlat, 30)
       #
       scores = cross_val_multiscore(time_gen, 
                                     X=condepoch.get_data(), 
                                     y=condepoch.events[:,2] == 200, 
                                     cv=5, 
                                     n_jobs=1) 

 
    else: 
               
        print('Get conditions...')    
        gdlat = random.choice(['Left', 'Right'])
        traincond = selectdata(trainmod, ttype, True, gdlat, 30)
        testcond  = selectdata(testmod, ttype, False, gdlat, 30)
        
        print('Equalise events...')
        condepoch = mne.concatenate_epochs([traincond, testcond])
        mne.Epochs.equalize_event_counts(condepoch, condepoch.event_id)
        
      #  import pdb; pdb.set_trace()
        
        # Fit classifiers 
        print('Fit classifiers on test modality...')
        trainepoch = condepoch[trainmod + '/'+ttype[0] + 'D/TRM', trainmod[1]*2 + '/'+ttype[0] + 'S/TRM']
        time_gen.fit(X=trainepoch.get_data(),
                     y=trainepoch.events[:,2] == 200)
        
        
        print ('Get generalisation scores...')
        testepoch = condepoch[testmod + '/'+ttype[0] + 'D/TEM', testmod[1]*2 + '/'+ttype[0] + 'S/TEM']
        scores = time_gen.score(X=testepoch.get_data(),
                                # TRUE and FALSE for cond 1 and 2 
                                y=testepoch.events[:,2] == 400)
    
    # Save stats results
    # store in figures folder 
    print ('Save stats...')
    folder = 'mmodal_tempgen_stats'
    filename = os.path.join(folder, fname)

    if not os.path.isdir(folder): os.mkdir(folder)

    # store scores in stats folder 
    with open(filename, 'wb') as f:
        pickle.dump(scores, f)
        

