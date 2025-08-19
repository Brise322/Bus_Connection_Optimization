% simulated_annealing.m
% 模拟退火算法实现 - 精调遗传算法得到的解

function sa_results = simulated_annealing(initial_solution, problem_def, params, obj_func)
    
    fprintf('    开始模拟退火精调...\n');
    
    % 初始化SA参数
    sa_params = setup_sa_parameters(params);
    
    % 初始化
    current_solution = initial_solution;
    current_objective = obj_func(current_solution, problem_def);
    
    best_solution = current_solution;
    best_objective = current_objective;
    
    % 记录历史
    max_iterations = sa_params.max_iterations;
    objective_history = zeros(max_iterations, 1);
    temperature_history = zeros(max_iterations, 1);
    acceptance_history = zeros(max_iterations, 1);
    
    % 初始温度
    current_temperature = sa_params.initial_temperature;
    
    fprintf('    初始解目标值: %.4f\n', current_objective);
    
    % 主循环
    iteration = 1;
    acceptance_count = 0;
    
    while iteration <= max_iterations && current_temperature > sa_params.final_temperature
        
        % 马尔可夫链内循环
        markov_accepted = 0;
        markov_total = sa_params.markov_length;
        
        for markov_step = 1:markov_total
            
            % 生成邻域解
            neighbor_solution = generate_neighbor(current_solution, current_temperature, problem_def, sa_params);
            
            % 修复解
            neighbor_solution = repair_sa_solution(neighbor_solution, problem_def);
            
            % 评估邻域解
            neighbor_objective = obj_func(neighbor_solution, problem_def);
            
            % 计算目标函数差值
            delta = neighbor_objective - current_objective;
            
            % 接受准则
            accept = false;
            if delta <= 0
                % 更优解，直接接受
                accept = true;
            else
                % 较差解，按概率接受
                probability = exp(-delta / current_temperature);
                if rand() < probability
                    accept = true;
                end
            end
            
            % 更新解
            if accept
                current_solution = neighbor_solution;
                current_objective = neighbor_objective;
                markov_accepted = markov_accepted + 1;
                acceptance_count = acceptance_count + 1;
                
                % 更新最优解
                if current_objective < best_objective
                    best_solution = current_solution;
                    best_objective = current_objective;
                end
            end
        end
        
        % 记录历史
        objective_history(iteration) = current_objective;
        temperature_history(iteration) = current_temperature;
        acceptance_history(iteration) = markov_accepted / markov_total;
        
        % 温度更新
        current_temperature = update_temperature(current_temperature, iteration, sa_params);
        
        % 输出进度
        if mod(iteration, 100) == 0 || iteration == 1
            fprintf('    第%d轮: T=%.4f, 当前=%.4f, 最优=%.4f, 接受率=%.2f%%\n', ...
                    iteration, current_temperature, current_objective, best_objective, ...
                    acceptance_history(iteration) * 100);
        end
        
        % 自适应调整
        if mod(iteration, 50) == 0
            sa_params = adaptive_parameter_adjustment(sa_params, acceptance_history, iteration);
        end
        
        iteration = iteration + 1;
    end
    
    final_iteration = iteration - 1;
    
    % 整理结果
    sa_results = struct();
    sa_results.best_solution = best_solution;
    sa_results.best_objective = best_objective;
    sa_results.initial_objective = obj_func(initial_solution, problem_def);
    sa_results.improvement = sa_results.initial_objective - best_objective;
    sa_results.improvement_percentage = (sa_results.improvement / sa_results.initial_objective) * 100;
    sa_results.final_temperature = current_temperature;
    sa_results.iterations = final_iteration;
    sa_results.total_acceptances = acceptance_count;
    sa_results.final_acceptance_rate = acceptance_count / (final_iteration * sa_params.markov_length);
    
    % 历史记录
    sa_results.objective_history = objective_history(1:final_iteration);
    sa_results.temperature_history = temperature_history(1:final_iteration);
    sa_results.acceptance_history = acceptance_history(1:final_iteration);
    
    % 收敛信息
    sa_results.convergence_info = analyze_convergence(sa_results);
    
    fprintf('    模拟退火完成，改善: %.4f (%.2f%%)\n', ...
            sa_results.improvement, sa_results.improvement_percentage);
end

