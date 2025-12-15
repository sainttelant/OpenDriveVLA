# 使用完整 CUDA 开发环境
FROM nvidia/cuda:11.8.0-devel-ubuntu22.04

# 设置环境变量
ENV DEBIAN_FRONTEND=noninteractive \
    PATH="/opt/conda/bin:$PATH" \
    CUDA_HOME=/usr/local/cuda \
    CONDA_ENV=drivevla \
    LD_LIBRARY_PATH="/usr/local/cuda/lib64:/usr/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH}"

# 安装系统依赖
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    wget git build-essential libgl1 libgfortran5 g++-11 \
    cuda-toolkit-11-8 \
    ca-certificates curl vim && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# 配置高版本 GCC
RUN update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-11 90

# 安装 Miniconda
RUN wget https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh -O miniconda.sh && \
    bash miniconda.sh -b -p /opt/conda && \
    rm miniconda.sh

# 接受 Conda 服务条款
RUN conda tos accept --override-channels \
    --channel https://repo.anaconda.com/pkgs/main \
    --channel https://repo.anaconda.com/pkgs/r

# 创建 Python 3.10 环境
RUN conda create -n $CONDA_ENV python=3.10 -y && \
    echo "conda activate $CONDA_ENV" >> /root/.bashrc
ENV PATH="/opt/conda/envs/$CONDA_ENV/bin:$PATH"

# 安装兼容的 NumPy 版本（关键修复）
RUN pip install --upgrade pip && \
    pip install "numpy<2.0"  # 解决 NumPy 2.x 兼容性问题[6](@ref)

# 安装 PyTorch 和基础依赖
RUN pip install torch==2.1.2 torchvision torchaudio --index-url https://download.pytorch.org/whl/cu118

# 复制项目代码
COPY . /app
WORKDIR /app

# 修复 NVIDIA 驱动库软链接
RUN ln -sf /usr/lib/x86_64-linux-gnu/libnvidia-ml.so.525.105.17 /usr/lib/x86_64-linux-gnu/libnvidia-ml.so.1 && \
    ldconfig  # 刷新动态链接库[2](@ref)

# 安装 MMCV 全家桶
RUN cd third_party/mmcv_1_7_2 && \
    pip install -r requirements/optional.txt && \
    MMCV_WITH_OPS=1 pip install . && \
    cd ../..

# 安装 mmdet/mmseg/mmdet3d
RUN pip install mmdet==2.26.0 mmsegmentation==0.29.1 mmengine==0.9.0 && \
    cd third_party/mmdetection3d_1_0_0rc6 && \
    pip install scipy==1.10.1 scikit-image==0.19.3 fsspec motmetrics==1.4.0 casadi==3.6.0 && \
    pip install . && \
    cd ../..

# 验证安装（仅检查基本环境）
RUN python -c "import torch; print(f'PyTorch版本: {torch.__version__}')" && \
    nvcc --version

# 设置容器入口
ENTRYPOINT ["/bin/bash"]