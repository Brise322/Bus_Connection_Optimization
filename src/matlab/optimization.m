% optimization.m
% 多目标优化模块 - 整合遗传算法和模拟退火算法

function optimization_results = optimization(logit_results, params)
    
    fprintf('开始多目标优化求解...\n');
    
    % 1. 构建优化问题
    [problem_definition, decision_variables] = define_optimization_problem(logit_results, params);
    
    % 2. 初始化种群和参数
    initial_solutions = initialize_optimization(problem_definition, params);
    
    % 3. 遗传算法求解（获得初始解）
    fprintf('  执行遗传算法优化...\n');
    ga_results = genetic_algorithm(problem_definition, initial_solutions, params, @calculate_objective_function);
    
    % 4. 模拟退火算法精调（改善解质量）
    fprintf('  执行模拟退火精调...\n');
    sa_results = simulated_annealing(ga_results.best_solution, problem_definition, params, @calculate_objective_function);
    
    % 5. 解的评估和比较
    solution_evaluation = evaluate_solutions(ga_results, sa_results, problem_definition, params);
    
    % 6. 生成最终调度方案
    final_schedule = generate_schedule(solution_evaluation.best_solution, problem_definition, logit_results, params);
    
    % 7. 计算性能改善指标
    improvement_metrics = calculate_improvements(final_schedule, params);
    
    % 8. 鲁棒性分析
    robustness_analysis = perform_robustness_analysis(solution_evaluation.best_solution, problem_definition, params);
    
    % 整合优化结果
    optimization_results = struct();
    optimization_results.problem_definition = problem_definition;
    optimization_results.decision_variables = decision_variables;
    optimization_results.ga_results = ga_results;
    optimization_results.sa_results = sa_results;
    optimization_results.solution_evaluation = solution_evaluation;
    optimization_results.final_schedule = final_schedule;
    optimization_results.improvement_metrics = improvement_metrics;
    optimization_results.robustness_analysis = robustness_analysis;
    
    % 提取关键指标
    optimization_results.best_objective = solution_evaluation.best_objective;
    optimization_results.avg_transfer_time = final_schedule.performance.avg_transfer_time;
    optimization_results.avg_waiting_time = final_schedule.performance.avg_waiting_time;
    optimization_results.passenger_satisfaction = final_schedule.performance.passenger_satisfaction;
    optimization_results.vehicle_utilization = final_schedule.performance.vehicle_utilization;
    optimization_results.total_cost = final_schedule.performance.total_cost;
    optimization_results.improvement = improvement_metrics;
    
    fprintf('多目标优化完成\n');
    print_optimization_summary(optimization_results);
end

function [problem_def, decision_vars] = define_optimization_problem(logit_results, params)
    % 定义优化问题
    
    fprintf('  定义优化问题...\n');
    
    % 决策变量定义
    decision_vars = struct();
    
    % 1. 线路发车间隔 (分钟)
    decision_vars.service_intervals = struct();
    decision_vars.service_intervals.num_routes = params.data.num_routes;
    decision_vars.service_intervals.min_val = params.constraints.min_service_interval;
    decision_vars.service_intervals.max_val = params.constraints.max_service_interval;
    decision_vars.service_intervals.dimension = params.data.num_routes;
    
    % 2. 车辆分配 (每条线路的车辆数)
    decision_vars.vehicle_allocation = struct();
    decision_vars.vehicle_allocation.total_vehicles = params.data.num_vehicles;
    decision_vars.vehicle_allocation.min_per_route = 1;
    decision_vars.vehicle_allocation.max_per_route = 15;
    decision_vars.vehicle_allocation.dimension = params.data.num_routes;
    
    % 3. 临时站点激活 (0/1变量)
    decision_vars.station_activation = struct();
    decision_vars.station_activation.num_potential_stations = 5; % 5个潜在临时站点
    decision_vars.station_activation.dimension = 5;
    
    % 4. 运力调配策略 (高峰期运力倍数)
    decision_vars.capacity_multiplier = struct();
    decision_vars.capacity_multiplier.min_val = 1.0;
    decision_vars.capacity_multiplier.max_val = 2.0;
    decision_vars.capacity_multiplier.dimension = params.data.num_routes;
    
    % 总决策变量维度
    total_dimension = decision_vars.service_intervals.dimension + ...
                     decision_vars.vehicle_allocation.dimension + ...
                     decision_vars.station_activation.dimension + ...
                     decision_vars.capacity_multiplier.dimension;
    
    decision_vars.total_dimension = total_dimension;
    
    % 问题定义
    problem_def = struct();
    problem_def.decision_variables = decision_vars;
    problem_def.logit_results = logit_results;
    problem_def.params = params;
    
    % 目标函数权重
    problem_def.objectives = struct();
    problem_def.objectives.weights = [params.objective.w_efficiency, ...
                                     params.objective.w_cost, ...
                                     params.objective.w_satisfaction];
    
    % 约束条件
    problem_def.constraints = define_constraints(decision_vars, params);
    
    fprintf('  优化问题定义完成，决策变量维度: %d\n', total_dimension);
