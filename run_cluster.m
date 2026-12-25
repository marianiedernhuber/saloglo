
% perform cluster-based permutation test for saliency, only block type 0  
for tc = 2% 1:2
    for wmod = ["somatosensory", "auditory"]
        saloglo_group_rcp(['local_deviant_', num2str(tc)], wmod, 1);
    end
end