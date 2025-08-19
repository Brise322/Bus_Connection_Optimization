% utils.m
% 工具函数集合 - 提供各种通用功能函数

function utils()
    % 工具函数入口，展示可用函数列表
    
    fprintf('=== 可用工具函数列表 ===\n');
    fprintf('数据处理类:\n');
    fprintf('  - normalize_data(data, method)          数据标准化\n');
    fprintf('  - handle_missing_values(data, method)   处理缺失值\n');
    fprintf('  - detect_outliers(data, method)         异常值检测\n');
    fprintf('  - smooth_data(data, window_size)        数据平滑\n');
    fprintf('\n');
    fprintf('数学计算类:\n');
    fprintf('  - euclidean_distance(x1, x2)           欧氏距离\n');
    fprintf('  - manhattan_distance(x1, x2)           曼哈顿距离\n');
    fprintf('  - cosine_similarity(x1, x2)            余弦相似度\n');
    fprintf('  - weighted_average(values, weights)     加权平均\n');
    fprintf('\n');
    fprintf('统计分析类:\n');
    fprintf('  - descriptive_stats(data)              描述性统计\n');
    fprintf('  - correlation_analysis(data)           相关性分析\n');
    fprintf('  - confidence_interval(data, alpha)     置信区间\n');
    fprintf('  - hypothesis_test(data1, data2)        假设检验\n');
    fprintf('\n');
    fprintf('优化辅助类:\n');
    fprintf('  - check_convergence(history, tol)      收敛检查\n');
    fprintf('  - adaptive_parameters(iteration, params) 自适应参数\n');
    fprintf('  - constraint_violation(solution, constraints) 约束违反检查\n');
    fprintf('  - performance_metrics(pred, actual)    性能评估\n');
    fprintf('\n');
    fprintf('文件操作类:\n');
    fprintf('  - save_results(data, filename, format) 保存结果\n');
    fprintf('  - load_data_safely(filename)           安全加载数据\n');
    fprintf('  - export_to_excel(data, filename)      导出Excel\n');
    fprintf('  - generate_report(results, template)   生成报告\n');
    fprintf('========================\n');
end

%% 数据处理类函数

function normalized_data = normalize_data(data, method)
    % 数据标准化
    % 输入: data - 数据矩阵, method - 标准化方法
    % 输出: normalized_data - 标准化后的数据
    
    if nargin < 2
        method = 'zscore';
    end
    
    switch lower(method)
        case 'zscore'
            % Z-score标准化
            normalized_data = (data - mean(data, 1)) ./ std(data, 0, 1);
            
        case 'minmax'
            % 最小-最大标准化
            min_vals = min(data, [], 1);
            max_vals = max(data, [], 1);
            range_vals = max_vals - min_vals;
            range_vals(range_vals == 0) = 1; % 避免除零
            normalized_data = (data - min_vals) ./ range_vals;
            
        case 'robust'
            % 鲁棒标准化（使用中位数和MAD）
            median_vals = median(data, 1);
            mad_vals = mad(data, 1, 1);
            mad_vals(mad_vals == 0) = 1; % 避免除零
            normalized_data = (data - median_vals) ./ mad_vals;
            
        case 'unit'
            % 单位向量标准化
            norms = sqrt(sum(data.^2, 2));
            norms(norms == 0) = 1; % 避免除零
            normalized_data = data ./ norms;
            
        otherwise
            error('不支持的标准化方法: %s', method);
    end
end