end

function constraints = define_constraints(decision_vars, params)
    % 定义约束条件
    
    constraints = struct();
    
    % 1. 车辆总数约束
    constraints.total_vehicles = params.data.num_vehicles;
    
    % 2. 站点容量约束
    constraints.max_station_capacity = params.constraints.max_station_capacity;
    
    % 3. 最大等待时间约束
    constraints.max_waiting_time = params.constraints.max_waiting_time;
    
    % 4. 服务覆盖率约束
    constraints.min_coverage_ratio = params.constraints.coverage_requirement;
    
    % 5. 运营成本约束
    constraints.max_total_cost = params.baseline.total_cost * 1.2; % 不超过基准成本120%
    
    % 6. 最小服务水平约束
    constraints.min_service_frequency = 60 / params.constraints.max_service_interval;
end

function initial_solutions = initialize_optimization(problem_def, params)
    % 初始化优化
    
    fprintf('  初始化种群...\n');
    
    decision_vars = problem_def.decision_variables;
    total_dim = decision_vars.total_dimension;
    pop_size = params.ga.population_size;
    
    % 生成初始种群
    population = zeros(pop_size, total_dim);
    
    for i = 1:pop_size
        solution = generate_random_solution(decision_vars);
        population(i, :) = solution;
    end
    
    % 生成一些启发式解
    heuristic_solutions = generate_heuristic_solutions(decision_vars, params);
    
    % 替换部分随机解
    n_heuristic = min(size(heuristic_solutions, 1), floor(pop_size * 0.3));
    population(1:n_heuristic, :) = heuristic_solutions(1:n_heuristic, :);
    
    initial_solutions = struct();
    initial_solutions.population = population;
    initial_solutions.population_size = pop_size;
    initial_solutions.dimension = total_dim;
    
    fprintf('  初始种群生成完成: %d个个体\n', pop_size);
end

function solution = generate_random_solution(decision_vars)
    % 生成随机解
    
    solution = [];
    
    % 1. 服务间隔
    intervals = decision_vars.service_intervals.min_val + ...
               (decision_vars.service_intervals.max_val - decision_vars.service_intervals.min_val) * ...
               rand(1, decision_vars.service_intervals.dimension);
    solution = [solution, intervals];
    
    % 2. 车辆分配 (确保总数约束)
    allocation = generate_vehicle_allocation(decision_vars.vehicle_allocation);
    solution = [solution, allocation];
    
    % 3. 站点激活 (二进制)
    activation = rand(1, decision_vars.station_activation.dimension) > 0.5;
    solution = [solution, double(activation)];
    
    % 4. 运力倍数
    multipliers = decision_vars.capacity_multiplier.min_val + ...
                 (decision_vars.capacity_multiplier.max_val - decision_vars.capacity_multiplier.min_val) * ...
                 rand(1, decision_vars.capacity_multiplier.dimension);
    solution = [solution, multipliers];
end

function allocation = generate_vehicle_allocation(vehicle_config)
    % 生成满足约束的车辆分配
    
    total_vehicles = vehicle_config.total_vehicles;
    num_routes = vehicle_config.dimension;
    min_per_route = vehicle_config.min_per_route;
    max_per_route = vehicle_config.max_per_route;
    
    % 先给每条线路分配最小车辆数
    allocation = ones(1, num_routes) * min_per_route;
    remaining = total_vehicles - sum(allocation);
    
    % 随机分配剩余车辆
    while remaining > 0
        route_idx = randi(num_routes);
        if allocation(route_idx) < max_per_route
            allocation(route_idx) = allocation(route_idx) + 1;
            remaining = remaining - 1;
        end
    end
end

