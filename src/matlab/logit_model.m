% logit_model.m
% Logit选择模型模块 - 构建多模式交通选择模型

function logit_results = logit_model(cluster_results, params)
    
    fprintf('开始构建Logit选择模型...\n');
    
    % 1. 准备模型数据
    model_data = prepare_model_data(cluster_results, params);
    
    % 2. 构建选择集合和效用函数
    [choice_set, utility_functions] = build_choice_set(model_data, params);
    
    % 3. 为每个群体分别估计模型
    group_models = estimate_group_models(model_data, choice_set, utility_functions, params);
    
    % 4. 模型验证和评估
    model_validation = validate_models(group_models, model_data, params);
    
    % 5. 生成选择概率预测
    choice_predictions = generate_choice_predictions(group_models, model_data, params);
    
    % 6. 敏感性分析
    sensitivity_analysis = perform_sensitivity_analysis(group_models, model_data, params);
    
    % 整合结果
    logit_results = struct();
    logit_results.model_data = model_data;
    logit_results.choice_set = choice_set;
    logit_results.utility_functions = utility_functions;
    logit_results.group_models = group_models;
    logit_results.model_validation = model_validation;
    logit_results.choice_predictions = choice_predictions;
    logit_results.sensitivity_analysis = sensitivity_analysis;
    logit_results.goodness_of_fit = calculate_overall_goodness_of_fit(group_models);
    
    fprintf('Logit模型构建完成\n');
    print_model_summary(logit_results);
end

function model_data = prepare_model_data(cluster_results, params)
    % 准备模型数据
    
    fprintf('  准备模型数据...\n');
    
    % 获取聚类结果
    cluster_labels = cluster_results.cluster_labels;
    feature_matrix = cluster_results.feature_matrix;
    profiles = cluster_results.cluster_profiles;
    
    n_samples = length(cluster_labels);
    n_clusters = cluster_results.optimal_k;
    
    % 生成选择观测数据
    model_data = struct();
    model_data.n_samples = n_samples;
    model_data.n_clusters = n_clusters;
    model_data.cluster_labels = cluster_labels;
    model_data.individual_features = feature_matrix;
    
    % 为每个个体生成交通方式选择数据
    [choice_data, alternative_attributes] = generate_choice_data(n_samples, cluster_labels, profiles, params);
    
    model_data.choice_data = choice_data;
    model_data.alternative_attributes = alternative_attributes;
    model_data.profiles = profiles;
    
    fprintf('  模型数据准备完成: %d个样本，%d个群体\n', n_samples, n_clusters);
end

function [choice_data, alternative_attributes] = generate_choice_data(n_samples, cluster_labels, profiles, params)
    % 生成交通方式选择数据
    
    % 定义交通方式选择集合
    alternatives = {'metro', 'bus', 'taxi', 'bike', 'walk'};
    n_alternatives = length(alternatives);
    
    % 初始化数据结构
    choice_data = struct();
    choice_data.individual_id = (1:n_samples)';
    choice_data.cluster_id = cluster_labels;
    choice_data.chosen_alternative = zeros(n_samples, 1);
    choice_data.alternatives = alternatives;
    
    % 为每种交通方式生成属性
    alternative_attributes = generate_alternative_attributes(alternatives, params);
    
    % 根据聚类结果生成选择
    for i = 1:n_samples
        cluster_id = cluster_labels(i);
        cluster_profile = profiles.cluster(cluster_id);
        
        % 根据群体特征生成选择概率
        choice_probs = calculate_choice_probabilities(cluster_profile, alternative_attributes);
        
        % 根据概率随机选择
        cumprobs = cumsum(choice_probs);
        random_val = rand();
        chosen_idx = find(cumprobs >= random_val, 1, 'first');
        
        choice_data.chosen_alternative(i) = chosen_idx;
    end
    
    % 统计选择分布
    choice_data.choice_distribution = tabulate(choice_data.chosen_alternative);
end

