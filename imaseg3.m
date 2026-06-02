function heatest()
    % 让用户选择CSV文件
    [file, path] = uigetfile('*.csv', '选择包含体积数据的CSV文件');
    
    if isequal(file, 0)
        fprintf('用户取消了文件选择\n');
        return;
    end
    
    csvFilePath = fullfile(path, file);
    fprintf('选择的文件: %s\n', csvFilePath);
    
    % 检查文件是否存在
    if ~exist(csvFilePath, 'file')
        fprintf('CSV文件不存在: %s\n', csvFilePath);
        return;
    end
    
    % 读取CSV数据
    fprintf('读取CSV数据...\n');
    try
        data = readtable(csvFilePath);
    catch ME
        fprintf('读取CSV文件失败: %s\n', ME.message);
        return;
    end
    
    % 检查必要的列是否存在
    requiredColumns = {'BlockY', 'BlockX', 'BlockZ', 'CenterX', 'CenterY', 'CenterZ', 'TargetVolume'};
    missingColumns = setdiff(requiredColumns, data.Properties.VariableNames);
    
    if ~isempty(missingColumns)
        fprintf('CSV文件中缺少必要的列: %s\n', strjoin(missingColumns, ', '));
        fprintf('可用的列: %s\n', strjoin(data.Properties.VariableNames, ', '));
        return;
    end
    
    % 提取坐标和体积信息
    centerX = data.CenterX;
    centerY = data.CenterY;
    centerZ = data.CenterZ;
    volumes = data.TargetVolume;
    
%     % 创建第一个图形：3D等值面图
%     figure('Position', [100, 100, 1200, 500]);
%     
%     % 子图1: 3D等值面图
%     subplot(1, 2, 1);
%     create3DIsosurfacePlot(centerX, centerY, centerZ, volumes);
%     
%     % 子图2: 3D切片等值线图
%     subplot(1, 2, 2);
%     create3DSliceContour(centerX, centerY, centerZ, volumes);
%     
%     sgtitle(sprintf('3D体积等值线分析 - %s', file), 'FontSize', 16, 'FontWeight', 'bold');
%     
%     fprintf('3D等值线图创建完成！\n');
end

%% 创建3D等值面图
function create3DIsosurfacePlot(x, y, z, volumes)
    % 移除零体积点以获得更好的等值面效果
    validIdx = volumes > 0;
    if sum(validIdx) < 10
        fprintf('有效数据点不足，无法创建3D等值面图\n');
        % 移除散点图，只显示文字
        text(0.5, 0.5, 0.5, '数据点不足', 'HorizontalAlignment', 'center', 'FontSize', 12);
        title('3D等值面图 (数据点不足)');
        xlabel('X坐标'); ylabel('Y坐标'); zlabel('Z坐标');
        return;
    end
    
    x_valid = x(validIdx);
    y_valid = y(validIdx);
    z_valid = z(validIdx);
    v_valid = volumes(validIdx);
    
    try
        % 创建3D网格
        xi = linspace(min(x), max(x), 40);
        yi = linspace(min(y), max(y), 40);
        zi = linspace(min(z), max(z), 25);
        [X, Y, Z] = meshgrid(xi, yi, zi);
        
        % 3D插值
        F = scatteredInterpolant(x_valid, y_valid, z_valid, v_valid, 'natural');
        V = F(X, Y, Z);
        
        % 设置等值面水平（基于数据分布）
        maxVol = max(v_valid);
        if maxVol > 0
            % 自动计算等值面水平
            isovalues = [0.2, 0.4, 0.6, 0.8] * maxVol;
        else
            isovalues = [];
        end
        
        hold on;
        
        if ~isempty(isovalues)
            % 绘制多个等值面
            colors = jet(length(isovalues));
            for i = 1:length(isovalues)
                p = patch(isosurface(X, Y, Z, V, isovalues(i)));
                isonormals(X, Y, Z, V, p);
                p.FaceColor = colors(i,:);
                p.EdgeColor = 'none';
                p.FaceAlpha = 0.5 - (i-1)*0.1;  % 外层更透明
                
                % 添加等值面标签
                [faces, verts] = isosurface(X, Y, Z, V, isovalues(i));
                if ~isempty(verts)
                    center = mean(verts);
                    text(center(1), center(2), center(3), sprintf('%.0f', isovalues(i)), ...
                        'FontSize', 10, 'FontWeight', 'bold', 'Color', 'black', ...
                        'BackgroundColor', 'white');
                end
            end
        end
        
        % 移除所有数据点显示
        
        % 添加光源和照明
        camlight('headlight');
        lighting gouraud;
        material dull;
        
        colorbar;
        xlabel('X坐标 (像素)');
        ylabel('Y坐标 (像素)');
        zlabel('Z坐标 (帧数)');
        title('3D等值面图');
        grid on;
        rotate3d on;
        
        % 添加图例
        if ~isempty(isovalues)
            legendStrings = arrayfun(@(v) sprintf('体积≥%.0f', v), isovalues, 'UniformOutput', false);
            legend(legendStrings, 'Location', 'northeast');
        end
        
    catch ME
        fprintf('3D等值面图创建失败: %s\n', ME.message);
        % 回退到文字提示
        text(0.5, 0.5, 0.5, '等值面创建失败', 'HorizontalAlignment', 'center', 'FontSize', 12);
        title('3D等值面图 (创建失败)');
        xlabel('X坐标'); ylabel('Y坐标'); zlabel('Z坐标');
    end