function cleaned_data = handle_missing_values(data, method)
    % 处理缺失值
    % 输入: data - 包含缺失值的数据, method - 处理方法
    % 输出: cleaned_data - 处理后的数据
    
    if nargin < 2
        method = 'mean';
    end
    
    cleaned_data = data;
    missing_mask = isnan(data);
    
    switch lower(method)
        case 'delete'
            % 删除包含缺失值的行
            rows_with_missing = any(missing_mask, 2);
            cleaned_data = data(~rows_with_missing, :);
            
        case 'mean'
            % 用均值填充
            for col = 1:size(data, 2)
                col_missing = missing_mask(:, col);
                if any(col_missing)
                    col_mean = mean(data(~col_missing, col));
                    cleaned_data(col_missing, col) = col_mean;
                end
            end
            
        case 'median'
            % 用中位数填充
            for col = 1:size(data, 2)
                col_missing = missing_mask(:, col);
                if any(col_missing)
                    col_median = median(data(~col_missing, col));
                    cleaned_data(col_missing, col) = col_median;
                end
            end
            
        case 'mode'
            % 用众数填充（适用于分类数据）
            for col = 1:size(data, 2)
                col_missing = missing_mask(:, col);
                if any(col_missing)
                    col_mode = mode(data(~col_missing, col));
                    cleaned_data(col_missing, col) = col_mode;
                end
            end
            
        case 'interpolate'
            % 线性插值
            for col = 1:size(data, 2)
                col_data = data(:, col);
                valid_indices = find(~isnan(col_data));
                if length(valid_indices) >= 2
                    cleaned_data(:, col) = interp1(valid_indices, col_data(valid_indices), ...
                                                  1:size(data, 1), 'linear', 'extrap');
                end
            end
            
        otherwise
            error('不支持的缺失值处理方法: %s', method);
    end
end

function [outliers, outlier_indices] = detect_outliers(data, method)
    % 异常值检测
    % 输入: data - 数据向量或矩阵, method - 检测方法
    % 输出: outliers - 异常值, outlier_indices - 异常值索引
    
    if nargin < 2
        method = 'iqr';
    end
    
    if isvector(data)
        data = data(:); % 转为列向量
    end
    
    outlier_indices = false(size(data, 1), size(data, 2));
    
    switch lower(method)
        case 'iqr'
            % 基于四分位距的异常值检测
            for col = 1:size(data, 2)
                Q1 = quantile(data(:, col), 0.25);
                Q3 = quantile(data(:, col), 0.75);
                IQR = Q3 - Q1;
                lower_bound = Q1 - 1.5 * IQR;
                upper_bound = Q3 + 1.5 * IQR;
                outlier_indices(:, col) = data(:, col) < lower_bound | data(:, col) > upper_bound;
            end
            
        case 'zscore'
            % 基于Z分数的异常值检测
            z_scores = abs((data - mean(data, 1)) ./ std(data, 0, 1));
            outlier_indices = z_scores > 3; % 3个标准差
            
        case 'modified_zscore'
            % 基于修正Z分数的异常值检测
            for col = 1:size(data, 2)
                median_val = median(data(:, col));
                mad_val = mad(data(:, col), 1);
                if mad_val == 0
                    mad_val = median(abs(data(:, col) - median_val)) / 0.6745;
                end
                modified_z_scores = 0.6745 * (data(:, col) - median_val) / mad_val;
                outlier_indices(:, col) = abs(modified_z_scores) > 3.5;
            end
            
        case 'isolation_forest'
            % 简化的孤立森林算法
            for col = 1:size(data, 2)
                % 随机采样和分割
                n_trees = 10;
                scores = zeros(size(data, 1), 1);
                
                for tree = 1:n_trees
                    sample_size = min(256, size(data, 1));
                    sample_indices = randperm(size(data, 1), sample_size);
                    sample_data = data(sample_indices, col);
                    
                    % 计算每个点的平均路径长度
                    for i = 1:size(data, 1)
                        path_length = 0;
                        current_data = sample_data;
                        point = data(i, col);
                        
                        while length(current_data) > 1 && path_length < 10
                            split_point = min(current_data) + rand() * (max(current_data) - min(current_data));
                            if point <= split_point
                                current_data = current_data(current_data <= split_point);
                            else
                                current_data = current_data(current_data > split_point);
                            end
                            path_length = path_length + 1;
                        end
                        
                        scores(i) = scores(i) + path_length;
                    end
                end
                
                scores = scores / n_trees;
                threshold = quantile(scores, 0.95); % 前5%为异常值
                outlier_indices(:, col) = scores < threshold;
            end
            
        otherwise
            error('不支持的异常值检测方法: %s', method);
    end
    
    outliers = data(outlier_indices);
