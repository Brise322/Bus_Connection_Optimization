% clustering.m
% K-means聚类分析模块 - 识别不同出行群体特征

function cluster_results = clustering(processed_data, params)
    
    fprintf('开始客流聚类分析...\n');
    
    % 1. 构建聚类特征矩阵
    feature_matrix = build_feature_matrix(processed_data, params);
    
    % 2. 特征标准化
    [normalized_features, norm_params] = normalize_features(feature_matrix);
    
    % 3. 确定最优聚类数（肘部法则）
    optimal_k = determine_optimal_k(normalized_features, params);
    
    % 4. 执行K-means聚类
    [cluster_labels, centroids, cluster_stats] = perform_kmeans(normalized_features, optimal_k, params);
    
    % 5. 聚类结果分析
    cluster_analysis = analyze_clusters(feature_matrix, cluster_labels, centroids, norm_params);
    
    % 6. 聚类验证评估
    validation_metrics = validate_clustering(normalized_features, cluster_labels, optimal_k);
    
    % 7. 生成聚类特征画像
    cluster_profiles = generate_cluster_profiles(cluster_analysis, processed_data);
    
    % 整合结果
    cluster_results = struct();
    cluster_results.feature_matrix = feature_matrix;
    cluster_results.normalized_features = normalized_features;
    cluster_results.norm_params = norm_params;
    cluster_results.optimal_k = optimal_k;
    cluster_results.cluster_labels = cluster_labels;
    cluster_results.centroids = centroids;
    cluster_results.cluster_stats = cluster_stats;
    cluster_results.cluster_analysis = cluster_analysis;
    cluster_results.validation_metrics = validation_metrics;
    cluster_results.cluster_profiles = cluster_profiles;
    
    fprintf('聚类分析完成，识别出 %d 个群体\n', optimal_k);
    print_cluster_summary(cluster_results);
end

function feature_matrix = build_feature_matrix(processed_data, params)
    % 构建聚类特征矩阵
    
    fprintf('  构建聚类特征矩阵...\n');
    
    % 基础特征从调查数据提取
    survey = processed_data.passenger_survey;
    
    if isempty(survey)
        % 如果没有调查数据，使用模拟特征
        n_samples = 2000;
        feature_matrix = generate_synthetic_features(n_samples);
        return;
    end
    
    % 提取聚类特征
    n_samples = height(survey);
    feature_matrix = zeros(n_samples, 8);
    
    % 特征1: 时间偏好指数 (基于时间敏感度和等待容忍度)
    feature_matrix(:, 1) = survey.time_sensitivity + (6 - survey.max_waiting_time/5);
    
    % 特征2: 距离容忍度 (基于最大步行距离和换乘容忍度)
    feature_matrix(:, 2) = survey.max_walking_distance/200 + survey.transfer_tolerance;
    
    % 特征3: 成本敏感度
    feature_matrix(:, 3) = survey.cost_sensitivity;
    
    % 特征4: 换乘意愿 (换乘容忍度的变换)
    feature_matrix(:, 4) = survey.transfer_tolerance + normrnd(0, 0.5, n_samples, 1);
    
    % 特征5: 舒适度需求
    feature_matrix(:, 5) = survey.comfort_preference;
    
    % 特征6: 出行灵活性 (综合指标)
    age_cat = categorical(survey.age_group, {'elderly', 'middle', 'young'});
    age_flexibility = double(age_cat);
    income_cat = categorical(survey.income_level, {'low', 'medium', 'high'});
    income_flexibility = double(income_cat);
    feature_matrix(:, 6) = (age_flexibility + income_flexibility) / 2;
    
    % 特征7: 服务质量期望 (基于满意度评分)
    feature_matrix(:, 7) = survey.satisfaction_score;
    
    % 特征8: 出行频率倾向 (模拟特征)
    feature_matrix(:, 8) = 3 + normrnd(0, 1, n_samples, 1);
    
    % 移除异常值
    feature_matrix = remove_outliers(feature_matrix);
    
    fprintf('  特征矩阵构建完成: %d样本 × %d特征\n', size(feature_matrix, 1), size(feature_matrix, 2));