function sa_params = setup_sa_parameters(params)
    % 设置模拟退火参数
    
    sa_params = struct();
    
    % 基础参数
    sa_params.initial_temperature = params.sa.initial_temp;
    sa_params.final_temperature = params.sa.final_temp;
    sa_params.cooling_rate = params.sa.cooling_rate;
    sa_params.markov_length = params.sa.markov_length;
    sa_params.max_iterations = params.sa.max_iter;
    
    % 邻域生成参数
    sa_params.neighborhood_size = 0.1;     % 邻域大小
    sa_params.perturbation_strength = 1.0; % 扰动强度
    
    % 自适应参数
    sa_params.adaptive_cooling = true;
    sa_params.min_acceptance_rate = 0.01;
    sa_params.max_acceptance_rate = 0.8;
    
    % 降温策略
    sa_params.cooling_schedule = 'exponential'; % 可选: 'linear', 'logarithmic', 'adaptive'
    
    % 邻域策略
    sa_params.neighbor_strategy = 'mixed'; % 可选: 'gaussian', 'uniform', 'swap', 'mixed'
end

function neighbor = generate_neighbor(current_solution, temperature, problem_def, sa_params)
    % 生成邻域解
    
    switch sa_params.neighbor_strategy
        case 'gaussian'
            neighbor = gaussian_neighbor(current_solution, temperature, problem_def, sa_params);
        case 'uniform'
            neighbor = uniform_neighbor(current_solution, problem_def, sa_params);
        case 'swap'
            neighbor = swap_neighbor(current_solution, problem_def, sa_params);
        case 'mixed'
            neighbor = mixed_neighbor(current_solution, temperature, problem_def, sa_params);
        otherwise
            neighbor = gaussian_neighbor(current_solution, temperature, problem_def, sa_params);
    end
end

function neighbor = gaussian_neighbor(current_solution, temperature, problem_def, sa_params)
    % 高斯邻域生成
    
    neighbor = current_solution;
    decision_vars = problem_def.decision_variables;
    
    % 温度自适应的扰动强度
    perturbation_factor = sa_params.perturbation_strength * sqrt(temperature / sa_params.initial_temperature);
    
    % 随机选择要扰动的变量数量（1-3个）
    num_perturbations = randi([1, 3]);
    perturbation_indices = randperm(length(current_solution), num_perturbations);
    
    for idx = perturbation_indices
        % 根据决策变量类型进行不同的扰动
        var_type = get_variable_type(idx, decision_vars);
        
        switch var_type
            case 'service_interval'
                % 服务间隔：高斯扰动
                std_dev = 1.0 * perturbation_factor;
                perturbation = normrnd(0, std_dev);
                neighbor(idx) = current_solution(idx) + perturbation;
                
            case 'vehicle_allocation'
                % 车辆分配：整数扰动
                if rand() < 0.5 * perturbation_factor
                    change = randi([-2, 2]);
                    neighbor(idx) = current_solution(idx) + change;
                end
                
            case 'station_activation'
                % 站点激活：二进制翻转
                if rand() < 0.3 * perturbation_factor
                    neighbor(idx) = 1 - current_solution(idx);
                end
                
            case 'capacity_multiplier'
                % 运力倍数：小幅高斯扰动
                std_dev = 0.1 * perturbation_factor;
                perturbation = normrnd(0, std_dev);
                neighbor(idx) = current_solution(idx) + perturbation;
        end
    end
end

function neighbor = uniform_neighbor(current_solution, problem_def, sa_params)
    % 均匀邻域生成
    
    neighbor = current_solution;
    decision_vars = problem_def.decision_variables;
    
    % 随机选择一个变量扰动
    idx = randi(length(current_solution));
    var_type = get_variable_type(idx, decision_vars);
    
    switch var_type
        case 'service_interval'
            range_size = decision_vars.service_intervals.max_val - decision_vars.service_intervals.min_val;
            perturbation = (rand() - 0.5) * range_size * sa_params.neighborhood_size;
            neighbor(idx) = current_solution(idx) + perturbation;
            
        case 'vehicle_allocation'
            neighbor(idx) = randi([decision_vars.vehicle_allocation.min_per_route, ...
                                  decision_vars.vehicle_allocation.max_per_route]);
            
        case 'station_activation'
            neighbor(idx) = 1 - current_solution(idx);
            
        case 'capacity_multiplier'
            range_size = decision_vars.capacity_multiplier.max_val - decision_vars.capacity_multiplier.min_val;
            perturbation = (rand() - 0.5) * range_size * sa_params.neighborhood_size;
            neighbor(idx) = current_solution(idx) + perturbation;
    end
end

function neighbor = swap_neighbor(current_solution, problem_def, sa_params)
    % 交换邻域生成
    
    neighbor = current_solution;
    decision_vars = problem_def.decision_variables;
    
    % 在车辆分配部分进行交换
    vehicle_start = decision_vars.service_intervals.dimension + 1;
    vehicle_end = vehicle_start + decision_vars.vehicle_allocation.dimension - 1;
    
    if vehicle_end > vehicle_start
        % 随机选择两个位置交换
        idx1 = randi([vehicle_start, vehicle_end]);
        idx2 = randi([vehicle_start, vehicle_end]);
        
        % 交换值
        temp = neighbor(idx1);
        neighbor(idx1) = neighbor(idx2);
        neighbor(idx2) = temp;
    end