end

%% 创建3D切片等值线图
function create3DSliceContour(x, y, z, volumes)
    % 移除零体积点
    validIdx = volumes > 0;
    if sum(validIdx) < 10
        % 移除散点图，只显示文字
        text(0.5, 0.5, 0.5, '数据点不足', 'HorizontalAlignment', 'center', 'FontSize', 12);
        title('3D切片等值线图 (数据不足)');
        xlabel('X坐标'); ylabel('Y坐标'); zlabel('Z坐标');
        return;
    end
    
    x_valid = x(validIdx);
    y_valid = y(validIdx);
    z_valid = z(validIdx);
    v_valid = volumes(validIdx);
    
    try
        % 创建3D网格（更精细的网格）
        xi = linspace(min(x), max(x), 50);
        yi = linspace(min(y), max(y), 50);
        zi = linspace(min(z), max(z), 30);
        [X, Y, Z] = meshgrid(xi, yi, zi);
        
        % 3D插值
        F = scatteredInterpolant(x_valid, y_valid, z_valid, v_valid, 'linear');
        V = F(X, Y, Z);
        
        % 设置切片位置
        sx = linspace(min(x), max(x), 4);  % X方向4个切片
        sy = linspace(min(y), max(y), 4);  % Y方向4个切片
        sz = linspace(min(z), max(z), 3);  % Z方向3个切片
        
        hold on;
        
        % 颜色映射
        colormap(jet);
        
        % X方向切片（冠状面）
        for i = 1:length(sx)
            hx = slice(X, Y, Z, V, sx(i), [], []);
            set(hx, 'EdgeColor', 'none', 'FaceAlpha', 0.4);
            % 添加切片位置标注
            text(sx(i), max(y), min(z), sprintf('X=%.0f', sx(i)), ...
                'FontSize', 8, 'BackgroundColor', 'white');
        end
        
        % Y方向切片（矢状面）
        for i = 1:length(sy)
            hy = slice(X, Y, Z, V, [], sy(i), []);
            set(hy, 'EdgeColor', 'none', 'FaceAlpha', 0.4);
            text(min(x), sy(i), min(z), sprintf('Y=%.0f', sy(i)), ...
                'FontSize', 8, 'BackgroundColor', 'white');
        end
        
        % Z方向切片（横断面）- 更高的透明度以便看清
        for i = 1:length(sz)
            hz = slice(X, Y, Z, V, [], [], sz(i));
            set(hz, 'EdgeColor', 'none', 'FaceAlpha', 0.6);
            text(min(x), min(y), sz(i), sprintf('Z=%.0f', sz(i)), ...
                'FontSize', 8, 'BackgroundColor', 'white');
        end
        
        % 移除所有数据点显示
        
        colorbar;
        xlabel('X坐标 (像素)');
        ylabel('Y坐标 (像素)');
        zlabel('Z坐标 (帧数)');
        title('3D切片等值线图');
        grid on;
        rotate3d on;
        
        % 添加视图说明
        text(min(x), max(y), max(z), '红色: 高体积\n蓝色: 低体积', ...
            'FontSize', 9, 'BackgroundColor', 'white', 'VerticalAlignment', 'top');
        
    catch ME
        fprintf('3D切片图创建失败: %s\n', ME.message);
        % 回退到文字提示
        text(0.5, 0.5, 0.5, '切片图创建失败', 'HorizontalAlignment', 'center', 'FontSize', 12);
        title('3D切片等值线图 (创建失败)');
        xlabel('X坐标'); ylabel('Y坐标'); zlabel('Z坐标');
    end
end