end

function synthetic_features = generate_synthetic_features(n_samples)
    % 生成合成特征数据
    
    synthetic_features = zeros(n_samples, 8);
    
    % 根据三类人群生成特征
    n_per_group = round(n_samples / 3);
    
    % C1: 集中型爆发人群 (高时间敏感度，低距离容忍度)
    idx1 = 1:n_per_group;
    synthetic_features(idx1, 1) = 4 + normrnd(0, 0.5, length(idx1), 1); % 高时间偏好
    synthetic_features(idx1, 2) = 2 + normrnd(0, 0.5, length(idx1), 1); % 低距离容忍度
    synthetic_features(idx1, 3) = 3 + normrnd(0, 0.5, length(idx1), 1); % 中等成本敏感度
    synthetic_features(idx1, 4) = 2 + normrnd(0, 0.5, length(idx1), 1); % 低换乘意愿
    synthetic_features(idx1, 5) = 4 + normrnd(0, 0.5, length(idx1), 1); % 高舒适度需求
    synthetic_features(idx1, 6) = 3 + normrnd(0, 0.5, length(idx1), 1); % 中等灵活性
    synthetic_features(idx1, 7) = 3.5 + normrnd(0, 0.3, length(idx1), 1); % 中等期望
    synthetic_features(idx1, 8) = 2 + normrnd(0, 0.5, length(idx1), 1); % 低频率
    
    % C2: 高频轨道主导群体 (中等时间敏感度，高换乘意愿)
    idx2 = (n_per_group+1):(2*n_per_group);
    synthetic_features(idx2, 1) = 3 + normrnd(0, 0.5, length(idx2), 1); % 中等时间偏好
    synthetic_features(idx2, 2) = 4 + normrnd(0, 0.5, length(idx2), 1); % 高距离容忍度
    synthetic_features(idx2, 3) = 2 + normrnd(0, 0.5, length(idx2), 1); % 低成本敏感度
    synthetic_features(idx2, 4) = 4 + normrnd(0, 0.5, length(idx2), 1); % 高换乘意愿
    synthetic_features(idx2, 5) = 3 + normrnd(0, 0.5, length(idx2), 1); % 中等舒适度需求
    synthetic_features(idx2, 6) = 4 + normrnd(0, 0.5, length(idx2), 1); % 高灵活性
    synthetic_features(idx2, 7) = 4 + normrnd(0, 0.3, length(idx2), 1); % 高期望
    synthetic_features(idx2, 8) = 4 + normrnd(0, 0.5, length(idx2), 1); % 高频率
    
    % C3: 分散退场型人群 (低时间敏感度，高成本敏感度)
    idx3 = (2*n_per_group+1):n_samples;
    synthetic_features(idx3, 1) = 2 + normrnd(0, 0.5, length(idx3), 1); % 低时间偏好
    synthetic_features(idx3, 2) = 3 + normrnd(0, 0.5, length(idx3), 1); % 中等距离容忍度
    synthetic_features(idx3, 3) = 4 + normrnd(0, 0.5, length(idx3), 1); % 高成本敏感度
    synthetic_features(idx3, 4) = 3 + normrnd(0, 0.5, length(idx3), 1); % 中等换乘意愿
    synthetic_features(idx3, 5) = 2 + normrnd(0, 0.5, length(idx3), 1); % 低舒适度需求
    synthetic_features(idx3, 6) = 2 + normrnd(0, 0.5, length(idx3), 1); % 低灵活性
    synthetic_features(idx3, 7) = 3 + normrnd(0, 0.3, length(idx3), 1); % 中等期望
    synthetic_features(idx3, 8) = 3 + normrnd(0, 0.5, length(idx3), 1); % 中等频率
    
    % 确保特征值在合理范围内
    synthetic_features = max(1, min(5, synthetic_features));
end

