% genetic_algorithm.m
% 遗传算法实现 - 多目标公交接驳优化

function ga_results = genetic_algorithm(problem_def, initial_solutions, params, obj_func)
    
    fprintf('    开始遗传算法优化...\n');
    
    % 初始化参数
    ga_params = setup_ga_parameters(params);
    
    % 初始化种群
    population = initial_solutions.population;
    [pop_size, dim] = size(population);
    
    % 初始化记录
    best_fitness_history = zeros(ga_params.max_generations, 1);
    avg_fitness_history = zeros(ga_params.max_generations, 1);
    diversity_history = zeros(ga_params.max_generations, 1);
    
    % 评估初始种群
    fitness = evaluate_population(population, problem_def, obj_func);
    [best_fitness, best_idx] = min(fitness);
    best_solution = population(best_idx, :);
    
    fprintf('    初始最优适应度: %.4f\n', best_fitness);
    
    % 主进化循环
    generation = 1;
    stagnation_count = 0;
    
    while generation <= ga_params.max_generations
        
        % 选择操作
        parent_indices = selection(fitness, ga_params);
        
        % 交叉操作
        offspring = crossover(population(parent_indices, :), ga_params, problem_def);
        
        % 变异操作  
        offspring = mutation(offspring, ga_params, problem_def);
        
        % 修复不可行解
        offspring = repair_solutions(offspring, problem_def);
        
        % 评估子代
        offspring_fitness = evaluate_population(offspring, problem_def, obj_func);
        
        % 环境选择（精英保留 + 竞争选择）
        [population, fitness] = environmental_selection(population, fitness, ...
                                                       offspring, offspring_fitness, ga_params);
        
        % 更新最优解
        [current_best_fitness, current_best_idx] = min(fitness);
        if current_best_fitness < best_fitness
            best_fitness = current_best_fitness;
            best_solution = population(current_best_idx, :);
            stagnation_count = 0;
        else
            stagnation_count = stagnation_count + 1;
        end
        
        % 记录历史
        best_fitness_history(generation) = best_fitness;
        avg_fitness_history(generation) = mean(fitness);
        diversity_history(generation) = calculate_population_diversity(population);
        
        % 输出进度
        if mod(generation, 50) == 0 || generation == 1
            fprintf('    第%d代: 最优=%.4f, 平均=%.4f, 多样性=%.4f\n', ...
                    generation, best_fitness, mean(fitness), diversity_history(generation));
        end
        
        % 收敛检查
        if check_convergence(best_fitness_history, generation, ga_params)
            fprintf('    算法收敛，第%d代终止\n', generation);
            break;
        end
        
        % 多样性维护
        if diversity_history(generation) < 0.1 && generation > 50
            population = maintain_diversity(population, fitness, ga_params);
            fprintf('    执行多样性维护操作\n');
        end
        
        generation = generation + 1;
    end
    
    % 整理结果
    ga_results = struct();
    ga_results.best_solution = best_solution;
    ga_results.best_fitness = best_fitness;
    ga_results.initial_fitness = best_fitness_history(1); % 添加初始适应度
    ga_results.final_population = population;
    ga_results.final_fitness = fitness;
    ga_results.generations = generation - 1;
    ga_results.best_fitness_history = best_fitness_history(1:generation-1);
    ga_results.avg_fitness_history = avg_fitness_history(1:generation-1);
    ga_results.diversity_history = diversity_history(1:generation-1);
    ga_results.convergence_info = struct('stagnation_count', stagnation_count, ...
                                        'final_diversity', diversity_history(generation-1));
    
    fprintf('    遗传算法完成，最优适应度: %.4f\n', best_fitness);
end

function ga_params = setup_ga_parameters(params)
    % 设置遗传算法参数
    
    ga_params = struct();
    
    % 基础参数
    ga_params.max_generations = params.ga.generations;
    ga_params.population_size = params.ga.population_size;
    ga_params.crossover_rate = params.ga.crossover_rate;
    ga_params.mutation_rate = params.ga.mutation_rate;
    ga_params.elite_ratio = params.ga.elite_ratio;
    ga_params.tournament_size = params.ga.tournament_size;
    
    % 收敛参数
    ga_params.convergence_generations = params.ga.convergence_gen;
    ga_params.convergence_tolerance = params.ga.convergence_tol;
    
    % 选择策略
    ga_params.selection_method = 'tournament'; % 可选: 'roulette', 'rank'
    
    % 交叉策略
    ga_params.crossover_method = 'uniform'; % 可选: 'single_point', 'two_point', 'arithmetic'
    
    % 变异策略
    ga_params.mutation_method = 'gaussian'; % 可选: 'uniform', 'polynomial'
    
    % 自适应参数
    ga_params.adaptive_rates = true;
    ga_params.min_mutation_rate = 0.01;
    ga_params.max_mutation_rate = 0.15;