end

function neighbor = mixed_neighbor(current_solution, temperature, problem_def, sa_params)
    % 混合邻域生成策略
    
    strategy_prob = rand();
    
    if strategy_prob < 0.6
        neighbor = gaussian_neighbor(current_solution, temperature, problem_def, sa_params);
    elseif strategy_prob < 0.9
        neighbor = uniform_neighbor(current_solution, problem_def, sa_params);
    else
        neighbor = swap_neighbor(current_solution, problem_def, sa_params);
    end
end

function var_type = get_variable_type(idx, decision_vars)
    % 确定变量类型
    
    if idx <= decision_vars.service_intervals.dimension
        var_type = 'service_interval';
    elseif idx <= decision_vars.service_intervals.dimension + decision_vars.vehicle_allocation.dimension
        var_type = 'vehicle_allocation';
    elseif idx <= decision_vars.service_intervals.dimension + decision_vars.vehicle_allocation.dimension + ...
                  decision_vars.station_activation.dimension
        var_type = 'station_activation';
    else
        var_type = 'capacity_multiplier';
    end
end

function new_temperature = update_temperature(current_temperature, iteration, sa_params)
    % 温度更新
    
    switch sa_params.cooling_schedule
        case 'exponential'
            new_temperature = current_temperature * sa_params.cooling_rate;
            
        case 'linear'
            temp_drop = (sa_params.initial_temperature - sa_params.final_temperature) / sa_params.max_iterations;
            new_temperature = sa_params.initial_temperature - iteration * temp_drop;
            
        case 'logarithmic'
            new_temperature = sa_params.initial_temperature / log(1 + iteration);
            
        case 'adaptive'
            new_temperature = adaptive_cooling(current_temperature, iteration, sa_params);
            
        otherwise
            new_temperature = current_temperature * sa_params.cooling_rate;
    end
    
    % 确保温度不低于最终温度
    new_temperature = max(new_temperature, sa_params.final_temperature);
end

function new_temperature = adaptive_cooling(current_temperature, iteration, sa_params)
    % 自适应降温
    
    % 基于当前温度和迭代次数的自适应调整
    progress = iteration / sa_params.max_iterations;
    
    if progress < 0.3
        % 初期：慢速降温
        cooling_factor = 0.98;
    elseif progress < 0.7
        % 中期：正常降温
        cooling_factor = sa_params.cooling_rate;
    else
        % 后期：快速降温
        cooling_factor = 0.85;
    end
    
    new_temperature = current_temperature * cooling_factor;
end

function repaired_solution = repair_sa_solution(solution, problem_def)
    % 修复SA解（简化版修复）
    
    repaired_solution = solution;
    decision_vars = problem_def.decision_variables;
    
    idx = 1;
    
    % 1. 修复服务间隔边界
    n_intervals = decision_vars.service_intervals.dimension;
    repaired_solution(idx:idx+n_intervals-1) = max(repaired_solution(idx:idx+n_intervals-1), ...
                                                   decision_vars.service_intervals.min_val);
    repaired_solution(idx:idx+n_intervals-1) = min(repaired_solution(idx:idx+n_intervals-1), ...
                                                   decision_vars.service_intervals.max_val);
    idx = idx + n_intervals;
    
    % 2. 修复车辆分配
    n_vehicles = decision_vars.vehicle_allocation.dimension;
    vehicle_allocation = round(repaired_solution(idx:idx+n_vehicles-1));
    vehicle_allocation = max(vehicle_allocation, decision_vars.vehicle_allocation.min_per_route);
    vehicle_allocation = min(vehicle_allocation, decision_vars.vehicle_allocation.max_per_route);
    
    % 快速调整车辆总数（贪心策略）
    current_total = sum(vehicle_allocation);
    target_total = decision_vars.vehicle_allocation.total_vehicles;
    
    if current_total > target_total
        % 随机减少车辆
        excess = current_total - target_total;
        for i = 1:excess
            reducible_routes = find(vehicle_allocation > decision_vars.vehicle_allocation.min_per_route);
            if ~isempty(reducible_routes)
                route_idx = reducible_routes(randi(length(reducible_routes)));
                vehicle_allocation(route_idx) = vehicle_allocation(route_idx) - 1;
            end
        end
    elseif current_total < target_total
        % 随机增加车辆
        deficit = target_total - current_total;
        for i = 1:deficit
            expandable_routes = find(vehicle_allocation < decision_vars.vehicle_allocation.max_per_route);
            if ~isempty(expandable_routes)
                route_idx = expandable_routes(randi(length(expandable_routes)));
                vehicle_allocation(route_idx) = vehicle_allocation(route_idx) + 1;
            end
        end
    end
    
    repaired_solution(idx:idx+n_vehicles-1) = vehicle_allocation;
    idx = idx + n_vehicles;
    
    % 3. 修复站点激活（二进制化）
    n_stations = decision_vars.station_activation.dimension;
    repaired_solution(idx:idx+n_stations-1) = repaired_solution(idx:idx+n_stations-1) > 0.5;
    idx = idx + n_stations;
    
    % 4. 修复运力倍数边界
    n_multipliers = decision_vars.capacity_multiplier.dimension;
    repaired_solution(idx:idx+n_multipliers-1) = max(repaired_solution(idx:idx+n_multipliers-1), ...
                                                     decision_vars.capacity_multiplier.min_val);
    repaired_solution(idx:idx+n_multipliers-1) = min(repaired_solution(idx:idx+n_multipliers-1), ...
                                                     decision_vars.capacity_multiplier.max_val);