function heuristic_solutions = generate_heuristic_solutions(decision_vars, params)
    % 生成启发式解
    
    n_heuristic = 10;
    total_dim = decision_vars.total_dimension;
    heuristic_solutions = zeros(n_heuristic, total_dim);
    
    for i = 1:n_heuristic
        if i <= 3
            % 基于均匀分配的启发式
            solution = generate_uniform_solution(decision_vars);
        elseif i <= 6
            % 基于需求导向的启发式  
            solution = generate_demand_oriented_solution(decision_vars, params);
        else
            % 基于成本优化的启发式
            solution = generate_cost_optimized_solution(decision_vars, params);
        end
        
        heuristic_solutions(i, :) = solution;
    end
end

function solution = generate_uniform_solution(decision_vars)
    % 均匀分配启发式
    
    solution = [];
    
    % 1. 均匀服务间隔
    avg_interval = (decision_vars.service_intervals.min_val + decision_vars.service_intervals.max_val) / 2;
    intervals = ones(1, decision_vars.service_intervals.dimension) * avg_interval;
    solution = [solution, intervals];
    
    % 2. 均匀车辆分配
    vehicles_per_route = floor(decision_vars.vehicle_allocation.total_vehicles / ...
                              decision_vars.vehicle_allocation.dimension);
    allocation = ones(1, decision_vars.vehicle_allocation.dimension) * vehicles_per_route;
    
    % 分配剩余车辆
    remaining = decision_vars.vehicle_allocation.total_vehicles - sum(allocation);
    allocation(1:remaining) = allocation(1:remaining) + 1;
    solution = [solution, allocation];
    
    % 3. 激活一半站点
    n_activate = floor(decision_vars.station_activation.dimension / 2);
    activation = zeros(1, decision_vars.station_activation.dimension);
    activation(1:n_activate) = 1;
    solution = [solution, activation];
    
    % 4. 中等运力倍数
    avg_multiplier = (decision_vars.capacity_multiplier.min_val + decision_vars.capacity_multiplier.max_val) / 2;
    multipliers = ones(1, decision_vars.capacity_multiplier.dimension) * avg_multiplier;
    solution = [solution, multipliers];
end

function solution = generate_demand_oriented_solution(decision_vars, params)
    % 需求导向启发式
    
    solution = [];
    
    % 基于路线需求调整服务间隔
    demand_weights = [0.8, 1.2, 1.0, 0.9, 1.1, 0.7, 1.3, 0.95]; % 模拟需求权重
    demand_weights = demand_weights(1:decision_vars.service_intervals.dimension);
    
    base_interval = 8; % 基础间隔
    intervals = base_interval ./ demand_weights; % 需求高的线路间隔短
    intervals = max(intervals, decision_vars.service_intervals.min_val);
    intervals = min(intervals, decision_vars.service_intervals.max_val);
    solution = [solution, intervals];
    
    % 基于需求分配车辆
    total_demand_weight = sum(demand_weights);
    allocation = round(demand_weights / total_demand_weight * decision_vars.vehicle_allocation.total_vehicles);
    allocation = max(allocation, decision_vars.vehicle_allocation.min_per_route);
    
    % 调整以满足总数约束
    while sum(allocation) ~= decision_vars.vehicle_allocation.total_vehicles
        if sum(allocation) > decision_vars.vehicle_allocation.total_vehicles
            [~, max_idx] = max(allocation);
            allocation(max_idx) = allocation(max_idx) - 1;
        else
            [~, min_idx] = min(allocation);
            allocation(min_idx) = allocation(min_idx) + 1;
        end
    end
    solution = [solution, allocation];
    
    % 激活需求热点站点
    activation = [1, 1, 0, 1, 0]; % 前3个和第4个站点
    activation = activation(1:decision_vars.station_activation.dimension);
    solution = [solution, activation];
    
    % 根据需求设置运力倍数
    multipliers = 1.0 + 0.5 * (demand_weights - 1);
    multipliers = max(multipliers, decision_vars.capacity_multiplier.min_val);
    multipliers = min(multipliers, decision_vars.capacity_multiplier.max_val);
    solution = [solution, multipliers];
end