end

function fitness = evaluate_population(population, problem_def, obj_func)
    % 评估种群适应度
    
    [pop_size, ~] = size(population);
    fitness = zeros(pop_size, 1);
    
    for i = 1:pop_size
        fitness(i) = obj_func(population(i, :), problem_def);
    end
end

function parent_indices = selection(fitness, ga_params)
    % 选择操作
    
    pop_size = length(fitness);
    num_parents = pop_size;
    parent_indices = zeros(num_parents, 1);
    
    switch ga_params.selection_method
        case 'tournament'
            parent_indices = tournament_selection(fitness, num_parents, ga_params.tournament_size);
        case 'roulette'
            parent_indices = roulette_wheel_selection(fitness, num_parents);
        case 'rank'
            parent_indices = rank_selection(fitness, num_parents);
        otherwise
            parent_indices = tournament_selection(fitness, num_parents, ga_params.tournament_size);
    end
end

function selected_indices = tournament_selection(fitness, num_selections, tournament_size)
    % 锦标赛选择
    
    pop_size = length(fitness);
    selected_indices = zeros(num_selections, 1);
    
    for i = 1:num_selections
        % 随机选择锦标赛参与者
        tournament_indices = randperm(pop_size, tournament_size);
        tournament_fitness = fitness(tournament_indices);
        
        % 选择最优个体
        [~, winner_idx] = min(tournament_fitness);
        selected_indices(i) = tournament_indices(winner_idx);
    end
end

function selected_indices = roulette_wheel_selection(fitness, num_selections)
    % 轮盘赌选择
    
    % 转换为最大化问题（适应度越大越好）
    max_fitness = max(fitness);
    adjusted_fitness = max_fitness - fitness + 1e-6;
    
    % 计算选择概率
    total_fitness = sum(adjusted_fitness);
    probabilities = adjusted_fitness / total_fitness;
    cumulative_prob = cumsum(probabilities);
    
    selected_indices = zeros(num_selections, 1);
    
    for i = 1:num_selections
        r = rand();
        selected_indices(i) = find(cumulative_prob >= r, 1, 'first');
    end
end

function selected_indices = rank_selection(fitness, num_selections)
    % 排序选择
    
    pop_size = length(fitness);
    [~, sorted_indices] = sort(fitness, 'ascend');
    
    % 线性排序概率
    ranks = 1:pop_size;
    selection_pressure = 2.0; % 选择压力参数
    probabilities = (2 - selection_pressure + 2 * (selection_pressure - 1) * (ranks - 1) / (pop_size - 1)) / pop_size;
    
    % 重新排列概率以对应原始索引
    reordered_probs = zeros(pop_size, 1);
    reordered_probs(sorted_indices) = probabilities;
    
    cumulative_prob = cumsum(reordered_probs);
    selected_indices = zeros(num_selections, 1);
    
    for i = 1:num_selections
        r = rand();
        selected_indices(i) = find(cumulative_prob >= r, 1, 'first');
    end
end

function offspring = crossover(parents, ga_params, problem_def)
    % 交叉操作
    
    [num_parents, dim] = size(parents);
    offspring = zeros(num_parents, dim);
    
    for i = 1:2:num_parents-1
        if rand() < ga_params.crossover_rate
            switch ga_params.crossover_method
                case 'uniform'
                    [child1, child2] = uniform_crossover(parents(i, :), parents(i+1, :));
                case 'single_point'
                    [child1, child2] = single_point_crossover(parents(i, :), parents(i+1, :));
                case 'two_point'
                    [child1, child2] = two_point_crossover(parents(i, :), parents(i+1, :));
                case 'arithmetic'
                    [child1, child2] = arithmetic_crossover(parents(i, :), parents(i+1, :));
                otherwise
                    [child1, child2] = uniform_crossover(parents(i, :), parents(i+1, :));
            end
            
            offspring(i, :) = child1;
            offspring(i+1, :) = child2;
        else
            offspring(i, :) = parents(i, :);
            offspring(i+1, :) = parents(i+1, :);
        end
    end
    
    % 处理奇数个体
    if mod(num_parents, 2) == 1
        offspring(end, :) = parents(end, :);
    end
