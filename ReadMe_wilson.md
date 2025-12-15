 # build image

 docker build -t drivevla_wilson:v1.0 .

 # run image

 docker run --shm-size=16g --privileged -it --gpus all -v /home/wilsxue.adm/Bev/VLA/OpenDriveVLA:/workspace/VLA/OpenDriveVLA -v /home/Cnworkspace/nuscenes:/workspace/VLA/OpenDriveVLA/data/nuscenes --name drivevla drivevla_wilson:v1.2 

 # run inference
 bash scripts/eval_drivevla.sh checkpoints 3
 