function solution = generate_cost_optimized_solution(decision_vars, params)
    % 成本优化启发式
    
    solution = [];
    
    % 较长的服务间隔以降低成本
    intervals = ones(1, decision_vars.service_intervals.dimension) * ...
               (decision_vars.service_intervals.max_val * 0.8);
    solution = [solution, intervals];
    
    % 最小化车辆使用
    min_allocation = ones(1, decision_vars.vehicle_allocation.dimension) * ...
                    decision_vars.vehicle_allocation.min_per_route;
    remaining = decision_vars.vehicle_allocation.total_vehicles - sum(min_allocation);
    
    % 优先给主要线路增加车辆
    priority_routes = min(3, decision_vars.vehicle_allocation.dimension);
    for i = 1:remaining
        route_idx = mod(i-1, priority_routes) + 1;
        min_allocation(route_idx) = min_allocation(route_idx) + 1;
    end
    solution = [solution, min_allocation];
    
    % 最少站点激活
    activation = zeros(1, decision_vars.station_activation.dimension);
    activation(1) = 1; % 只激活一个关键站点
    solution = [solution, activation];
    
    % 最小运力倍数
    multipliers = ones(1, decision_vars.capacity_multiplier.dimension) * ...
                 decision_vars.capacity_multiplier.min_val;
    solution = [solution, multipliers];
end

function evaluation = evaluate_solutions(ga_results, sa_results, problem_def, params)
    % 评估和比较解
    
    fprintf('  评估优化解...\n');
    
    evaluation = struct();
    
    % 评估GA最优解
    ga_objective = calculate_objective_function(ga_results.best_solution, problem_def);
    ga_performance = calculate_performance_metrics(ga_results.best_solution, problem_def);
    
    % 评估SA最优解
    sa_objective = calculate_objective_function(sa_results.best_solution, problem_def);
    sa_performance = calculate_performance_metrics(sa_results.best_solution, problem_def);
    
    % 选择最优解
    if sa_objective < ga_objective
        evaluation.best_solution = sa_results.best_solution;
        evaluation.best_objective = sa_objective;
        evaluation.best_performance = sa_performance;
        evaluation.best_method = 'SA';
    else
        evaluation.best_solution = ga_results.best_solution;
        evaluation.best_objective = ga_objective;
        evaluation.best_performance = ga_performance;
        evaluation.best_method = 'GA';
    end
    
    evaluation.ga_objective = ga_objective;
    evaluation.sa_objective = sa_objective;
    evaluation.ga_performance = ga_performance;
    evaluation.sa_performance = sa_performance;
    
    fprintf('  解评估完成，最优方法: %s，目标值: %.4f\n', ...
            evaluation.best_method, evaluation.best_objective);
end

function objective_value = calculate_objective_function(solution, problem_def)
    % 计算目标函数值
    
    % 解码决策变量
    variables = decode_solution(solution, problem_def.decision_variables);
    
    % 计算性能指标
    performance = calculate_performance_metrics(solution, problem_def);
    
    % 多目标加权
    weights = problem_def.objectives.weights;
    
    % 标准化指标 (0-1范围)
    efficiency_score = 1 / (1 + performance.avg_transfer_time / 10 + performance.avg_waiting_time / 15);
    cost_score = 1 / (1 + performance.total_cost / 50000);
    satisfaction_score = performance.passenger_satisfaction;
    
    % 计算加权目标函数 (越小越好)
    objective_value = weights(1) * (1 - efficiency_score) + ...
                     weights(2) * (1 - cost_score) + ...
                     weights(3) * (1 - satisfaction_score);
    
    % 添加约束惩罚
    penalty = calculate_constraint_penalty(variables, performance, problem_def);
    objective_value = objective_value + penalty;
end