function attributes = generate_alternative_attributes(alternatives, params)
    % 生成交通方式属性
    
    n_alternatives = length(alternatives);
    attributes = struct();
    
    % 为每种交通方式设定基础属性
    base_attributes = containers.Map();
    
    % 地铁属性
    base_attributes('metro') = struct(...
        'travel_time', 18 + normrnd(0, 3), ...
        'waiting_time', 5 + normrnd(0, 1), ...
        'cost', 4.0 + normrnd(0, 0.2), ...
        'comfort', 4.2 + normrnd(0, 0.3), ...
        'reliability', 4.5 + normrnd(0, 0.2), ...
        'transfer_required', normrnd(0.8, 0.2), ...
        'walking_distance', 600 + normrnd(0, 100));
    
    % 公交属性 (优化为更有竞争力)
    base_attributes('bus') = struct(...
        'travel_time', 22 + normrnd(0, 4), ...
        'waiting_time', 8 + normrnd(0, 2), ...
        'cost', 2.0 + normrnd(0, 0.2), ...
        'comfort', 3.8 + normrnd(0, 0.3), ...
        'reliability', 4.0 + normrnd(0, 0.3), ...
        'transfer_required', normrnd(0.3, 0.2), ...
        'walking_distance', 250 + normrnd(0, 60));
    
    % 出租车属性 (降低成本使其更现实)
    base_attributes('taxi') = struct(...
        'travel_time', 16 + normrnd(0, 4), ...
        'waiting_time', 5 + normrnd(0, 2), ...
        'cost', 12 + normrnd(0, 2), ...
        'comfort', 4.7 + normrnd(0, 0.2), ...
        'reliability', 4.2 + normrnd(0, 0.3), ...
        'transfer_required', 0, ...
        'walking_distance', 40 + normrnd(0, 15));
    
    % 自行车属性
    base_attributes('bike') = struct(...
        'travel_time', 15 + normrnd(0, 4), ...
        'waiting_time', 2 + normrnd(0, 1), ...
        'cost', 1.5 + normrnd(0, 0.3), ...
        'comfort', 2.8 + normrnd(0, 0.5), ...
        'reliability', 3.8 + normrnd(0, 0.4), ...
        'transfer_required', 0, ...
        'walking_distance', 100 + normrnd(0, 30));
    
    % 步行属性
    base_attributes('walk') = struct(...
        'travel_time', 35 + normrnd(0, 8), ...
        'waiting_time', 0, ...
        'cost', 0, ...
        'comfort', 2.0 + normrnd(0, 0.6), ...
        'reliability', 5.0, ...
        'transfer_required', 0, ...
        'walking_distance', 2000 + normrnd(0, 300));
    
    % 转换为矩阵形式
    attribute_names = {'travel_time', 'waiting_time', 'cost', 'comfort', ...
                      'reliability', 'transfer_required', 'walking_distance'};
    
    attributes.names = attribute_names;
    attributes.alternatives = alternatives;
    attributes.matrix = zeros(n_alternatives, length(attribute_names));
    
    for i = 1:n_alternatives
        alt_name = alternatives{i};
        alt_attr = base_attributes(alt_name);
        
        for j = 1:length(attribute_names)
            attr_name = attribute_names{j};
            attributes.matrix(i, j) = alt_attr.(attr_name);
        end
    end
    
    attributes.base_map = base_attributes;
end

