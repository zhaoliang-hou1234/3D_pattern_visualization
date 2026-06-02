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
    centerX = data.CenterX;  % 宽度方向
    centerY = data.CenterY;  % 高度方向
    centerZ = data.CenterZ;  % 深度方向
    volumes = data.TargetVolume;
    
    % 创建第一个图形：3D等值面图
    figure('Position', [100, 100, 1200, 500]);
    
    % 子图1: 3D等值面图
    subplot(1, 2, 1);
    create3DIsosurfacePlot(centerX, centerY, centerZ, volumes);
    
    % 子图2: 3D体积云图（替代切片图）
    subplot(1, 2, 2);
    create3DVolumeCloud(centerX, centerY, centerZ, volumes);
    
    sgtitle(sprintf('3D体积等值线分析 - %s', file), 'FontSize', 16, 'FontWeight', 'bold');
    
    fprintf('3D等值线图创建完成！\n');
end

%% 创建3D等值面图
function create3DIsosurfacePlot(x, y, z, volumes)
    % 移除零体积点以获得更好的等值面效果
    validIdx = volumes > 0;
    if sum(validIdx) < 2
        fprintf('有效数据点不足，无法创建3D等值面图\n');
        text(0.5, 0.5, 0.5, '数据点不足', 'HorizontalAlignment', 'center', 'FontSize', 12);
        title('3D等值面图 (数据点不足)');
        xlabel('X坐标(宽度)'); ylabel('Y坐标(高度)'); zlabel('Z坐标(深度)');
        return;
    end
    
    x_valid = x(validIdx);  % 宽度方向
    y_valid = y(validIdx);  % 高度方向
    z_valid = z(validIdx);  % 深度方向
    v_valid = volumes(validIdx);
    
    try
        % 创建3D网格
        xi = linspace(min(x), max(x), 40);  % X: 宽度
        yi = linspace(min(y), max(y), 40);  % Y: 高度  
        zi = linspace(min(z), max(z), 25);  % Z: 深度
        [X, Y, Z] = meshgrid(xi, yi, zi);
        
        % 3D插值
        F = scatteredInterpolant(y_valid, x_valid, z_valid, v_valid, 'natural');
        V = F(Y, X, Z);
        
        % 设置等值面水平
        maxVol = max(v_valid);
        if maxVol > 0
            isovalues = [0.2, 0.4, 0.6, 0.8] * maxVol;
        else
            isovalues = [];
        end
        
        hold on;
        
        if ~isempty(isovalues)
            colors = jet(length(isovalues));
            for i = 1:length(isovalues)
                p = patch(isosurface(X, Y, Z, V, isovalues(i)));
                isonormals(X, Y, Z, V, p);
                p.FaceColor = colors(i,:);
                p.EdgeColor = 'none';
                p.FaceAlpha = 0.5 - (i-1)*0.1;
                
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
        
        % 添加光源和照明
        camlight('headlight');
        lighting gouraud;
        material dull;
        
        colorbar;
        xlabel('X坐标 (宽度)');
        ylabel('Y坐标 (高度)');
        zlabel('Z坐标 (深度)');
        title('3D等值面图');
        grid on;
        rotate3d on;
        
        if ~isempty(isovalues)
            legendStrings = arrayfun(@(v) sprintf('体积≥%.0f', v), isovalues, 'UniformOutput', false);
            legend(legendStrings, 'Location', 'northeast');
        end
        
    catch ME
        fprintf('3D等值面图创建失败: %s\n', ME.message);
        text(0.5, 0.5, 0.5, '等值面创建失败', 'HorizontalAlignment', 'center', 'FontSize', 12);
        title('3D等值面图 (创建失败)');
        xlabel('X坐标(宽度)'); ylabel('Y坐标(高度)'); zlabel('Z坐标(深度)');
    end
end