function performance = calculate_performance_metrics(solution, problem_def)
    % 计算性能指标
    
    variables = decode_solution(solution, problem_def.decision_variables);
    params = problem_def.params;
    
    performance = struct();
    
    % 1. 平均换乘时间
    base_transfer_time = 8.5; % 基准换乘时间
    service_factor = mean(variables.service_intervals) / 10; % 服务间隔影响
    station_factor = sum(variables.station_activation) / 5; % 站点密度影响
    
    performance.avg_transfer_time = base_transfer_time * service_factor * (1 - 0.3 * station_factor);
    
    % 2. 平均等待时间
    base_waiting_time = 12.0;
    frequency_factor = mean(60 ./ variables.service_intervals) / 6; % 发车频率影响
    
    performance.avg_waiting_time = base_waiting_time / frequency_factor;
    
    % 3. 乘客满意度
    transfer_satisfaction = 1 - (performance.avg_transfer_time - 5) / 15; % 5-20分钟映射到1-0
    waiting_satisfaction = 1 - (performance.avg_waiting_time - 5) / 20;   % 5-25分钟映射到1-0
    service_satisfaction = sum(variables.station_activation) / 5;         % 站点数量影响
    
    performance.passenger_satisfaction = max(0, min(1, ...
        0.4 * transfer_satisfaction + 0.4 * waiting_satisfaction + 0.2 * service_satisfaction));
    
    % 4. 车辆利用率
    total_capacity = sum(variables.vehicle_allocation .* variables.capacity_multiplier * 150); % 假设单车容量150
    estimated_demand = params.data.total_passengers * 0.6; % 60%使用公交
    
    performance.vehicle_utilization = min(1, estimated_demand / total_capacity);
    
    % 5. 总运营成本
    % 车辆运营成本
    vehicle_cost = sum(variables.vehicle_allocation) * params.cost.vehicle_depreciation * 3; % 3个班次
    
    % 燃油成本
    fuel_cost = sum(variables.vehicle_allocation .* (60 ./ variables.service_intervals)) * ...
               params.cost.fuel_cost_per_km * 15 * 2; % 往返15公里
    
    % 人工成本
    labor_cost = sum(variables.vehicle_allocation) * params.cost.driver_cost_per_hour * 2; % 2小时
    
    % 站点成本
    station_cost = sum(variables.station_activation) * params.cost.station_operation * 2;
    
    performance.total_cost = vehicle_cost + fuel_cost + labor_cost + station_cost;
end

function penalty = calculate_constraint_penalty(variables, performance, problem_def)
    % 计算约束违反惩罚
    
    penalty = 0;
    constraints = problem_def.constraints;
    
    % 1. 车辆总数约束
    total_vehicles_used = sum(variables.vehicle_allocation);
    if total_vehicles_used > constraints.total_vehicles
        penalty = penalty + 100 * (total_vehicles_used - constraints.total_vehicles);
    end
    
    % 2. 最大等待时间约束
    if performance.avg_waiting_time > constraints.max_waiting_time
        penalty = penalty + 50 * (performance.avg_waiting_time - constraints.max_waiting_time);
    end
    
    % 3. 运营成本约束
    if performance.total_cost > constraints.max_total_cost
        penalty = penalty + 0.001 * (performance.total_cost - constraints.max_total_cost);
    end
    
    % 4. 最小服务覆盖约束
    coverage_ratio = sum(variables.station_activation) / length(variables.station_activation);
    if coverage_ratio < constraints.min_coverage_ratio * 0.6 % 放宽到60%
        penalty = penalty + 200 * (constraints.min_coverage_ratio * 0.6 - coverage_ratio);
    end
end

function variables = decode_solution(solution, decision_vars)
    % 解码解向量为决策变量
    
    variables = struct();
    idx = 1;
    
    % 1. 服务间隔
    dim = decision_vars.service_intervals.dimension;
    variables.service_intervals = solution(idx:idx+dim-1);
    idx = idx + dim;
    
    % 2. 车辆分配
    dim = decision_vars.vehicle_allocation.dimension;
    variables.vehicle_allocation = round(solution(idx:idx+dim-1));
    variables.vehicle_allocation = max(variables.vehicle_allocation, 1); % 最少1辆
    idx = idx + dim;
    
    % 3. 站点激活
    dim = decision_vars.station_activation.dimension;
    variables.station_activation = solution(idx:idx+dim-1) > 0.5;
    idx = idx + dim;
    
    % 4. 运力倍数
    dim = decision_vars.capacity_multiplier.dimension;
    variables.capacity_multiplier = solution(idx:idx+dim-1);
end

function schedule = generate_schedule(best_solution, problem_def, logit_results, params)
    % 生成最终调度方案
    
    fprintf('  生成最终调度方案...\n');
    
    variables = decode_solution(best_solution, problem_def.decision_variables);
    
    schedule = struct();
    schedule.solution_vector = best_solution;
    schedule.variables = variables;
    
    % 生成详细时刻表
    schedule.timetable = generate_timetable(variables, params);
    
    % 生成车辆调度计划
    schedule.vehicle_schedule = generate_vehicle_schedule(variables, params);
    
    % 生成站点配置
    schedule.station_config = generate_station_configuration(variables, params);
    
    % 计算详细性能指标
    schedule.performance = calculate_performance_metrics(best_solution, problem_def);
    
    % 生成应急预案
    schedule.emergency_plan = generate_emergency_plan(variables, params);
    
    fprintf('  调度方案生成完成\n');
