
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Fri Nov 13 21:44:12 2020

@author: mn473
"""


#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Wed Nov 11 20:40:57 2020

@author: mn473
"""
import sys
sys.path.insert(0, '/home/mn473/rds/hpc-work/Python/')
import os
import subprocess
from mmodal_tempgen import tempgen
from mmodal_tempgen_cross import tempgen_cross
import itertools

"""
** submittoserver_py ** subnits temporal generalisation analysis to server 
funcname  ~ string:   py file name to be submitted
filename  ~ string:   function to be run
eegfile   ~ string:   eeg file name 
trainmod  ~ string:   sensory modality to perform training on 
testmod   ~ string:   sensory modality to perform testing on 
ttype     ~ string:   trialtype
devtypes  ~ string:   deviant type 

"""
def submittoserver_py(funcname, filename, traincond, testcond, traintype, testtype, fname): 
     
    # define a bunch of directives that let SLURM know how many cores we want, what's the maximum time limit etc. 
    directives = """#SBATCH -A BEKINSCHTEIN-SL3-CPU\n#SBATCH -p skylake-himem\n#SBATCH -n 1\n#SBATCH -t 03:00:00\n"""
    
    # clear all modules and then load the Matlab module
    modules = """module purge\nmodule load rhel7/default-peta4 \n"""
    
    # We'll set separate outputs (that SLURM creates) for each subject. Note that I'm using relative paths here, in general you'd probably want to use absolute paths; now the location of 'outputs' and 'errors' depends on where this script is run from
    for folder in ['outputs', 'errors']:
        if not os.path.exists(folder) : 
            os.mkdir(folder)
        
    # define the Python call
    py_call = "python -c \"import {}; {}.{}('{}', '{}', '{}', '{}', '{}')\"".format(filename, filename, funcname, traincond, testcond, traintype, testtype, fname)

    
   # import pdb; pdb.set_trace()
    # Set output and error files output = "outputs/{}".format(whichcontrast)
    error = "errors/error_{}".format(fname)
    output = "outputs/output_{}".format(fname)
    
    #import pdb; pdb.set_trace()
    # create bash script
    for symb in [".", "/"]: 
        job_name = filename.replace(symb, "_")
    submission_filename = "submission_for_{}.sh".format(job_name)

   # import pdb; pdb.set_trace()
   # import pdb; pdb.set_trace()
    with open(submission_filename, 'w') as file:
        file.write("#!/bin/bash\n");
        file.write(directives);
        file.write(modules)
        file.write(py_call)
 
    # Submit a job for this subject
    command = "sbatch -J {} -o {} -e {} {}".format(job_name, output, error, submission_filename)
    subprocess.run(command.split(), stdout=subprocess.PIPE)
    
  #  import pdb; pdb.set_trace()
    
    # Remove the submission file
    if os.path.exists(submission_filename) : os.remove(submission_filename)

"""
** mkrand** makes a randomisation so that for comparisons between contrasts 
4 trials are sampled without repetition from each participant 
so that there are 60 trials in each fold separately for standard trials and
deviant trials in the training and testing condition 

*** input 
nruns ~ int: number of runs 

*** output 
randomisations ~ np array: randomisation for trial selection s

"""
def mkrand(nruns): 
    randomisations = list()
    for _ in range(4): 
        randomisation = getrand(nruns)
        randomisations.append(randomisation)
    return(randomisations)

"""
** getrand** makes a randomisation so that for comparisons between contrasts 
4 trials are sampled without repetition from each participant in 17 runs 
so that there are 60 trials in each fold 

*** input 
nruns ~ int: number of runs 

*** output 
outrand ~ np array: randomisation for trial selection 

"""
def getrand(nruns):
    import random
    import numpy as np
    
    #nruns = 50
    # nparts = 15
    outrand = list()
    tnum = 68 # min trials in condition  
    avgthis = 4 # number of trials to be averaged
    for _ in range(nruns): # 15 is the number of participants 
        # selects from four trials for each participant, creating 60 data points 
        randomisation = [x for x in range(tnum)]
        
        random.shuffle(randomisation)
       # import pdb; pdb.set_trace()
        thisoutrand = np.array(randomisation).reshape(int(tnum/avgthis), avgthis)
        
        outrand.append(thisoutrand)
        
    outrand = np.array(outrand)
    
    #import pdb; pdb.set_trace()
    return(outrand)

"""
** mkfilename ** makes a filename for stats output 

*** input
devtype ~ string: trialtype (either "LD" or "GD")
traincond ~ string: training condition ("VV", "MM" etc)
testcond ~ string: testing condition ("MM", "AA" etc)
thisrun ~ double: number of run


*** output 
filename ~ string: filename 

"""
def mkfilename(foldername, devtype, traincond, testcond, thisrun): 
    if isinstance(devtype, list): 
        devtype = devtype[0] + '_' + devtype[1]
        
    filename  = '_'.join(['tlgres_', devtype, traincond, testcond, str(thisrun)])
        
    return(filename)


nruns = 50

# trainconds = ["AV", "AM"]
# testconds = ["VV", "MM"]
# for traincond, testcond in zip (trainconds, testconds): 
#     randomisations = mkrand(nruns)
#     for thisrun in range(0,nruns): 
#         filename = mkfilename("LD_GD", traincond, testcond, thisrun)
        
#         if not os.path.isfile(filename): 
#             tempgen(traincond, testcond, ["LD", "GD"], randomisations, thisrun, filename)
 #         #submittoserver_py("tempgen", "mmodal_tempgen_betweensubj", traincond, testcond, ["LD", "GD"], randomisations, thisrun)
           
def run_mmodal_tempgen(unimodal): 
    if unimodal: 
        condlist = ['AA', 'VV', 'MM']
    else: 
        condlist = ['AV', 'VA', 'MV', 'VM', 'MA', 'AM'] # ["AA", "MM", "MM", "VV", "AA", "VV", "AA", "VV", "MM", "all"] 
    
    conds = [p for p in itertools.product(condlist, repeat = 2)]
    conds.reverse()
    
    if unimodal:
        allmod = 'allunimod'
    else: 
        allmod = 'allcrossmod'
    
    conds.append((allmod, allmod))
    
    folder = 'mmodal_tempgen_stats'
    
    for ttype in [["LD", "LD"], ["GD", "GD"], ["LD", "GD"], ["GD", "LD"]]: #[["LD/LS", "GD/LS"], ["GD/LS", "LD/LS"]]:
        for thiscond in conds: 
            for thisrun in range(0, nruns): 
                filename = mkfilename(folder, ttype, thiscond[0], thiscond[1], thisrun)
               # import pdb; pdb.set_trace()
                if not os.path.isfile(os.path.join(folder, filename)): 
                  # tempgen(thiscond[0], thiscond[1], ttype[0], ttype[1], filename)
                   submittoserver_py("tempgen", "mmodal_tempgen", thiscond[0], thiscond[1], ttype[0], ttype[1], filename)



for c in [False, True]: 
    run_mmodal_tempgen(c)