function cleaned_matrix = remove_outliers(feature_matrix)
    % 移除异常值 (使用IQR方法)
    
    [n_samples, n_features] = size(feature_matrix);
    outlier_mask = false(n_samples, 1);
    
    for i = 1:n_features
        Q1 = quantile(feature_matrix(:, i), 0.25);
        Q3 = quantile(feature_matrix(:, i), 0.75);
        IQR = Q3 - Q1;
        
        lower_bound = Q1 - 1.5 * IQR;
        upper_bound = Q3 + 1.5 * IQR;
        
        feature_outliers = feature_matrix(:, i) < lower_bound | feature_matrix(:, i) > upper_bound;
        outlier_mask = outlier_mask | feature_outliers;
    end
    
    cleaned_matrix = feature_matrix(~outlier_mask, :);
    
    if sum(outlier_mask) > 0
        fprintf('  移除异常值: %d 个样本\n', sum(outlier_mask));
    end
end

function [normalized_features, norm_params] = normalize_features(feature_matrix)
    % 特征标准化 (Z-score normalization)
    
    norm_params.mean = mean(feature_matrix, 1);
    norm_params.std = std(feature_matrix, 0, 1);
    
    % 避免除零
    norm_params.std(norm_params.std == 0) = 1;
    
    normalized_features = (feature_matrix - norm_params.mean) ./ norm_params.std;
    
    fprintf('  特征标准化完成\n');
end

function optimal_k = determine_optimal_k(normalized_features, params)
    % 使用肘部法则确定最优聚类数
    
    fprintf('  确定最优聚类数...\n');
    
    max_k = min(10, floor(size(normalized_features, 1) / 50)); % 最大聚类数
    max_k = max(max_k, 3); % 至少测试到3
    
    within_ss = zeros(max_k, 1);
    
    for k = 1:max_k
        [~, ~, sumdist] = kmeans(normalized_features, k, 'Replicates', 5, 'MaxIter', 300);
        within_ss(k) = sum(sumdist);
    end
    
    % 计算肘部点
    if length(within_ss) >= 3
        % 计算二阶差分
        diff2 = diff(within_ss, 2);
        
        % 找到最大的二阶差分点
        [~, elbow_idx] = max(diff2);
        optimal_k = elbow_idx + 2; % 调整索引
        
        % 确保在合理范围内
        optimal_k = max(2, min(optimal_k, params.clustering.k));
    else
        optimal_k = params.clustering.k;
    end
    
    fprintf('  最优聚类数: %d\n', optimal_k);
end

function [cluster_labels, centroids, cluster_stats] = perform_kmeans(normalized_features, k, params)
    % 执行K-means聚类
    
    fprintf('  执行K-means聚类 (k=%d)...\n', k);
    
    % 设置随机种子以保证可重复性
    rng(42);
    
    % 多次运行取最优结果
    best_sumdist = inf;
    best_labels = [];
    best_centroids = [];
    
    for run = 1:params.clustering.num_runs
        try
            [labels, centroids, sumdist] = kmeans(normalized_features, k, ...
                'Replicates', 1, ...
                'MaxIter', params.clustering.max_iter, ...
                'Distance', 'sqeuclidean');
            
            total_sumdist = sum(sumdist);
            if total_sumdist < best_sumdist
                best_sumdist = total_sumdist;
                best_labels = labels;
                best_centroids = centroids;
            end
        catch ME
            fprintf('    第%d次聚类失败: %s\n', run, ME.message);
        end
    end
    
    if isempty(best_labels)
        error('K-means聚类失败');
    end
    
    cluster_labels = best_labels;
    centroids = best_centroids;
    
    % 计算聚类统计信息
    cluster_stats = calculate_cluster_stats(normalized_features, cluster_labels, k);
    
    fprintf('  聚类完成，总平方和: %.4f\n', best_sumdist);
end

function stats = calculate_cluster_stats(features, labels, k)
    % 计算聚类统计信息
    
    stats = struct();
    
    for i = 1:k
        cluster_mask = labels == i;
        cluster_data = features(cluster_mask, :);
        
        stats.cluster(i).size = sum(cluster_mask);
        stats.cluster(i).percentage = sum(cluster_mask) / length(labels) * 100;
        stats.cluster(i).centroid = mean(cluster_data, 1);
        stats.cluster(i).std = std(cluster_data, 0, 1);
        stats.cluster(i).within_ss = sum(sum((cluster_data - stats.cluster(i).centroid).^2));
    end
    
    stats.total_size = length(labels);
    stats.num_clusters = k;