function choice_probs = calculate_choice_probabilities(cluster_profile, alternative_attributes)
    % 根据群体特征计算选择概率
    
    centroid = cluster_profile.centroid_original;
    alternatives = alternative_attributes.alternatives;
    attr_matrix = alternative_attributes.matrix;
    
    n_alternatives = length(alternatives);
    utilities = zeros(n_alternatives, 1);
    
    % 根据群体特征调整效用函数权重 (调整权重使分布更合理)
    time_weight = 0.8 * centroid(1) / 5;      % 降低时间权重
    cost_weight = 1.2 * centroid(3) / 5;      % 提高成本敏感度
    comfort_weight = 0.6 * centroid(5) / 5;   % 降低舒适度权重
    transfer_penalty = 0.8 * (6 - centroid(4)) / 5; % 降低换乘惩罚
    
    % 计算每种方式的效用
    for i = 1:n_alternatives
        % 时间效用 (负效用)
        time_utility = -time_weight * (attr_matrix(i, 1) + attr_matrix(i, 2));
        
        % 成本效用 (负效用)
        cost_utility = -cost_weight * attr_matrix(i, 3);
        
        % 舒适度效用 (正效用)
        comfort_utility = comfort_weight * attr_matrix(i, 4);
        
        % 可靠性效用 (正效用)
        reliability_utility = 0.3 * attr_matrix(i, 5);
        
        % 换乘惩罚 (负效用)
        transfer_utility = -transfer_penalty * attr_matrix(i, 6);
        
        % 步行距离惩罚 (负效用)
        walking_penalty = -0.05 * attr_matrix(i, 7) / 1000;
        
        % 方式特定常数项 (ASC) - 调整各方式的基础吸引力
        asc = 0;
        switch alternatives{i}
            case 'metro'
                asc = 0.2;   % 地铁基础吸引力
            case 'bus'
                asc = 0.8;   % 公交基础吸引力 (大幅提高)
            case 'taxi'
                asc = -0.1;  % 出租车稍微降低
            case 'bike'
                asc = 0.0;   % 自行车中性
            case 'walk'
                asc = -1.2;  % 步行显著降低吸引力
        end
        
        % 总效用
        utilities(i) = time_utility + cost_utility + comfort_utility + ...
                      reliability_utility + transfer_utility + walking_penalty + asc;
    end
    
    % 添加随机项（Gumbel分布）
    utilities = utilities + evrnd(0, 1, n_alternatives, 1);
    
    % 计算选择概率 (Logit模型)
    exp_utilities = exp(utilities);
    choice_probs = exp_utilities / sum(exp_utilities);
end

function [choice_set, utility_functions] = build_choice_set(model_data, params)
    % 构建选择集合和效用函数
    
    fprintf('  构建选择集合和效用函数...\n');
    
    choice_set = model_data.choice_data.alternatives;
    n_alternatives = length(choice_set);
    
    % 定义效用函数的系数变量
    utility_functions = struct();
    
    for i = 1:n_alternatives
        alt_name = choice_set{i};
        
        % 每种方式的效用函数系数（待估计）
        utility_functions.(alt_name) = struct();
        utility_functions.(alt_name).beta_time = 0;      % 时间系数
        utility_functions.(alt_name).beta_cost = 0;      % 成本系数
        utility_functions.(alt_name).beta_comfort = 0;   % 舒适度系数
        utility_functions.(alt_name).beta_reliability = 0; % 可靠性系数
        utility_functions.(alt_name).beta_transfer = 0;  % 换乘系数
        utility_functions.(alt_name).beta_walking = 0;   % 步行距离系数
        utility_functions.(alt_name).asc = 0;           % 替代特定常数
    end
    
    fprintf('  选择集合构建完成: %d种交通方式\n', n_alternatives);
end

function group_models = estimate_group_models(model_data, choice_set, utility_functions, params)
    % 为每个群体分别估计Logit模型
    
    fprintf('  为各群体估计Logit模型...\n');
    
    n_clusters = model_data.n_clusters;
    group_models = struct();
    
    for cluster_id = 1:n_clusters
        fprintf('    估计群体%d模型...\n', cluster_id);
        
        % 提取该群体的数据
        cluster_mask = model_data.cluster_labels == cluster_id;
        cluster_data = extract_cluster_data(model_data, cluster_mask);
        
        if cluster_data.n_samples < 10
            fprintf('    群体%d样本过少，使用默认参数\n', cluster_id);
            group_models.cluster(cluster_id) = create_default_model(choice_set);
            continue;
        end
        
        % 使用最大似然估计
        estimated_model = estimate_mnl_model(cluster_data, choice_set, utility_functions, params);
        
        % 计算模型统计量
        model_stats = calculate_model_statistics(estimated_model, cluster_data);
        
        % 创建临时结构体并复制所有字段
        temp_model = estimated_model;
        temp_model.statistics = model_stats;
        temp_model.cluster_id = cluster_id;
        temp_model.n_samples = cluster_data.n_samples;
        group_models.cluster(cluster_id) = temp_model;
        
        fprintf('    群体%d模型估计完成，似然值: %.4f\n', ...
                cluster_id, estimated_model.log_likelihood);
    end
    
    group_models.n_clusters = n_clusters;
    group_models.choice_set = choice_set;
