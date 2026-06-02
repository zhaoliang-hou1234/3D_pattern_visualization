%% 3D体积热力图可视化（基于CSV数据）
function create3DVolumeHeatmapFromCSV(csvFilePath)
    % 读取CSV数据
    fprintf('读取CSV数据...\n');
    data = readtable(csvFilePath);
    
    % 提取坐标和体积信息
    blockY = data.BlockY;
    blockX = data.BlockX; 
    blockZ = data.BlockZ;
    centerX = data.CenterX;
    centerY = data.CenterY;
    centerZ = data.CenterZ;
    volumes = data.TargetVolume;
    
    % 创建3D散点热力图
    figure('Position', [100, 100, 1400, 800]);
    
    % 子图1: 3D散点热力图
    subplot(2, 3, 1);
    scatter3(centerX, centerY, centerZ, 50, volumes, 'filled');
    colorbar;
    xlabel('X坐标 (像素)');
    ylabel('Y坐标 (像素)');
    zlabel('Z坐标 (帧数)');
    title('3D体积热力图 - 散点图');
    grid on;
    rotate3d on;
    
    % 子图2: 体积大小的气泡图
    subplot(2, 3, 2);
    % 根据体积调整点的大小
    pointSizes = volumes / max(volumes) * 200 + 10;  % 标准化大小
    scatter3(centerX, centerY, centerZ, pointSizes, volumes, 'filled', 'MarkerEdgeColor', 'k');
    colorbar;
    xlabel('X坐标');
    ylabel('Y坐标');
    zlabel('Z坐标');
    title('3D气泡图 (大小=体积)');
    grid on;
    rotate3d on;
    
    % 子图3: 3D等高线图（需要插值）
    subplot(2, 3, 3);
    create3DContour(centerX, centerY, centerZ, volumes);
    title('3D等高线图');
    
    % 子图4: 体积分布直方图
    subplot(2, 3, 4);
    histogram(volumes, 50, 'FaceColor', 'blue', 'FaceAlpha', 0.7);
    xlabel('目标体积 (体素)');
    ylabel('区块数量');
    title('体积分布直方图');
    grid on;
    
    % 子图5: 空间投影热力图 (XY平面)
    subplot(2, 3, 5);
    createProjectionHeatmap(centerX, centerY, volumes, 'XY平面投影');
    
    % 子图6: 统计信息
    subplot(2, 3, 6);
    displayVolumeStats(volumes, centerX, centerY, centerZ);
    
    sgtitle('3D体积空间分布分析', 'FontSize', 16, 'FontWeight', 'bold');
end

%% 创建3D等高线图
function create3DContour(x, y, z, volumes)
    % 创建网格数据用于等高线
    try
        % 移除零体积点以获得更好的等高线效果
        validIdx = volumes > 0;
        if sum(validIdx) < 10
            error('有效数据点不足');
        end
        
        x_valid = x(validIdx);
        y_valid = y(validIdx);
        z_valid = z(validIdx);
        v_valid = volumes(validIdx);
        
        % 创建网格
        xi = linspace(min(x), max(x), 50);
        yi = linspace(min(y), max(y), 50);
        zi = linspace(min(z), max(z), 30);
        
        [X, Y, Z] = meshgrid(xi, yi, zi);
        
        % 3D插值
        F = scatteredInterpolant(x_valid, y_valid, z_valid, v_valid, 'natural');
        V = F(X, Y, Z);
        
        % 绘制等高面
        isovalue = mean(v_valid);  % 等值面数值
        p = patch(isosurface(X, Y, Z, V, isovalue));
        isonormals(X, Y, Z, V, p);
        p.FaceColor = 'red';
        p.EdgeColor = 'none';
        p.FaceAlpha = 0.3;
        
        camlight;
        lighting gouraud;
        
    catch ME
        % 如果3D等高线失败，显示2D版本
        fprintf('3D等高线创建失败，使用2D替代: %s\n', ME.message);
        scatter3(x, y, z, 30, volumes, 'filled');
    end
    
    xlabel('X坐标');
    ylabel('Y坐标');
    zlabel('Z坐标');
    colorbar;
    grid on;
    rotate3d on;
end

%% 创建投影热力图
function createProjectionHeatmap(x, y, volumes, titleText)
    % 创建2D网格
    xi = linspace(min(x), max(x), 100);
    yi = linspace(min(y), max(y), 100);
    [X, Y] = meshgrid(xi, yi);
    
    % 2D插值
    F = scatteredInterpolant(x, y, volumes, 'natural');
    Z = F(X, Y);
    
    % 绘制热力图
    imagesc(xi, yi, Z);
    axis image;
    colorbar;
    xlabel('X坐标');
    ylabel('Y坐标');
    title(titleText);
    
    % 添加等高线
    hold on;
    contour(X, Y, Z, 10, 'LineColor', 'black', 'LineWidth', 0.5);
    hold off;
end