end

function smoothed_data = smooth_data(data, window_size)
    % 数据平滑
    % 输入: data - 数据, window_size - 窗口大小
    % 输出: smoothed_data - 平滑后的数据
    
    if nargin < 2
        window_size = 5;
    end
    
    if isvector(data)
        smoothed_data = movmean(data, window_size);
    else
        smoothed_data = zeros(size(data));
        for col = 1:size(data, 2)
            smoothed_data(:, col) = movmean(data(:, col), window_size);
        end
    end
end

%% 数学计算类函数

function dist = euclidean_distance(x1, x2)
    % 计算欧氏距离
    dist = sqrt(sum((x1 - x2).^2));
end

function dist = manhattan_distance(x1, x2)
    % 计算曼哈顿距离
    dist = sum(abs(x1 - x2));
end

function similarity = cosine_similarity(x1, x2)
    % 计算余弦相似度
    dot_product = sum(x1 .* x2);
    norm_x1 = sqrt(sum(x1.^2));
    norm_x2 = sqrt(sum(x2.^2));
    
    if norm_x1 == 0 || norm_x2 == 0
        similarity = 0;
    else
        similarity = dot_product / (norm_x1 * norm_x2);
    end
end

function avg = weighted_average(values, weights)
    % 计算加权平均
    if length(values) ~= length(weights)
        error('值和权重的长度必须相同');
    end
    
    weights = weights / sum(weights); % 归一化权重
    avg = sum(values .* weights);
end

%% 统计分析类函数

function stats = descriptive_stats(data)
    % 描述性统计
    stats = struct();
    
    if isvector(data)
        data = data(:);
    end
    
    stats.mean = mean(data, 1);
    stats.median = median(data, 1);
    stats.std = std(data, 0, 1);
    stats.var = var(data, 0, 1);
    stats.min = min(data, [], 1);
    stats.max = max(data, [], 1);
    stats.range = stats.max - stats.min;
    stats.skewness = skewness(data, 1);
    stats.kurtosis = kurtosis(data, 1);
    stats.quantiles = quantile(data, [0.25, 0.5, 0.75], 1);
end

function corr_results = correlation_analysis(data)
    % 相关性分析
    corr_results = struct();
    
    % 皮尔逊相关系数
    [corr_results.pearson_r, corr_results.pearson_p] = corrcoef(data);
    
    % 斯皮尔曼等级相关系数
    corr_results.spearman_r = corr(data, 'Type', 'Spearman');
    
    % 肯德尔τ相关系数
    corr_results.kendall_tau = corr(data, 'Type', 'Kendall');
end

function ci = confidence_interval(data, alpha)
    % 计算置信区间
    if nargin < 2
        alpha = 0.05; % 95%置信区间
    end
    
    n = length(data);
    mean_val = mean(data);
    std_val = std(data);
    se = std_val / sqrt(n);
    
    t_critical = tinv(1 - alpha/2, n - 1);
    margin_error = t_critical * se;
    
    ci = [mean_val - margin_error, mean_val + margin_error];
end

function test_results = hypothesis_test(data1, data2)
    % 假设检验
    test_results = struct();
    
    % t检验
    [test_results.ttest_h, test_results.ttest_p, test_results.ttest_ci, test_results.ttest_stats] = ...
        ttest2(data1, data2);
    
    % 威尔科克森秩和检验
    [test_results.ranksum_p, test_results.ranksum_h, test_results.ranksum_stats] = ...
        ranksum(data1, data2);
    
    % Kolmogorov-Smirnov检验
    [test_results.kstest_h, test_results.kstest_p, test_results.kstest_stats] = ...
        kstest2(data1, data2);
end

%% 优化辅助类函数