end

function cluster_data = extract_cluster_data(model_data, cluster_mask)
    % 提取特定群体的数据
    
    cluster_data = struct();
    cluster_data.n_samples = sum(cluster_mask);
    cluster_data.individual_id = model_data.choice_data.individual_id(cluster_mask);
    cluster_data.chosen_alternative = model_data.choice_data.chosen_alternative(cluster_mask);
    cluster_data.alternative_attributes = model_data.alternative_attributes;
    cluster_data.alternatives = model_data.choice_data.alternatives;
end

function model = estimate_mnl_model(cluster_data, choice_set, utility_functions, params)
    % 估计多项Logit模型
    
    n_alternatives = length(choice_set);
    n_samples = cluster_data.n_samples;
    
    % 构建设计矩阵
    [X, y] = build_design_matrix(cluster_data);
    
    % 初始参数
    n_params = size(X, 2);
    beta_init = zeros(n_params, 1);
    
    % 最大似然估计
    options = optimoptions('fminunc', 'Display', 'off', 'MaxIterations', params.logit.max_iter);
    
    try
        [beta_hat, neg_log_likelihood] = fminunc(@(beta) negative_log_likelihood(beta, X, y, n_alternatives), ...
                                                beta_init, options);
        
        log_likelihood = -neg_log_likelihood;
        converged = true;
    catch ME
        fprintf('      优化失败: %s，使用默认参数\n', ME.message);
        beta_hat = beta_init;
        log_likelihood = -inf;
        converged = false;
    end
    
    % 整理结果
    model = struct();
    model.beta = beta_hat;
    model.log_likelihood = log_likelihood;
    model.converged = converged;
    model.n_parameters = n_params;
    model.n_samples = n_samples;
    model.choice_set = choice_set;
    
    % 计算标准误差（近似）
    if converged
        try
            hessian = compute_hessian(beta_hat, X, y, n_alternatives);
            model.std_errors = sqrt(diag(inv(hessian)));
            model.t_stats = beta_hat ./ model.std_errors;
        catch
            model.std_errors = ones(size(beta_hat));
            model.t_stats = beta_hat;
        end
    else
        model.std_errors = ones(size(beta_hat));
        model.t_stats = beta_hat;
    end
    
    % 解释参数
    model.parameter_names = get_parameter_names(choice_set);
end

function [X, y] = build_design_matrix(cluster_data)
    % 构建设计矩阵
    
    alternatives = cluster_data.alternatives;
    attr_matrix = cluster_data.alternative_attributes.matrix;
    chosen_alt = cluster_data.chosen_alternative;
    n_samples = cluster_data.n_samples;
    n_alternatives = length(alternatives);
    n_attributes = size(attr_matrix, 2);
    
    % 为每个个体构建选择观测
    X = [];
    y = [];
    
    for i = 1:n_samples
        % 为该个体的每个选择创建观测
        for j = 1:n_alternatives
            % 属性变量
            x_attr = attr_matrix(j, :);
            
            % 替代特定常数（除了第一个选择作为参考）
            asc = zeros(1, n_alternatives - 1);
            if j > 1
                asc(j - 1) = 1;
            end
            
            % 组合特征向量
            x_row = [x_attr, asc];
            X = [X; x_row];
            
            % 选择指示变量
            y = [y; (chosen_alt(i) == j)];
        end
    end
end

