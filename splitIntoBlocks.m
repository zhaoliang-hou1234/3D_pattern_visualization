function blocks = splitIntoBlocks(volume, blockSize)
    % volume: 3D图像堆栈 (x, y, z)
    % blockSize: [x_size, y_size, z_size] 或单个数值（各向同性）
    
    if numel(blockSize) == 1
        blockSize = [blockSize, blockSize, blockSize];
    end
    
    [h, w, d] = size(volume);
    
    % 计算每个维度的块数
    numBlocksX = ceil(w / blockSize(1));
    numBlocksY = ceil(h / blockSize(2));
    numBlocksZ = ceil(d / blockSize(3));
    
    blocks = cell(numBlocksY, numBlocksX, numBlocksZ);
    
    for z = 1:numBlocksZ
        z_start = (z-1) * blockSize(3) + 1;
        z_end = min(z * blockSize(3), d);
        
        for y = 1:numBlocksY
            y_start = (y-1) * blockSize(2) + 1;
            y_end = min(y * blockSize(2), h);
            
            for x = 1:numBlocksX
                x_start = (x-1) * blockSize(1) + 1;
                x_end = min(x * blockSize(1), w);
                
                % 提取区块
                block = volume(y_start:y_end, x_start:x_end, z_start:z_end);
                blocks{y, x, z} = block;
            end
        end
    end
end