function converged = check_convergence(history, tolerance, window_size)
    % 检查收敛
    if nargin < 3
        window_size = 10;
    end
    if nargin < 2
        tolerance = 1e-6;
    end
    
    converged = false;
    
    if length(history) < window_size
        return;
    end
    
    recent_history = history(end-window_size+1:end);
    
    % 检查最近几个值的标准差
    if std(recent_history) < tolerance
        converged = true;
        return;
    end
    
    % 检查相对变化
    if length(history) >= 2
        relative_change = abs(history(end) - history(end-1)) / abs(history(end-1) + eps);
        if relative_change < tolerance
            converged = true;
        end
    end
end

function adjusted_params = adaptive_parameters(iteration, current_params, performance_history)
    % 自适应参数调整
    adjusted_params = current_params;
    
    if nargin < 3 || length(performance_history) < 10
        return;
    end
    
    % 计算最近的性能趋势
    recent_window = min(10, length(performance_history));
    recent_performance = performance_history(end-recent_window+1:end);
    
    % 如果性能停滞，增加探索
    if std(recent_performance) < 0.01
        if isfield(adjusted_params, 'mutation_rate')
            adjusted_params.mutation_rate = min(adjusted_params.mutation_rate * 1.1, 0.2);
        end
        if isfield(adjusted_params, 'temperature')
            adjusted_params.temperature = adjusted_params.temperature * 1.05;
        end
    end
    
    % 如果性能提升，保持当前设置或轻微减少探索
    if recent_performance(end) < recent_performance(1)
        if isfield(adjusted_params, 'mutation_rate')
            adjusted_params.mutation_rate = max(adjusted_params.mutation_rate * 0.95, 0.01);
        end
    end
end

function violations = constraint_violation(solution, constraints)
    % 约束违反检查
    violations = struct();
    violations.total_violation = 0;
    violations.violated_constraints = {};
    
    % 检查边界约束
    if isfield(constraints, 'lower_bounds') && isfield(constraints, 'upper_bounds')
        lower_violations = solution < constraints.lower_bounds;
        upper_violations = solution > constraints.upper_bounds;
        
        violations.boundary_violations = sum(lower_violations) + sum(upper_violations);
        violations.total_violation = violations.total_violation + violations.boundary_violations;
        
        if violations.boundary_violations > 0
            violations.violated_constraints{end+1} = 'boundary_constraints';
        end
    end
    
    % 检查等式约束
    if isfield(constraints, 'equality_constraints')
        eq_violations = 0;
        for i = 1:length(constraints.equality_constraints)
            constraint_func = constraints.equality_constraints{i};
            violation = abs(constraint_func(solution));
            eq_violations = eq_violations + violation;
        end
        
        violations.equality_violations = eq_violations;
        violations.total_violation = violations.total_violation + eq_violations;
        
        if eq_violations > 1e-6
            violations.violated_constraints{end+1} = 'equality_constraints';
        end
    end
    
    % 检查不等式约束
    if isfield(constraints, 'inequality_constraints')
        ineq_violations = 0;
        for i = 1:length(constraints.inequality_constraints)
            constraint_func = constraints.inequality_constraints{i};
            violation = max(0, constraint_func(solution));
            ineq_violations = ineq_violations + violation;
        end
        
        violations.inequality_violations = ineq_violations;
        violations.total_violation = violations.total_violation + ineq_violations;
        
        if ineq_violations > 1e-6
            violations.violated_constraints{end+1} = 'inequality_constraints';
        end
    end
    
    violations.is_feasible = violations.total_violation < 1e-6;
end