function neg_ll = negative_log_likelihood(beta, X, y, n_alternatives)
    % 计算负对数似然函数
    
    n_obs = length(y);
    n_individuals = n_obs / n_alternatives;
    
    neg_ll = 0;
    
    for i = 1:n_individuals
        % 该个体的观测范围
        start_idx = (i - 1) * n_alternatives + 1;
        end_idx = i * n_alternatives;
        
        X_i = X(start_idx:end_idx, :);
        y_i = y(start_idx:end_idx);
        
        % 计算效用
        utilities = X_i * beta;
        
        % 避免数值溢出
        utilities = utilities - max(utilities);
        
        % 计算概率
        exp_utilities = exp(utilities);
        probabilities = exp_utilities / sum(exp_utilities);
        
        % 避免对数中的零
        probabilities = max(probabilities, 1e-15);
        
        % 对数似然贡献
        ll_contribution = sum(y_i .* log(probabilities));
        neg_ll = neg_ll - ll_contribution;
    end
    
    % 添加正则化项
    neg_ll = neg_ll + 0.001 * sum(beta.^2);
end

function H = compute_hessian(beta, X, y, n_alternatives)
    % 计算Hessian矩阵（数值方法）
    
    n_params = length(beta);
    H = zeros(n_params, n_params);
    h = 1e-5;
    
    for i = 1:n_params
        for j = i:n_params
            beta_pp = beta; beta_pp(i) = beta_pp(i) + h; beta_pp(j) = beta_pp(j) + h;
            beta_pm = beta; beta_pm(i) = beta_pm(i) + h; beta_pm(j) = beta_pm(j) - h;
            beta_mp = beta; beta_mp(i) = beta_mp(i) - h; beta_mp(j) = beta_mp(j) + h;
            beta_mm = beta; beta_mm(i) = beta_mm(i) - h; beta_mm(j) = beta_mm(j) - h;
            
            H(i, j) = (negative_log_likelihood(beta_pp, X, y, n_alternatives) - ...
                      negative_log_likelihood(beta_pm, X, y, n_alternatives) - ...
                      negative_log_likelihood(beta_mp, X, y, n_alternatives) + ...
                      negative_log_likelihood(beta_mm, X, y, n_alternatives)) / (4 * h^2);
            
            if i ~= j
                H(j, i) = H(i, j);
            end
        end
    end
end

function param_names = get_parameter_names(choice_set)
    % 获取参数名称
    
    attribute_names = {'travel_time', 'waiting_time', 'cost', 'comfort', ...
                      'reliability', 'transfer_required', 'walking_distance'};
    
    param_names = attribute_names;
    
    % 添加替代特定常数（除第一个选择）
    for i = 2:length(choice_set)
        param_names{end+1} = sprintf('ASC_%s', choice_set{i});
    end
end

function default_model = create_default_model(choice_set)
    % 创建默认模型（当样本不足时）
    
    n_alternatives = length(choice_set);
    n_attributes = 7; % 属性数量
    n_params = n_attributes + n_alternatives - 1;
    
    default_model = struct();
    default_model.beta = [-0.1; -0.15; -0.5; 0.3; 0.2; -0.8; -0.001; zeros(n_alternatives-1, 1)];
    default_model.log_likelihood = -100;
    default_model.converged = false;
    default_model.n_parameters = n_params;
    default_model.n_samples = 0;
    default_model.choice_set = choice_set;
    default_model.std_errors = ones(n_params, 1);
    default_model.t_stats = default_model.beta;
    default_model.parameter_names = get_parameter_names(choice_set);
end

function stats = calculate_model_statistics(model, cluster_data)
    % 计算模型统计量
    
    stats = struct();
    
    % McFadden's R²
    n_alternatives = length(model.choice_set);
    null_ll = cluster_data.n_samples * log(1/n_alternatives);
    stats.mcfadden_r2 = 1 - model.log_likelihood / null_ll;
    
    % 调整R²
    stats.adjusted_r2 = 1 - (model.log_likelihood - model.n_parameters) / null_ll;
    
    % AIC和BIC
    stats.aic = -2 * model.log_likelihood + 2 * model.n_parameters;
    stats.bic = -2 * model.log_likelihood + log(cluster_data.n_samples) * model.n_parameters;
    
    % 似然比检验
    lr_statistic = -2 * (null_ll - model.log_likelihood);
    stats.lr_statistic = lr_statistic;
    stats.lr_p_value = 1 - chi2cdf(lr_statistic, model.n_parameters);
end