end

function timetable = generate_timetable(variables, params)
    % 生成时刻表
    
    num_routes = length(variables.service_intervals);
    time_horizon = params.data.time_window;
    
    timetable = struct();
    
    for route = 1:num_routes
        interval = variables.service_intervals(route);
        num_vehicles = variables.vehicle_allocation(route);
        
        % 生成发车时间
        departure_times = 0:interval:time_horizon;
        
        % 考虑多车辆的发车间隔调整
        if num_vehicles > 1
            vehicle_interval = interval / num_vehicles;
            all_departures = [];
            for v = 1:num_vehicles
                vehicle_departures = (v-1)*vehicle_interval:interval:time_horizon;
                all_departures = [all_departures, vehicle_departures];
            end
            departure_times = sort(all_departures);
        end
        
        timetable.route(route).departures = departure_times;
        timetable.route(route).interval = interval;
        timetable.route(route).num_vehicles = num_vehicles;
        timetable.route(route).capacity_multiplier = variables.capacity_multiplier(route);
    end
    
    timetable.total_trips = sum(arrayfun(@(x) length(x.departures), timetable.route));
end

function vehicle_schedule = generate_vehicle_schedule(variables, params)
    % 生成车辆调度计划
    
    vehicle_schedule = struct();
    vehicle_id = 1;
    
    for route = 1:length(variables.vehicle_allocation)
        num_vehicles = variables.vehicle_allocation(route);
        
        for v = 1:num_vehicles
            schedule_item = struct();
            schedule_item.vehicle_id = vehicle_id;
            schedule_item.route_id = route;
            schedule_item.capacity = 150 * variables.capacity_multiplier(route);
            schedule_item.start_time = 0;
            schedule_item.end_time = params.data.time_window;
            schedule_item.status = 'active';
            
            vehicle_schedule.vehicle(vehicle_id) = schedule_item;
            vehicle_id = vehicle_id + 1;
        end
    end
    
    vehicle_schedule.total_vehicles = vehicle_id - 1;
end

function station_config = generate_station_configuration(variables, params)
    % 生成站点配置
    
    station_config = struct();
    
    % 常规站点
    for i = 1:params.data.num_stations
        station_config.regular(i).station_id = i;
        station_config.regular(i).name = sprintf('Station_%d', i);
        station_config.regular(i).capacity = params.constraints.max_station_capacity;
        station_config.regular(i).status = 'active';
    end
    
    % 临时站点
    temp_station_id = params.data.num_stations + 1;
    for i = 1:length(variables.station_activation)
        station_config.temporary(i).station_id = temp_station_id;
        station_config.temporary(i).name = sprintf('Temp_Station_%d', i);
        station_config.temporary(i).capacity = 200;
        station_config.temporary(i).status = variables.station_activation(i);
        station_config.temporary(i).activated = variables.station_activation(i);
        temp_station_id = temp_station_id + 1;
    end
    
    station_config.total_active = params.data.num_stations + sum(variables.station_activation);
end

function emergency_plan = generate_emergency_plan(variables, params)
    % 生成应急预案
    
    emergency_plan = struct();
    
    % 备用运力
    emergency_plan.backup_vehicles = max(3, floor(sum(variables.vehicle_allocation) * 0.2));
    
    % 应急站点
    emergency_plan.emergency_stations = find(~variables.station_activation);
    
    % 调度策略
    emergency_plan.strategies = {
        '增发临时班次',
        '激活备用站点', 
        '调用应急车辆',
        '实施分流策略',
        '启动疏散预案'
    };
    
    % 触发条件
    emergency_plan.triggers = struct();
    emergency_plan.triggers.high_demand = params.data.total_passengers * 1.3;
    emergency_plan.triggers.severe_delay = 20; % 分钟
    emergency_plan.triggers.station_overflow = params.constraints.max_station_capacity * 1.1;
end