function metrics = performance_metrics(predictions, actual)
    % 性能评估指标
    metrics = struct();
    
    % 回归指标
    if isnumeric(predictions) && isnumeric(actual)
        metrics.mae = mean(abs(predictions - actual)); % 平均绝对误差
        metrics.mse = mean((predictions - actual).^2); % 均方误差
        metrics.rmse = sqrt(metrics.mse); % 均方根误差
        metrics.mape = mean(abs((actual - predictions) ./ actual)) * 100; % 平均绝对百分比误差
        
        % R平方
        ss_res = sum((actual - predictions).^2);
        ss_tot = sum((actual - mean(actual)).^2);
        metrics.r_squared = 1 - (ss_res / ss_tot);
        
        % 相关系数
        metrics.correlation = corr(predictions, actual);
    end
    
    % 分类指标（如果是分类问题）
    if all(ismember(predictions, [0, 1])) && all(ismember(actual, [0, 1]))
        confusion_matrix = confusionmat(actual, predictions);
        
        if size(confusion_matrix, 1) == 2
            TP = confusion_matrix(2, 2);
            TN = confusion_matrix(1, 1);
            FP = confusion_matrix(1, 2);
            FN = confusion_matrix(2, 1);
            
            metrics.accuracy = (TP + TN) / (TP + TN + FP + FN);
            metrics.precision = TP / (TP + FP);
            metrics.recall = TP / (TP + FN);
            metrics.f1_score = 2 * (metrics.precision * metrics.recall) / ...
                              (metrics.precision + metrics.recall);
        end
    end
end

%% 文件操作类函数

function success = save_results(data, filename, format)
    % 保存结果
    if nargin < 3
        format = 'mat';
    end
    
    success = false;
    
    try
        switch lower(format)
            case 'mat'
                save(filename, 'data');
                
            case 'csv'
                if istable(data)
                    writetable(data, filename);
                elseif isnumeric(data)
                    csvwrite(filename, data);
                else
                    error('CSV格式只支持表格或数值数据');
                end
                
            case 'xlsx'
                if istable(data)
                    writetable(data, filename);
                elseif isnumeric(data)
                    xlswrite(filename, data);
                else
                    error('Excel格式只支持表格或数值数据');
                end
                
            case 'json'
                % 简单的JSON保存（需要第三方工具箱或自定义函数）
                json_str = jsonencode(data);
                fid = fopen(filename, 'w');
                fprintf(fid, '%s', json_str);
                fclose(fid);
                
            otherwise
                error('不支持的文件格式: %s', format);
        end
        
        success = true;
        fprintf('结果已保存至: %s\n', filename);
        
    catch ME
        fprintf('保存失败: %s\n', ME.message);
    end
end

function data = load_data_safely(filename)
    % 安全加载数据
    data = [];
    
    if ~exist(filename, 'file')
        fprintf('文件不存在: %s\n', filename);
        return;
    end
    
    try
        [~, ~, ext] = fileparts(filename);
        
        switch lower(ext)
            case '.mat'
                loaded = load(filename);
                if isfield(loaded, 'data')
                    data = loaded.data;
                else
                    % 如果没有data字段，返回第一个变量
                    fields = fieldnames(loaded);
                    data = loaded.(fields{1});
                end
                
            case '.csv'
                data = readtable(filename);
                
            case {'.xlsx', '.xls'}
                data = readtable(filename);
                
            otherwise
                fprintf('不支持的文件格式: %s\n', ext);
        end
        
        fprintf('数据加载成功: %s\n', filename);
        
    catch ME
        fprintf('数据加载失败: %s\n', ME.message);
    end
end

function success = export_to_excel(data, filename, sheet_names)
    % 导出数据到Excel
    if nargin < 3
        sheet_names = {'Sheet1'};
    end
    
    success = false;
    
    try
        if iscell(data)
            % 多个数据集
            for i = 1:length(data)
                sheet_name = sheet_names{min(i, length(sheet_names))};
                if istable(data{i})
                    writetable(data{i}, filename, 'Sheet', sheet_name);
                else
                    xlswrite(filename, data{i}, sheet_name);
                end
            end
        else
            % 单个数据集
            if istable(data)
                writetable(data, filename);
            else
                xlswrite(filename, data);
            end
        end
        
        success = true;
        fprintf('数据已导出至Excel: %s\n', filename);
        
    catch ME
        fprintf('Excel导出失败: %s\n', ME.message);
    end