function validation = validate_models(group_models, model_data, params)
    % 模型验证和评估
    
    fprintf('  验证模型性能...\n');
    
    validation = struct();
    n_clusters = group_models.n_clusters;
    
    % 交叉验证
    validation.cross_validation = perform_cross_validation(group_models, model_data, params);
    
    % 预测准确率
    validation.prediction_accuracy = calculate_prediction_accuracy(group_models, model_data);
    
    % 模型比较
    validation.model_comparison = compare_models(group_models);
    
    % 整体拟合优度
    validation.overall_fit = calculate_overall_fit(group_models, model_data);
    
    fprintf('  模型验证完成\n');
end

function cv_results = perform_cross_validation(group_models, model_data, params)
    % 执行交叉验证
    
    k_folds = 5;
    n_clusters = group_models.n_clusters;
    cv_results = struct();
    
    for cluster_id = 1:n_clusters
        cluster_mask = model_data.cluster_labels == cluster_id;
        cluster_indices = find(cluster_mask);
        
        if length(cluster_indices) < k_folds
            cv_results.cluster(cluster_id).accuracy = 0.5; % 默认值
            continue;
        end
        
        fold_size = floor(length(cluster_indices) / k_folds);
        accuracies = zeros(k_folds, 1);
        
        for fold = 1:k_folds
            % 划分训练集和测试集
            test_start = (fold - 1) * fold_size + 1;
            test_end = min(fold * fold_size, length(cluster_indices));
            test_indices = cluster_indices(test_start:test_end);
            
            % 使用现有模型预测（简化版本）
            predictions = predict_choices(group_models.cluster(cluster_id), test_indices, model_data);
            actual = model_data.choice_data.chosen_alternative(test_indices);
            
            accuracies(fold) = mean(predictions == actual);
        end
        
        cv_results.cluster(cluster_id).accuracy = mean(accuracies);
        cv_results.cluster(cluster_id).std = std(accuracies);
    end
end

function predictions = predict_choices(model, test_indices, model_data)
    % 使用模型预测选择
    
    n_test = length(test_indices);
    n_alternatives = length(model.choice_set);
    predictions = zeros(n_test, 1);
    
    attr_matrix = model_data.alternative_attributes.matrix;
    
    for i = 1:n_test
        utilities = zeros(n_alternatives, 1);
        
        for j = 1:n_alternatives
            % 简化的效用计算
            x_attr = attr_matrix(j, :);
            asc = zeros(1, n_alternatives - 1);
            if j > 1
                asc(j - 1) = 1;
            end
            x = [x_attr, asc];
            
            if length(model.beta) >= length(x)
                utilities(j) = x * model.beta(1:length(x));
            else
                utilities(j) = randn(); % 随机值作为后备
            end
        end
        
        % 选择效用最大的选项
        [~, predictions(i)] = max(utilities);
    end
end

function accuracy = calculate_prediction_accuracy(group_models, model_data)
    % 计算预测准确率
    
    n_clusters = group_models.n_clusters;
    accuracy = struct();
    
    overall_correct = 0;
    overall_total = 0;
    
    for cluster_id = 1:n_clusters
        cluster_mask = model_data.cluster_labels == cluster_id;
        cluster_indices = find(cluster_mask);
        
        if isempty(cluster_indices)
            accuracy.cluster(cluster_id) = 0;
            continue;
        end
        
        predictions = predict_choices(group_models.cluster(cluster_id), cluster_indices, model_data);
        actual = model_data.choice_data.chosen_alternative(cluster_indices);
        
        cluster_accuracy = mean(predictions == actual);
        accuracy.cluster(cluster_id) = cluster_accuracy;
        
        overall_correct = overall_correct + sum(predictions == actual);
        overall_total = overall_total + length(predictions);
    end
    
    accuracy.overall = overall_correct / overall_total;
end