end

function [child1, child2] = uniform_crossover(parent1, parent2)
    % 均匀交叉
    
    dim = length(parent1);
    mask = rand(1, dim) < 0.5;
    
    child1 = parent1;
    child2 = parent2;
    
    child1(mask) = parent2(mask);
    child2(mask) = parent1(mask);
end

function [child1, child2] = single_point_crossover(parent1, parent2)
    % 单点交叉
    
    dim = length(parent1);
    crossover_point = randi(dim-1);
    
    child1 = [parent1(1:crossover_point), parent2(crossover_point+1:end)];
    child2 = [parent2(1:crossover_point), parent1(crossover_point+1:end)];
end

function [child1, child2] = two_point_crossover(parent1, parent2)
    % 两点交叉
    
    dim = length(parent1);
    points = sort(randperm(dim-1, 2));
    
    child1 = parent1;
    child2 = parent2;
    
    child1(points(1)+1:points(2)) = parent2(points(1)+1:points(2));
    child2(points(1)+1:points(2)) = parent1(points(1)+1:points(2));
end

function [child1, child2] = arithmetic_crossover(parent1, parent2)
    % 算术交叉
    
    alpha = rand();
    
    child1 = alpha * parent1 + (1 - alpha) * parent2;
    child2 = (1 - alpha) * parent1 + alpha * parent2;
end

function offspring = mutation(offspring, ga_params, problem_def)
    % 变异操作
    
    [pop_size, dim] = size(offspring);
    decision_vars = problem_def.decision_variables;
    
    for i = 1:pop_size
        if rand() < ga_params.mutation_rate
            switch ga_params.mutation_method
                case 'gaussian'
                    offspring(i, :) = gaussian_mutation(offspring(i, :), decision_vars);
                case 'uniform'
                    offspring(i, :) = uniform_mutation(offspring(i, :), decision_vars);
                case 'polynomial'
                    offspring(i, :) = polynomial_mutation(offspring(i, :), decision_vars);
                otherwise
                    offspring(i, :) = gaussian_mutation(offspring(i, :), decision_vars);
            end
        end
    end
end

function mutated_individual = gaussian_mutation(individual, decision_vars)
    % 高斯变异
    
    mutated_individual = individual;
    dim = length(individual);
    
    % 根据决策变量类型进行不同的变异
    idx = 1;
    
    % 1. 服务间隔（连续变量）
    n_intervals = decision_vars.service_intervals.dimension;
    sigma = 1.0; % 变异强度
    noise = normrnd(0, sigma, 1, n_intervals);
    mutated_individual(idx:idx+n_intervals-1) = mutated_individual(idx:idx+n_intervals-1) + noise;
    
    % 边界处理
    mutated_individual(idx:idx+n_intervals-1) = max(mutated_individual(idx:idx+n_intervals-1), ...
                                                    decision_vars.service_intervals.min_val);
    mutated_individual(idx:idx+n_intervals-1) = min(mutated_individual(idx:idx+n_intervals-1), ...
                                                    decision_vars.service_intervals.max_val);
    idx = idx + n_intervals;
    
    % 2. 车辆分配（整数变量）
    n_vehicles = decision_vars.vehicle_allocation.dimension;
    if rand() < 0.3 % 30%概率变异
        mutate_idx = randi(n_vehicles);
        change = randi([-2, 2]); % ±2的变化
        mutated_individual(idx + mutate_idx - 1) = mutated_individual(idx + mutate_idx - 1) + change;
    end
    idx = idx + n_vehicles;
    
    % 3. 站点激活（二进制变量）
    n_stations = decision_vars.station_activation.dimension;
    if rand() < 0.2 % 20%概率变异
        flip_idx = randi(n_stations);
        mutated_individual(idx + flip_idx - 1) = 1 - mutated_individual(idx + flip_idx - 1);
    end
    idx = idx + n_stations;
    
    % 4. 运力倍数（连续变量）
    n_multipliers = decision_vars.capacity_multiplier.dimension;
    sigma = 0.1;
    noise = normrnd(0, sigma, 1, n_multipliers);
    mutated_individual(idx:idx+n_multipliers-1) = mutated_individual(idx:idx+n_multipliers-1) + noise;
    
    % 边界处理
    mutated_individual(idx:idx+n_multipliers-1) = max(mutated_individual(idx:idx+n_multipliers-1), ...
                                                      decision_vars.capacity_multiplier.min_val);
    mutated_individual(idx:idx+n_multipliers-1) = min(mutated_individual(idx:idx+n_multipliers-1), ...
                                                      decision_vars.capacity_multiplier.max_val);