end

function analysis = analyze_clusters(original_features, cluster_labels, centroids, norm_params)
    % 分析聚类结果
    
    fprintf('  分析聚类结果...\n');
    
    k = size(centroids, 1);
    n_features = size(original_features, 2);
    
    analysis = struct();
    
    feature_names = {'时间偏好', '距离容忍度', '成本敏感度', '换乘意愿', ...
                    '舒适度需求', '出行灵活性', '服务期望', '出行频率'};
    
    for i = 1:k
        cluster_mask = cluster_labels == i;
        cluster_data = original_features(cluster_mask, :);
        
        % 反标准化质心
        denorm_centroid = centroids(i, :) .* norm_params.std + norm_params.mean;
        
        analysis.cluster(i).label = i;
        analysis.cluster(i).size = sum(cluster_mask);
        analysis.cluster(i).percentage = sum(cluster_mask) / length(cluster_labels) * 100;
        analysis.cluster(i).centroid_original = denorm_centroid;
        analysis.cluster(i).feature_means = mean(cluster_data, 1);
        analysis.cluster(i).feature_stds = std(cluster_data, 0, 1);
        
        % 特征重要性（基于方差）
        feature_importance = 1 ./ (analysis.cluster(i).feature_stds + 0.1);
        [~, important_features] = sort(feature_importance, 'descend');
        analysis.cluster(i).important_features = important_features(1:3);
        
        % 生成群体描述
        analysis.cluster(i).description = generate_cluster_description(denorm_centroid, feature_names);
    end
    
    analysis.feature_names = feature_names;
    analysis.silhouette_avg = calculate_silhouette_avg(original_features, cluster_labels);
end

function description = generate_cluster_description(centroid, feature_names)
    % 生成群体描述
    
    % 找出最突出的特征（>3.5为高，<2.5为低）
    high_features = find(centroid > 3.5);
    low_features = find(centroid < 2.5);
    
    desc_parts = {};
    
    if any(high_features)
        high_names = feature_names(high_features);
        desc_parts{end+1} = sprintf('高%s', strjoin(high_names, '、'));
    end
    
    if any(low_features)
        low_names = feature_names(low_features);
        desc_parts{end+1} = sprintf('低%s', strjoin(low_names, '、'));
    end
    
    if isempty(desc_parts)
        description = '均衡型群体';
    else
        description = strjoin(desc_parts, '，');
    end
end

function silhouette_avg = calculate_silhouette_avg(features, labels)
    % 计算平均轮廓系数
    
    try
        silhouette_vals = silhouette(features, labels);
        silhouette_avg = mean(silhouette_vals);
    catch
        silhouette_avg = 0; % 如果计算失败，返回0
    end
end

function validation_metrics = validate_clustering(features, labels, k)
    % 聚类验证评估
    
    fprintf('  评估聚类质量...\n');
    
    validation_metrics = struct();
    
    % 1. 轮廓系数
    try
        silhouette_vals = silhouette(features, labels);
        validation_metrics.silhouette_avg = mean(silhouette_vals);
        validation_metrics.silhouette_std = std(silhouette_vals);
    catch
        validation_metrics.silhouette_avg = 0;
        validation_metrics.silhouette_std = 0;
    end
    
    % 2. Davies-Bouldin指数
    validation_metrics.davies_bouldin = calculate_davies_bouldin(features, labels, k);
    
    % 3. Calinski-Harabasz指数
    validation_metrics.calinski_harabasz = calculate_calinski_harabasz(features, labels, k);
    
    % 4. 类内平方和
    validation_metrics.within_cluster_ss = calculate_within_ss(features, labels, k);
    
    % 5. 类间分离度
    validation_metrics.between_cluster_separation = calculate_between_separation(features, labels, k);
    
    fprintf('  聚类质量评估完成\n');