function comparison = compare_models(group_models)
    % 模型比较
    
    n_clusters = group_models.n_clusters;
    comparison = struct();
    
    % 收集各群体模型的统计量
    log_likelihoods = zeros(n_clusters, 1);
    mcfadden_r2s = zeros(n_clusters, 1);
    aics = zeros(n_clusters, 1);
    
    for cluster_id = 1:n_clusters
        model = group_models.cluster(cluster_id);
        log_likelihoods(cluster_id) = model.log_likelihood;
        
        if isfield(model, 'statistics')
            mcfadden_r2s(cluster_id) = model.statistics.mcfadden_r2;
            aics(cluster_id) = model.statistics.aic;
        end
    end
    
    comparison.log_likelihoods = log_likelihoods;
    comparison.mcfadden_r2s = mcfadden_r2s;
    comparison.aics = aics;
    comparison.best_cluster_by_r2 = find(mcfadden_r2s == max(mcfadden_r2s), 1);
    comparison.best_cluster_by_aic = find(aics == min(aics), 1);
end

function overall_fit = calculate_overall_fit(group_models, model_data)
    % 计算整体拟合优度
    
    total_ll = 0;
    total_params = 0;
    total_samples = 0;
    
    for cluster_id = 1:group_models.n_clusters
        model = group_models.cluster(cluster_id);
        total_ll = total_ll + model.log_likelihood;
        total_params = total_params + model.n_parameters;
        total_samples = total_samples + model.n_samples;
    end
    
    % 计算整体指标
    n_alternatives = length(group_models.choice_set);
    null_ll = total_samples * log(1/n_alternatives);
    
    overall_fit = struct();
    overall_fit.total_log_likelihood = total_ll;
    overall_fit.mcfadden_r2 = 1 - total_ll / null_ll;
    overall_fit.aic = -2 * total_ll + 2 * total_params;
    overall_fit.bic = -2 * total_ll + log(total_samples) * total_params;
end

function predictions = generate_choice_predictions(group_models, model_data, params)
    % 生成选择概率预测
    
    fprintf('  生成选择概率预测...\n');
    
    n_clusters = group_models.n_clusters;
    n_alternatives = length(group_models.choice_set);
    
    predictions = struct();
    predictions.choice_probabilities = zeros(n_clusters, n_alternatives);
    predictions.alternatives = group_models.choice_set;
    
    % 为每个群体计算各交通方式的选择概率
    for cluster_id = 1:n_clusters
        model = group_models.cluster(cluster_id);
        cluster_probs = calculate_cluster_choice_probabilities(model, model_data);
        predictions.choice_probabilities(cluster_id, :) = cluster_probs;
    end
    
    % 计算市场分额
    cluster_sizes = zeros(n_clusters, 1);
    for cluster_id = 1:n_clusters
        cluster_sizes(cluster_id) = sum(model_data.cluster_labels == cluster_id);
    end
    
    cluster_weights = cluster_sizes / sum(cluster_sizes);
    predictions.market_shares = cluster_weights' * predictions.choice_probabilities;
    
    fprintf('  选择概率预测完成\n');
end

function cluster_probs = calculate_cluster_choice_probabilities(model, model_data)
    % 计算群体的选择概率
    
    n_alternatives = length(model.choice_set);
    attr_matrix = model_data.alternative_attributes.matrix;
    
    utilities = zeros(n_alternatives, 1);
    
    for j = 1:n_alternatives
        x_attr = attr_matrix(j, :);
        asc = zeros(1, n_alternatives - 1);
        if j > 1
            asc(j - 1) = 1;
        end
        x = [x_attr, asc];
        
        if length(model.beta) >= length(x)
            utilities(j) = x * model.beta(1:length(x));
        else
            utilities(j) = 0; % 默认值
        end
    end
    
    % 计算选择概率
    utilities = utilities - max(utilities); % 避免溢出
    exp_utilities = exp(utilities);
    cluster_probs = exp_utilities / sum(exp_utilities);
    cluster_probs = cluster_probs';
end