end

function mutated_individual = uniform_mutation(individual, decision_vars)
    % 均匀变异
    
    mutated_individual = individual;
    
    % 随机选择一个基因变异
    gene_idx = randi(length(individual));
    
    % 根据基因位置确定变异范围
    if gene_idx <= decision_vars.service_intervals.dimension
        % 服务间隔
        mutated_individual(gene_idx) = decision_vars.service_intervals.min_val + ...
                                      (decision_vars.service_intervals.max_val - decision_vars.service_intervals.min_val) * rand();
    elseif gene_idx <= decision_vars.service_intervals.dimension + decision_vars.vehicle_allocation.dimension
        % 车辆分配
        mutated_individual(gene_idx) = randi([decision_vars.vehicle_allocation.min_per_route, ...
                                             decision_vars.vehicle_allocation.max_per_route]);
    elseif gene_idx <= decision_vars.service_intervals.dimension + decision_vars.vehicle_allocation.dimension + ...
                      decision_vars.station_activation.dimension
        % 站点激活
        mutated_individual(gene_idx) = rand() > 0.5;
    else
        % 运力倍数
        mutated_individual(gene_idx) = decision_vars.capacity_multiplier.min_val + ...
                                      (decision_vars.capacity_multiplier.max_val - decision_vars.capacity_multiplier.min_val) * rand();
    end
end

function mutated_individual = polynomial_mutation(individual, decision_vars)
    % 多项式变异
    
    mutated_individual = individual;
    eta_m = 20; % 分布指数
    
    for i = 1:length(individual)
        if rand() < 0.1 % 每个基因10%概率变异
            u = rand();
            
            if u <= 0.5
                delta = (2 * u) ^ (1 / (eta_m + 1)) - 1;
            else
                delta = 1 - (2 * (1 - u)) ^ (1 / (eta_m + 1));
            end
            
            mutated_individual(i) = individual(i) + delta * 0.1 * individual(i);
        end
    end
end

function repaired_population = repair_solutions(population, problem_def)
    % 修复不可行解
    
    [pop_size, ~] = size(population);
    repaired_population = population;
    decision_vars = problem_def.decision_variables;
    
    for i = 1:pop_size
        repaired_population(i, :) = repair_individual(population(i, :), decision_vars);
    end
end

function repaired_individual = repair_individual(individual, decision_vars)
    % 修复单个个体
    
    repaired_individual = individual;
    idx = 1;
    
    % 1. 修复服务间隔
    n_intervals = decision_vars.service_intervals.dimension;
    repaired_individual(idx:idx+n_intervals-1) = max(repaired_individual(idx:idx+n_intervals-1), ...
                                                     decision_vars.service_intervals.min_val);
    repaired_individual(idx:idx+n_intervals-1) = min(repaired_individual(idx:idx+n_intervals-1), ...
                                                     decision_vars.service_intervals.max_val);
    idx = idx + n_intervals;
    
    % 2. 修复车辆分配
    n_vehicles = decision_vars.vehicle_allocation.dimension;
    vehicle_allocation = round(repaired_individual(idx:idx+n_vehicles-1));
    vehicle_allocation = max(vehicle_allocation, decision_vars.vehicle_allocation.min_per_route);
    vehicle_allocation = min(vehicle_allocation, decision_vars.vehicle_allocation.max_per_route);
    
    % 确保车辆总数约束
    total_vehicles = sum(vehicle_allocation);
    target_total = decision_vars.vehicle_allocation.total_vehicles;
    
    if total_vehicles ~= target_total
        vehicle_allocation = adjust_vehicle_allocation(vehicle_allocation, target_total, decision_vars.vehicle_allocation);
    end
    
    repaired_individual(idx:idx+n_vehicles-1) = vehicle_allocation;
    idx = idx + n_vehicles;
    
    % 3. 修复站点激活（二进制化）
    n_stations = decision_vars.station_activation.dimension;
    repaired_individual(idx:idx+n_stations-1) = repaired_individual(idx:idx+n_stations-1) > 0.5;
    idx = idx + n_stations;
    
    % 4. 修复运力倍数
    n_multipliers = decision_vars.capacity_multiplier.dimension;
    repaired_individual(idx:idx+n_multipliers-1) = max(repaired_individual(idx:idx+n_multipliers-1), ...
                                                       decision_vars.capacity_multiplier.min_val);
    repaired_individual(idx:idx+n_multipliers-1) = min(repaired_individual(idx:idx+n_multipliers-1), ...
                                                       decision_vars.capacity_multiplier.max_val);