%% 创建3D体积云图（替代切片图）
function create3DVolumeCloud(x, y, z, volumes)
    % 移除零体积点
    validIdx = volumes > 0;
    if sum(validIdx) < 2
        text(0.5, 0.5, 0.5, '数据点不足', 'HorizontalAlignment', 'center', 'FontSize', 12);
        title('3D体积云图 (数据不足)');
        xlabel('X坐标(宽度)'); ylabel('Y坐标(高度)'); zlabel('Z坐标(深度)');
        return;
    end
    
    x_valid = x(validIdx);  % 宽度方向
    y_valid = y(validIdx);  % 高度方向
    z_valid = z(validIdx);  % 深度方向
    v_valid = volumes(validIdx);
    
    try
        % 创建3D网格
        xi = linspace(min(x), max(x), 50);  % X: 宽度
        yi = linspace(min(y), max(y), 50);  % Y: 高度
        zi = linspace(min(z), max(z), 30);  % Z: 深度
        [X, Y, Z] = meshgrid(xi, yi, zi);
        
        % 3D插值
        F = scatteredInterpolant(y_valid, x_valid, z_valid, v_valid, 'linear');
        V = F(Y, X, Z);
        
        % 方法1: 使用等高面显示内部结构（没有突出的切片）
        maxVol = max(v_valid);
        if maxVol > 0
            % 创建多个半透明等高面来显示内部结构
            isovalues = [0.3, 0.5, 0.7] * maxVol;
            colors = parula(length(isovalues));  % Parula
            
            hold on;
            for i = 1:length(isovalues)
                % 创建等高面
                p = patch(isosurface(X, Y, Z, V, isovalues(i)));
                isonormals(X, Y, Z, V, p);
                p.FaceColor = colors(i,:);
                p.EdgeColor = 'none';
                p.FaceAlpha = 0.3;  % 较低的透明度
            end
        end
        
        % 方法2: 添加边界框显示数据范围
        % 绘制透明的边界框
        x_lim = [min(x), max(x)];
        y_lim = [min(y), max(y)];
        z_lim = [min(z), max(z)];
        
        % 绘制边界框的边
        plot3([x_lim(1), x_lim(2), x_lim(2), x_lim(1), x_lim(1)], ...
              [y_lim(1), y_lim(1), y_lim(2), y_lim(2), y_lim(1)], ...
              [z_lim(1), z_lim(1), z_lim(1), z_lim(1), z_lim(1)], 'k-', 'LineWidth', 1);
        plot3([x_lim(1), x_lim(2), x_lim(2), x_lim(1), x_lim(1)], ...
              [y_lim(1), y_lim(1), y_lim(2), y_lim(2), y_lim(1)], ...
              [z_lim(2), z_lim(2), z_lim(2), z_lim(2), z_lim(2)], 'k-', 'LineWidth', 1);
        plot3([x_lim(1), x_lim(1)], [y_lim(1), y_lim(1)], [z_lim(1), z_lim(2)], 'k-', 'LineWidth', 1);
        plot3([x_lim(2), x_lim(2)], [y_lim(1), y_lim(1)], [z_lim(1), z_lim(2)], 'k-', 'LineWidth', 1);
        plot3([x_lim(1), x_lim(1)], [y_lim(2), y_lim(2)], [z_lim(1), z_lim(2)], 'k-', 'LineWidth', 1);
        plot3([x_lim(2), x_lim(2)], [y_lim(2), y_lim(2)], [z_lim(1), z_lim(2)], 'k-', 'LineWidth', 1);
        
        colorbar;
        xlabel('X坐标 (宽度)');
        ylabel('Y坐标 (高度)');
        zlabel('Z坐标 (深度)');
        title('3D体积云图');
        grid on;
        rotate3d on;
        
        % 添加说明
        text(min(x), max(y), max(z), '颜色越亮表示体积越大', ...
            'FontSize', 9, 'BackgroundColor', 'white', 'VerticalAlignment', 'top', ...
            'HorizontalAlignment', 'left');
        
    catch ME
        fprintf('3D体积云图创建失败: %s\n', ME.message);
        text(0.5, 0.5, 0.5, '体积云图创建失败', 'HorizontalAlignment', 'center', 'FontSize', 12);
        title('3D体积云图 (创建失败)');
        xlabel('X坐标(宽度)'); ylabel('Y坐标(高度)'); zlabel('Z坐标(深度)');
    end
end