%% 显示统计信息
function displayVolumeStats(volumes, x, y, z)
    axis off;
    
    stats_text = {
        sprintf('总区块数:'), sprintf('%d', length(volumes));
        sprintf('总目标体积:'), sprintf('%d 体素', sum(volumes));
        sprintf('平均体积:'), sprintf('%.1f 体素', mean(volumes));
        sprintf('最大体积:'), sprintf('%d 体素', max(volumes));
        sprintf('有目标区块:'), sprintf('%d (%.1f%%)', sum(volumes>0), 100*mean(volumes>0));
        sprintf('空间范围 X:'), sprintf('%.0f-%.0f', min(x), max(x));
        sprintf('空间范围 Y:'), sprintf('%.0f-%.0f', min(y), max(y));
        sprintf('空间范围 Z:'), sprintf('%.0f-%.0f', min(z), max(z));
    };
    
    text(0.05, 0.9, stats_text(:,1), 'FontSize', 10, 'FontWeight', 'bold', ...
        'VerticalAlignment', 'top');
    text(0.5, 0.9, stats_text(:,2), 'FontSize', 10, 'VerticalAlignment', 'top');
    title('体积统计摘要', 'FontSize', 12, 'FontWeight', 'bold');
end

%% 高级3D体积渲染（可选）
function createAdvanced3DVisualization(data)
    % 创建更高级的3D可视化
    figure('Position', [200, 200, 1200, 900]);
    
    % 提取数据
    volumes = data.TargetVolume;
    centerX = data.CenterX;
    centerY = data.CenterY;
    centerZ = data.CenterZ;
    
    % 方法1: 体积加权透明度
    subplot(2, 2, 1);
    alphaValues = volumes / max(volumes);  % 体积越大越不透明
    scatter3(centerX, centerY, centerZ, 80, volumes, 'filled', ...
        'MarkerFaceAlpha', 'flat', 'AlphaData', alphaValues);
    colorbar;
    xlabel('X坐标');
    ylabel('Y坐标');
    zlabel('Z坐标');
    title('透明度加权热力图');
    grid on;
    rotate3d on;
    
    % 方法2: 分层显示（按Z坐标分层）
    subplot(2, 2, 2);
    uniqueZ = unique(centerZ);
    colors = jet(length(uniqueZ));
    
    hold on;
    for i = 1:length(uniqueZ)
        zIdx = centerZ == uniqueZ(i);
        scatter3(centerX(zIdx), centerY(zIdx), centerZ(zIdx), 40, ...
            repmat(colors(i,:), sum(zIdx), 1), 'filled');
    end
    xlabel('X坐标');
    ylabel('Y坐标');
    zlabel('Z坐标');
    title('按Z坐标分层显示');
    grid on;
    rotate3d on;
    
    % 方法3: 体积密度图
    subplot(2, 2, 3);
    % 创建体积密度估计
    [density, xi, yi] = createVolumeDensity(centerX, centerY, volumes);
    imagesc(xi, yi, density);
    colorbar;
    xlabel('X坐标');
    ylabel('Y坐标');
    title('体积空间密度图');
    axis image;
    
    % 方法4: 交互式3D图
    subplot(2, 2, 4);
    h = scatter3(centerX, centerY, centerZ, 50, volumes, 'filled');
    colorbar;
    xlabel('X坐标');
    ylabel('Y坐标');
    zlabel('Z坐标');
    title('交互式3D热力图 (点击查看详情)');
    grid on;
    rotate3d on;
    
    % 添加交互功能
    set(h, 'ButtonDownFcn', @(src,evt) showPointInfo(src, evt, data));
    
    sgtitle('高级3D体积可视化', 'FontSize', 16, 'FontWeight', 'bold');
end

%% 创建体积密度图
function [density, xi, yi] = createVolumeDensity(x, y, volumes)
    % 创建2D网格
    xi = linspace(min(x), max(x), 100);
    yi = linspace(min(y), max(y), 100);
    [X, Y] = meshgrid(xi, yi);
    
    % 使用高斯核密度估计
    density = zeros(size(X));
    sigma = (max(x)-min(x)) / 50;  % 带宽
    
    for i = 1:length(x)
        % 高斯核函数
        gaussian = volumes(i) * exp(-((X - x(i)).^2 + (Y - y(i)).^2) / (2*sigma^2));
        density = density + gaussian;
    end
end

%% 交互功能：显示点信息
function showPointInfo(src, evt, data)
    point = evt.IntersectionPoint;
    distances = sqrt((data.CenterX - point(1)).^2 + ...
                    (data.CenterY - point(2)).^2 + ...
                    (data.CenterZ - point(3)).^2);
    
    [~, idx] = min(distances);
    
    fprintf('选中点信息:\n');
    fprintf('  区块索引: (%d,%d,%d)\n', data.BlockY(idx), data.BlockX(idx), data.BlockZ(idx));
    fprintf('  中心坐标: (%.0f,%.0f,%.0f)\n', data.CenterX(idx), data.CenterY(idx), data.CenterZ(idx));
    fprintf('  目标体积: %d 体素\n', data.TargetVolume(idx));
    fprintf('  目标数量: %d 个\n', data.ObjectCount(idx));
end