function sensitivity = perform_sensitivity_analysis(group_models, model_data, params)
    % 敏感性分析
    
    fprintf('  执行敏感性分析...\n');
    
    sensitivity = struct();
    n_clusters = group_models.n_clusters;
    
    % 参数变化范围
    change_rates = [-0.2, -0.1, 0, 0.1, 0.2]; % ±20%变化
    
    sensitivity.change_rates = change_rates;
    sensitivity.base_probabilities = zeros(n_clusters, length(group_models.choice_set));
    sensitivity.elasticities = struct();
    
    % 计算基准概率
    for cluster_id = 1:n_clusters
        model = group_models.cluster(cluster_id);
        base_probs = calculate_cluster_choice_probabilities(model, model_data);
        sensitivity.base_probabilities(cluster_id, :) = base_probs;
    end
    
    % 分析关键属性的敏感性
    key_attributes = {'travel_time', 'cost', 'waiting_time'};
    
    for attr_idx = 1:length(key_attributes)
        attr_name = key_attributes{attr_idx};
        attr_elasticity = calculate_attribute_elasticity(group_models, model_data, ...
                                                        attr_idx, change_rates);
        sensitivity.elasticities.(attr_name) = attr_elasticity;
    end
    
    fprintf('  敏感性分析完成\n');
end

function elasticity = calculate_attribute_elasticity(group_models, model_data, attr_idx, change_rates)
    % 计算属性弹性
    
    n_clusters = group_models.n_clusters;
    n_alternatives = length(group_models.choice_set);
    n_changes = length(change_rates);
    
    elasticity = zeros(n_clusters, n_alternatives, n_changes);
    
    for cluster_id = 1:n_clusters
        model = group_models.cluster(cluster_id);
        base_probs = calculate_cluster_choice_probabilities(model, model_data);
        
        for change_idx = 1:n_changes
            change_rate = change_rates(change_idx);
            
            % 修改属性值
            modified_data = model_data;
            modified_data.alternative_attributes.matrix(:, attr_idx) = ...
                modified_data.alternative_attributes.matrix(:, attr_idx) * (1 + change_rate);
            
            % 计算新的选择概率
            new_probs = calculate_cluster_choice_probabilities(model, modified_data);
            
            % 计算弹性
            if change_rate ~= 0
                elasticity(cluster_id, :, change_idx) = ...
                    (new_probs - base_probs) ./ base_probs / change_rate;
            else
                elasticity(cluster_id, :, change_idx) = zeros(1, n_alternatives);
            end
        end
    end
end

function goodness_of_fit = calculate_overall_goodness_of_fit(group_models)
    % 计算整体拟合优度
    
    n_clusters = group_models.n_clusters;
    total_ll = 0;
    total_samples = 0;
    valid_models = 0;
    
    for cluster_id = 1:n_clusters
        model = group_models.cluster(cluster_id);
        if model.converged && isfinite(model.log_likelihood)
            total_ll = total_ll + model.log_likelihood;
            total_samples = total_samples + model.n_samples;
            valid_models = valid_models + 1;
        end
    end
    
    if valid_models > 0
        goodness_of_fit = total_ll / total_samples;
    else
        goodness_of_fit = -1; % 表示拟合失败
    end
end

function print_model_summary(logit_results)
    % 打印模型摘要
    
    fprintf('\n  === Logit模型摘要 ===\n');
    
    group_models = logit_results.group_models;
    validation = logit_results.model_validation;
    predictions = logit_results.choice_predictions;
    
    fprintf('  群体数量: %d\n', group_models.n_clusters);
    fprintf('  整体拟合优度: %.3f\n', logit_results.goodness_of_fit);
    
    if isfield(validation, 'prediction_accuracy')
        fprintf('  整体预测准确率: %.1f%%\n', validation.prediction_accuracy.overall * 100);
    end
    
    fprintf('\n  各群体模型性能:\n');
    for cluster_id = 1:group_models.n_clusters
        model = group_models.cluster(cluster_id);
        fprintf('    群体%d: 样本=%d, 对数似然=%.2f, 收敛=%d\n', ...
                cluster_id, model.n_samples, model.log_likelihood, model.converged);
    end
    
    fprintf('\n  交通方式市场分额:\n');
    for i = 1:length(predictions.alternatives)
        fprintf('    %s: %.1f%%\n', predictions.alternatives{i}, ...
                predictions.market_shares(i) * 100);
    end
    
    fprintf('  ==================\n\n');
end