function improvements = calculate_improvements(final_schedule, params)
    % 计算改善指标
    
    fprintf('  计算性能改善...\n');
    
    improvements = struct();
    
    % 基准值
    baseline = params.baseline;
    
    % 当前值
    current = final_schedule.performance;
    
    % 计算改善率
    improvements.transfer_time = (baseline.avg_transfer_time - current.avg_transfer_time) / baseline.avg_transfer_time;
    improvements.waiting_time = (baseline.avg_waiting_time - current.avg_waiting_time) / baseline.avg_waiting_time;
    improvements.satisfaction = (current.passenger_satisfaction - baseline.passenger_satisfaction) / baseline.passenger_satisfaction;
    improvements.cost_reduction = (baseline.total_cost - current.total_cost) / baseline.total_cost;
    improvements.utilization = (current.vehicle_utilization - baseline.vehicle_utilization) / baseline.vehicle_utilization;
    
    % 综合改善指数
    improvements.overall_index = (improvements.transfer_time + improvements.waiting_time + ...
                                 improvements.satisfaction - improvements.cost_reduction + ...
                                 improvements.utilization) / 5;
    
    fprintf('  性能改善计算完成\n');
end

function robustness = perform_robustness_analysis(best_solution, problem_def, params)
    % 鲁棒性分析
    
    fprintf('  执行鲁棒性分析...\n');
    
    robustness = struct();
    
    % 需求波动测试
    demand_variations = [0.7, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3];
    performance_under_variation = zeros(length(demand_variations), 5);
    
    for i = 1:length(demand_variations)
        % 修改需求参数
        modified_params = params;
        modified_params.data.total_passengers = params.data.total_passengers * demand_variations(i);
        
        % 重新计算性能
        modified_problem = problem_def;
        modified_problem.params = modified_params;
        
        performance = calculate_performance_metrics(best_solution, modified_problem);
        
        performance_under_variation(i, :) = [
            performance.avg_transfer_time,
            performance.avg_waiting_time,
            performance.passenger_satisfaction,
            performance.vehicle_utilization,
            performance.total_cost / 1000  % 转为千元
        ];
    end
    
    robustness.demand_variations = demand_variations;
    robustness.performance_matrix = performance_under_variation;
    
    % 计算稳定性指标
    robustness.stability_metrics = struct();
    robustness.stability_metrics.transfer_time_cv = std(performance_under_variation(:, 1)) / mean(performance_under_variation(:, 1));
    robustness.stability_metrics.waiting_time_cv = std(performance_under_variation(:, 2)) / mean(performance_under_variation(:, 2));
    robustness.stability_metrics.satisfaction_cv = std(performance_under_variation(:, 3)) / mean(performance_under_variation(:, 3));
    
    % 鲁棒性评分 (变异系数越小越鲁棒)
    avg_cv = (robustness.stability_metrics.transfer_time_cv + ...
             robustness.stability_metrics.waiting_time_cv + ...
             robustness.stability_metrics.satisfaction_cv) / 3;
    
    robustness.robustness_score = 1 / (1 + avg_cv); % 0-1之间，越接近1越鲁棒
    
    fprintf('  鲁棒性分析完成，鲁棒性评分: %.3f\n', robustness.robustness_score);
end

function print_optimization_summary(results)
    % 打印优化结果摘要
    
    fprintf('\n  === 优化结果摘要 ===\n');
    
    fprintf('  最优目标函数值: %.4f\n', results.best_objective);
    fprintf('  优化方法: %s\n', results.solution_evaluation.best_method);
    
    fprintf('\n  关键性能指标:\n');
    fprintf('    平均换乘时间: %.2f 分钟\n', results.avg_transfer_time);
    fprintf('    平均等待时间: %.2f 分钟\n', results.avg_waiting_time);
    fprintf('    乘客满意度: %.1f%%\n', results.passenger_satisfaction * 100);
    fprintf('    车辆利用率: %.1f%%\n', results.vehicle_utilization * 100);
    fprintf('    总运营成本: %.0f 元\n', results.total_cost);
    
    if isfield(results, 'improvement')
        fprintf('\n  性能改善:\n');
        fprintf('    换乘时间改善: %.1f%%\n', results.improvement.transfer_time * 100);
        fprintf('    等待时间改善: %.1f%%\n', results.improvement.waiting_time * 100);
        fprintf('    满意度提升: %.1f%%\n', results.improvement.satisfaction * 100);
        fprintf('    成本节约: %.1f%%\n', results.improvement.cost_reduction * 100);
    end
    
    if isfield(results, 'robustness_analysis')
        fprintf('\n  鲁棒性评分: %.3f\n', results.robustness_analysis.robustness_score);
    end
    
    fprintf('  ==================\n\n');
end