end

function report_file = generate_report(results, template_file)
    % 生成报告
    if nargin < 2
        template_file = '';
    end
    
    timestamp = datestr(now, 'yyyy-mm-dd_HH-MM-SS');
    report_file = sprintf('report_%s.txt', timestamp);
    
    try
        fid = fopen(report_file, 'w');
        
        % 写入报告头部
        fprintf(fid, '======================================\n');
        fprintf(fid, '        优化结果报告\n');
        fprintf(fid, '======================================\n');
        fprintf(fid, '生成时间: %s\n\n', datestr(now));
        
        % 写入主要结果
        if isstruct(results)
            fields = fieldnames(results);
            for i = 1:length(fields)
                field_name = fields{i};
                field_value = results.(field_name);
                
                fprintf(fid, '%s: ', field_name);
                if isnumeric(field_value) && isscalar(field_value)
                    fprintf(fid, '%.4f\n', field_value);
                elseif ischar(field_value)
                    fprintf(fid, '%s\n', field_value);
                else
                    fprintf(fid, '[复杂数据结构]\n');
                end
            end
        end
        
        fprintf(fid, '\n======================================\n');
        fprintf(fid, '报告生成完成\n');
        
        fclose(fid);
        fprintf('报告已生成: %s\n', report_file);
        
    catch ME
        fprintf('报告生成失败: %s\n', ME.message);
        report_file = '';
    end
end

%% 额外的辅助函数

function formatted_time = format_duration(seconds)
    % 格式化时间显示
    hours = floor(seconds / 3600);
    minutes = floor(mod(seconds, 3600) / 60);
    secs = mod(seconds, 60);
    
    if hours > 0
        formatted_time = sprintf('%02d:%02d:%05.2f', hours, minutes, secs);
    else
        formatted_time = sprintf('%02d:%05.2f', minutes, secs);
    end
end

function print_progress_bar(current, total, bar_length)
    % 打印进度条
    if nargin < 3
        bar_length = 50;
    end
    
    progress = current / total;
    filled_length = round(bar_length * progress);
    
    bar = [repmat('=', 1, filled_length), repmat('-', 1, bar_length - filled_length)];
    
    fprintf('\r[%s] %.1f%% (%d/%d)', bar, progress * 100, current, total);
    
    if current == total
        fprintf('\n');
    end
end

function result = safe_divide(numerator, denominator, default_value)
    % 安全除法，避免除零错误
    if nargin < 3
        default_value = 0;
    end
    
    if denominator == 0 || isnan(denominator) || isinf(denominator)
        result = default_value;
    else
        result = numerator / denominator;
    end
end

function validated_params = validate_parameters(params, param_rules)
    % 参数验证
    validated_params = params;
    
    if ~isstruct(param_rules)
        return;
    end
    
    rule_fields = fieldnames(param_rules);
    
    for i = 1:length(rule_fields)
        field_name = rule_fields{i};
        
        if isfield(params, field_name)
            value = params.(field_name);
            rules = param_rules.(field_name);
            
            % 检查类型
            if isfield(rules, 'type')
                expected_type = rules.type;
                if ~isa(value, expected_type)
                    fprintf('警告: 参数 %s 类型不匹配，期望 %s\n', field_name, expected_type);
                end
            end
            
            % 检查范围
            if isfield(rules, 'range') && isnumeric(value)
                range_limits = rules.range;
                if value < range_limits(1) || value > range_limits(2)
                    fprintf('警告: 参数 %s 超出范围 [%.2f, %.2f]\n', ...
                            field_name, range_limits(1), range_limits(2));
                    validated_params.(field_name) = max(range_limits(1), ...
                                                       min(range_limits(2), value));
                end
            end
            
            % 检查必需性
            if isfield(rules, 'required') && rules.required && isempty(value)
                error('必需参数 %s 不能为空', field_name);
            end
        end
    end
end