end

function adjusted_allocation = adjust_vehicle_allocation(allocation, target_total, vehicle_config)
    % 调整车辆分配以满足总数约束
    
    adjusted_allocation = allocation;
    current_total = sum(allocation);
    
    while current_total ~= target_total
        if current_total > target_total
            % 减少车辆
            [~, max_idx] = max(adjusted_allocation);
            if adjusted_allocation(max_idx) > vehicle_config.min_per_route
                adjusted_allocation(max_idx) = adjusted_allocation(max_idx) - 1;
                current_total = current_total - 1;
            else
                break; % 无法再减少
            end
        else
            % 增加车辆
            [~, min_idx] = min(adjusted_allocation);
            if adjusted_allocation(min_idx) < vehicle_config.max_per_route
                adjusted_allocation(min_idx) = adjusted_allocation(min_idx) + 1;
                current_total = current_total + 1;
            else
                break; % 无法再增加
            end
        end
    end
end

function [new_population, new_fitness] = environmental_selection(population, fitness, offspring, offspring_fitness, ga_params)
    % 环境选择
    
    % 合并父代和子代
    combined_population = [population; offspring];
    combined_fitness = [fitness; offspring_fitness];
    
    pop_size = length(fitness);
    elite_size = floor(pop_size * ga_params.elite_ratio);
    
    % 排序
    [sorted_fitness, sorted_indices] = sort(combined_fitness, 'ascend');
    
    % 精英保留
    new_population = combined_population(sorted_indices(1:elite_size), :);
    new_fitness = sorted_fitness(1:elite_size);
    
    % 竞争选择剩余个体
    remaining_size = pop_size - elite_size;
    if remaining_size > 0
        remaining_population = combined_population(sorted_indices(elite_size+1:end), :);
        remaining_fitness = sorted_fitness(elite_size+1:end);
        
        % 锦标赛选择
        selected_indices = tournament_selection(remaining_fitness, remaining_size, 2);
        
        new_population = [new_population; remaining_population(selected_indices, :)];
        new_fitness = [new_fitness; remaining_fitness(selected_indices)];
    end
end

function diversity = calculate_population_diversity(population)
    % 计算种群多样性
    
    [pop_size, dim] = size(population);
    
    if pop_size <= 1
        diversity = 0;
        return;
    end
    
    % 计算所有个体对之间的平均距离
    total_distance = 0;
    pair_count = 0;
    
    for i = 1:pop_size-1
        for j = i+1:pop_size
            distance = norm(population(i, :) - population(j, :));
            total_distance = total_distance + distance;
            pair_count = pair_count + 1;
        end
    end
    
    diversity = total_distance / pair_count / sqrt(dim);
end

function converged = check_convergence(fitness_history, current_gen, ga_params)
    % 检查收敛条件
    
    converged = false;
    
    if current_gen < ga_params.convergence_generations
        return;
    end
    
    % 检查最近几代的适应度变化
    recent_fitness = fitness_history(current_gen-ga_params.convergence_generations+1:current_gen);
    
    if std(recent_fitness) < ga_params.convergence_tolerance
        converged = true;
    end
end

function new_population = maintain_diversity(population, fitness, ga_params)
    % 维护种群多样性
    
    [pop_size, dim] = size(population);
    new_population = population;
    
    % 保留最优个体
    [~, best_idx] = min(fitness);
    elite_size = floor(pop_size * 0.2);
    [~, sorted_indices] = sort(fitness, 'ascend');
    
    % 重新初始化部分个体
    reinit_size = floor(pop_size * 0.3);
    reinit_indices = sorted_indices(end-reinit_size+1:end);
    
    for i = 1:length(reinit_indices)
        idx = reinit_indices(i);
        % 生成新的随机个体
        new_population(idx, :) = generate_random_individual(dim);
    end
end

function individual = generate_random_individual(dim)
    % 生成随机个体（简化版）
    
    individual = randn(1, dim);
    
    % 简单的边界处理
    individual = max(individual, -5);
    individual = min(individual, 5);
end