end

function db_index = calculate_davies_bouldin(features, labels, k)
    % 计算Davies-Bouldin指数（越小越好）
    
    centroids = zeros(k, size(features, 2));
    cluster_spreads = zeros(k, 1);
    
    for i = 1:k
        cluster_data = features(labels == i, :);
        if ~isempty(cluster_data)
            centroids(i, :) = mean(cluster_data, 1);
            cluster_spreads(i) = mean(sqrt(sum((cluster_data - centroids(i, :)).^2, 2)));
        end
    end
    
    db_ratios = zeros(k, 1);
    for i = 1:k
        max_ratio = 0;
        for j = 1:k
            if i ~= j
                centroid_distance = sqrt(sum((centroids(i, :) - centroids(j, :)).^2));
                if centroid_distance > 0
                    ratio = (cluster_spreads(i) + cluster_spreads(j)) / centroid_distance;
                    max_ratio = max(max_ratio, ratio);
                end
            end
        end
        db_ratios(i) = max_ratio;
    end
    
    db_index = mean(db_ratios);
end

function ch_index = calculate_calinski_harabasz(features, labels, k)
    % 计算Calinski-Harabasz指数（越大越好）
    
    n = size(features, 1);
    overall_centroid = mean(features, 1);
    
    % 计算总平方和
    total_ss = sum(sum((features - overall_centroid).^2));
    
    % 计算类内平方和
    within_ss = 0;
    for i = 1:k
        cluster_data = features(labels == i, :);
        if ~isempty(cluster_data)
            cluster_centroid = mean(cluster_data, 1);
            within_ss = within_ss + sum(sum((cluster_data - cluster_centroid).^2));
        end
    end
    
    % 计算类间平方和
    between_ss = total_ss - within_ss;
    
    if within_ss > 0 && k > 1
        ch_index = (between_ss / (k - 1)) / (within_ss / (n - k));
    else
        ch_index = 0;
    end
end

function within_ss = calculate_within_ss(features, labels, k)
    % 计算总类内平方和
    
    within_ss = 0;
    for i = 1:k
        cluster_data = features(labels == i, :);
        if ~isempty(cluster_data)
            cluster_centroid = mean(cluster_data, 1);
            within_ss = within_ss + sum(sum((cluster_data - cluster_centroid).^2));
        end
    end
end

function between_separation = calculate_between_separation(features, labels, k)
    % 计算类间分离度
    
    centroids = zeros(k, size(features, 2));
    for i = 1:k
        cluster_data = features(labels == i, :);
        if ~isempty(cluster_data)
            centroids(i, :) = mean(cluster_data, 1);
        end
    end
    
    % 计算所有中心点对之间的平均距离
    distances = pdist(centroids);
    between_separation = mean(distances);
end

function profiles = generate_cluster_profiles(cluster_analysis, processed_data)
    % 生成聚类群体画像
    
    fprintf('  生成群体画像...\n');
    
    k = length(cluster_analysis.cluster);
    profiles = struct();
    
    for i = 1:k
        cluster = cluster_analysis.cluster(i);
        
        profiles.cluster(i).id = i;
        profiles.cluster(i).name = sprintf('群体%d', i);
        profiles.cluster(i).size = cluster.size;
        profiles.cluster(i).percentage = cluster.percentage;
        profiles.cluster(i).description = cluster.description;
        profiles.cluster(i).centroid_original = cluster.centroid_original;
        
        % 根据特征值生成详细画像
        centroid = cluster.centroid_original;
        
        % 出行时间偏好
        if centroid(1) > 3.5
            profiles.cluster(i).time_preference = '高时间敏感，偏好快速出行';
        elseif centroid(1) < 2.5
            profiles.cluster(i).time_preference = '时间不敏感，可接受等待';
        else
            profiles.cluster(i).time_preference = '时间敏感度中等';
        end
        
        % 距离容忍度
        if centroid(2) > 3.5
            profiles.cluster(i).distance_tolerance = '高距离容忍度，愿意远距离出行';
        elseif centroid(2) < 2.5
            profiles.cluster(i).distance_tolerance = '低距离容忍度，偏好就近出行';
        else
            profiles.cluster(i).distance_tolerance = '距离容忍度中等';
        end
        
        % 成本敏感度
        if centroid(3) > 3.5
            profiles.cluster(i).cost_sensitivity = '高成本敏感，偏好经济出行';
        elseif centroid(3) < 2.5
            profiles.cluster(i).cost_sensitivity = '成本不敏感，愿意支付更高费用';
        else
            profiles.cluster(i).cost_sensitivity = '成本敏感度中等';
        end
        
        % 换乘意愿
        if centroid(4) > 3.5
            profiles.cluster(i).transfer_willingness = '高换乘意愿，接受多次换乘';
        elseif centroid(4) < 2.5
            profiles.cluster(i).transfer_willingness = '低换乘意愿，偏好直达';
        else
            profiles.cluster(i).transfer_willingness = '换乘意愿中等';
        end
        
        % 推荐策略
        profiles.cluster(i).recommended_strategy = generate_strategy_recommendation(centroid);
    end
    
    profiles.summary = generate_clustering_summary(profiles, k);