end

function adjusted_params = adaptive_parameter_adjustment(sa_params, acceptance_history, current_iteration)
    % 自适应参数调整
    
    adjusted_params = sa_params;
    
    % 计算最近的接受率
    recent_window = min(50, current_iteration);
    recent_acceptance_rate = mean(acceptance_history(max(1, current_iteration-recent_window+1):current_iteration));
    
    % 根据接受率调整参数
    if recent_acceptance_rate < sa_params.min_acceptance_rate
        % 接受率太低，增加扰动强度
        adjusted_params.perturbation_strength = min(sa_params.perturbation_strength * 1.1, 2.0);
        adjusted_params.neighborhood_size = min(sa_params.neighborhood_size * 1.05, 0.3);
    elseif recent_acceptance_rate > sa_params.max_acceptance_rate
        % 接受率太高，减少扰动强度
        adjusted_params.perturbation_strength = max(sa_params.perturbation_strength * 0.9, 0.1);
        adjusted_params.neighborhood_size = max(sa_params.neighborhood_size * 0.95, 0.01);
    end
    
    % 调整马尔可夫链长度
    if recent_acceptance_rate < 0.05
        % 接受率极低，增加马尔可夫链长度
        adjusted_params.markov_length = min(sa_params.markov_length * 1.2, 500);
    elseif recent_acceptance_rate > 0.6
        % 接受率很高，可以减少马尔可夫链长度
        adjusted_params.markov_length = max(sa_params.markov_length * 0.9, 50);
    end
end

function convergence_info = analyze_convergence(sa_results)
    % 分析收敛特性
    
    convergence_info = struct();
    
    objective_history = sa_results.objective_history;
    iterations = length(objective_history);
    
    % 计算收敛趋势
    if iterations > 10
        % 最后10%的迭代中的改善程度
        last_10_percent = max(1, floor(iterations * 0.1));
        recent_objectives = objective_history(end-last_10_percent+1:end);
        convergence_info.recent_improvement = max(recent_objectives) - min(recent_objectives);
        convergence_info.recent_std = std(recent_objectives);
        
        % 总体改善趋势
        early_avg = mean(objective_history(1:min(10, floor(iterations/4))));
        late_avg = mean(objective_history(max(1, end-9):end));
        convergence_info.overall_improvement = early_avg - late_avg;
        
        % 收敛平稳性
        if convergence_info.recent_std < 0.001
            convergence_info.convergence_status = 'converged';
        elseif convergence_info.recent_improvement > 0.01
            convergence_info.convergence_status = 'improving';
        else
            convergence_info.convergence_status = 'stagnant';
        end
    else
        convergence_info.recent_improvement = 0;
        convergence_info.recent_std = 0;
        convergence_info.overall_improvement = 0;
        convergence_info.convergence_status = 'insufficient_data';
    end
    
    % 寻找最优解出现的迭代
    [~, best_iteration] = min(objective_history);
    convergence_info.best_found_at_iteration = best_iteration;
    convergence_info.best_found_at_percentage = best_iteration / iterations * 100;
    
    % 评估搜索效率
    if convergence_info.best_found_at_percentage < 50
        convergence_info.search_efficiency = 'high';
    elseif convergence_info.best_found_at_percentage < 80
        convergence_info.search_efficiency = 'medium';
    else
        convergence_info.search_efficiency = 'low';
    end
end