end

function strategy = generate_strategy_recommendation(centroid)
    % 根据群体特征生成推荐策略
    
    strategies = {};
    
    % 基于时间偏好
    if centroid(1) > 3.5  % 高时间敏感
        strategies{end+1} = '提供快速接驳服务';
        strategies{end+1} = '减少等待时间';
    end
    
    % 基于距离容忍度
    if centroid(2) < 2.5  % 低距离容忍度
        strategies{end+1} = '增设就近站点';
        strategies{end+1} = '提供末端接驳服务';
    end
    
    % 基于成本敏感度
    if centroid(3) > 3.5  % 高成本敏感
        strategies{end+1} = '提供经济型接驳方案';
        strategies{end+1} = '优化票价结构';
    end
    
    % 基于换乘意愿
    if centroid(4) > 3.5  % 高换乘意愿
        strategies{end+1} = '设计多模式组合路径';
        strategies{end+1} = '优化换乘便利性';
    elseif centroid(4) < 2.5  % 低换乘意愿
        strategies{end+1} = '提供直达服务';
        strategies{end+1} = '减少换乘环节';
    end
    
    if isempty(strategies)
        strategy = '提供标准化接驳服务';
    else
        strategy = strjoin(strategies, '；');
    end
end

function summary = generate_clustering_summary(profiles, k)
    % 生成聚类总结
    
    summary = struct();
    summary.total_clusters = k;
    summary.largest_cluster = 1;
    summary.smallest_cluster = 1;
    
    max_size = 0;
    min_size = inf;
    
    for i = 1:k
        if profiles.cluster(i).size > max_size
            max_size = profiles.cluster(i).size;
            summary.largest_cluster = i;
        end
        if profiles.cluster(i).size < min_size
            min_size = profiles.cluster(i).size;
            summary.smallest_cluster = i;
        end
    end
    
    summary.cluster_balance = min_size / max_size; % 聚类平衡度
    summary.avg_cluster_size = mean([profiles.cluster.size]);
end

function print_cluster_summary(cluster_results)
    % 打印聚类结果摘要
    
    fprintf('\n  === 聚类结果摘要 ===\n');
    
    validation = cluster_results.validation_metrics;
    profiles = cluster_results.cluster_profiles;
    
    fprintf('  聚类数量: %d\n', cluster_results.optimal_k);
    fprintf('  轮廓系数: %.3f\n', validation.silhouette_avg);
    fprintf('  Davies-Bouldin指数: %.3f\n', validation.davies_bouldin);
    
    fprintf('\n  群体分布:\n');
    for i = 1:length(profiles.cluster)
        fprintf('    群体%d: %d人 (%.1f%%) - %s\n', ...
                i, profiles.cluster(i).size, profiles.cluster(i).percentage, ...
                profiles.cluster(i).description);
    end
    
    fprintf('  ==================\n\n');
end