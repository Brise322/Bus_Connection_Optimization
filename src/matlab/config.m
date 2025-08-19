% config.m
% 系统参数配置文件 - 集中管理所有参数

function params = config()
    
    % =============== 基础数据参数 ===============
    params.data.total_passengers = 65000;      % 总客流量
    params.data.time_window = 120;             % 时间窗口(分钟)
    params.data.num_stations = 15;             % 站点数量
    params.data.num_routes = 8;                % 线路数量
    params.data.num_vehicles = 45;             % 车辆数量
    params.data.sampling_interval = 5;         % 数据采样间隔(分钟)
    
    % =============== 聚类分析参数 ===============
    params.clustering.k = 3;                   % 聚类数量(C1/C2/C3群体)
    params.clustering.max_iter = 100;          % 最大迭代次数
    params.clustering.tolerance = 1e-4;        % 收敛容差
    params.clustering.num_runs = 10;           % 运行次数(选择最优)
    params.clustering.features = {'time_preference', 'distance_tolerance', ...
                                  'cost_sensitivity', 'transfer_willingness'}; % 聚类特征
    
    % =============== Logit模型参数 ===============
    params.logit.max_iter = 1000;              % 最大迭代次数
    params.logit.tolerance = 1e-6;             % 收敛容差
    params.logit.learning_rate = 0.01;         % 学习率
    params.logit.regularization = 0.001;       % 正则化参数
    params.logit.variables = {'waiting_time', 'transfer_count', 'travel_cost', ...
                             'comfort_score', 'walking_distance'};  % 解释变量
    
    % =============== 遗传算法参数 ===============
    params.ga.population_size = 200;           % 种群大小
    params.ga.generations = 500;               % 最大代数
    params.ga.crossover_rate = 0.8;            % 交叉概率
    params.ga.mutation_rate = 0.05;            % 变异概率
    params.ga.elite_ratio = 0.1;               % 精英保留比例
    params.ga.tournament_size = 5;             % 锦标赛选择大小
    params.ga.convergence_gen = 50;            % 收敛判断代数
    params.ga.convergence_tol = 0.001;         % 收敛容差
    
    % =============== 模拟退火参数 ===============
    params.sa.initial_temp = 100;              % 初始温度
    params.sa.final_temp = 0.01;               % 终止温度
    params.sa.cooling_rate = 0.93;             % 降温系数
    params.sa.markov_length = 200;             % 马尔可夫链长度
    params.sa.max_iter = 1000;                 % 最大迭代次数
    
    % =============== 优化目标权重 ===============
    params.objective.w_efficiency = 0.4;       % 接驳效率权重
    params.objective.w_cost = 0.3;             % 运营成本权重  
    params.objective.w_satisfaction = 0.3;     % 乘客满意度权重
    
    % 子目标权重
    params.objective.w_transfer_time = 0.5;    % 换乘时间权重
    params.objective.w_waiting_time = 0.3;     % 等待时间权重
    params.objective.w_travel_time = 0.2;      % 行程时间权重
    
    % =============== 约束条件参数 ===============
    params.constraints.max_station_capacity = 300;     % 站点最大容量(人)
    params.constraints.max_vehicle_capacity = 150;     % 车辆最大容量(人) 
    params.constraints.max_waiting_time = 15;          % 最大等待时间(分钟)
    params.constraints.max_transfer_time = 10;         % 最大换乘时间(分钟)
    params.constraints.min_service_interval = 3;       % 最小发车间隔(分钟)
    params.constraints.max_service_interval = 20;      % 最大发车间隔(分钟)
    params.constraints.coverage_requirement = 0.95;    % 服务覆盖率要求
    
    % =============== 运营成本参数 ===============
    params.cost.fuel_cost_per_km = 0.8;        % 燃油成本(元/公里)
    params.cost.driver_cost_per_hour = 50;     % 司机成本(元/小时)
    params.cost.maintenance_cost_per_km = 0.3; % 维护成本(元/公里)
    params.cost.vehicle_depreciation = 100;    % 车辆折旧(元/趟)
    params.cost.station_operation = 200;       % 站点运营成本(元/小时)
    
    % =============== 服务质量参数 ===============
    params.service.comfort_weight = 0.3;       % 舒适度权重
    params.service.punctuality_weight = 0.4;   % 准点率权重
    params.service.accessibility_weight = 0.3; % 便民性权重
    params.service.satisfaction_threshold = 0.8; % 满意度阈值
    
    % =============== 动态调度参数 ===============
    params.dynamic.update_interval = 15;       % 调度更新间隔(分钟)
    params.dynamic.demand_threshold = 1.2;     % 需求超载阈值(倍数)
    params.dynamic.emergency_vehicles = 0.2;   % 应急车辆比例
    params.dynamic.congestion_threshold = 18;  % 拥堵判断阈值(km/h)
    
    % =============== 场景参数 ===============
    % 不同活动类型的参数调整
    params.scenario.event_type = 'concert';    % 活动类型: concert/sports/exhibition
    params.scenario.capacity_multiplier = 1.0; % 容量调整系数
    params.scenario.demand_multiplier = 1.0;   % 需求调整系数
    
    % 天气影响参数
    params.weather.rain_impact = 0.8;          % 雨天对步行的影响系数
    params.weather.temperature_impact = 0.1;   % 温度影响系数
    
    % =============== 输出控制参数 ===============
    params.output.save_intermediate = true;    % 是否保存中间结果
    params.output.plot_realtime = false;       % 是否实时绘图
    params.output.verbose_level = 2;           % 输出详细程度(0-3)
    params.output.export_format = {'mat', 'csv', 'xlsx'}; % 导出格式
    
    % =============== 验证基准参数 ===============
    % 用于对比的基准方案参数
    params.baseline.avg_transfer_time = 12.5;  % 基准换乘时间(分钟)
    params.baseline.avg_waiting_time = 22.1;   % 基准等待时间(分钟)
    params.baseline.passenger_satisfaction = 0.68; % 基准满意度
    params.baseline.vehicle_utilization = 0.85;    % 基准车辆利用率
    params.baseline.total_cost = 45000;            % 基准总成本(元)
    
    % =============== 计算派生参数 ===============
    % 根据基础参数计算的派生参数
    params.derived = calculate_derived_params(params);
    
    % =============== 参数验证 ===============
    validate_params(params);
    
    fprintf('参数配置完成: %d个主要参数组\n', length(fieldnames(params)));
end

function derived = calculate_derived_params(params)
    % 计算派生参数
    
    % 时间相关
    derived.num_time_slots = params.data.time_window / params.data.sampling_interval;
    derived.peak_duration = 30; % 高峰持续时间(分钟)
    derived.peak_start = 20;    % 高峰开始时间(分钟)
    
    % 容量相关
    derived.total_station_capacity = params.data.num_stations * params.constraints.max_station_capacity;
    derived.total_vehicle_capacity = params.data.num_vehicles * params.constraints.max_vehicle_capacity;
    derived.capacity_utilization_target = 0.85; % 目标容量利用率
    
    % 成本相关
    derived.avg_trip_distance = 8.5; % 平均行程距离(公里)
    derived.avg_trip_duration = 25;  % 平均行程时间(分钟)
    derived.cost_per_passenger = 3.5; % 平均每乘客成本(元)
    
    % 服务相关  
    derived.min_frequency = 60 / params.constraints.max_service_interval; % 最小发车频率(趟/小时)
    derived.max_frequency = 60 / params.constraints.min_service_interval; % 最大发车频率(趟/小时)
    
    % 优化相关
    derived.pareto_front_size = 50;   % 帕累托前沿解集大小
    derived.solution_space_size = params.data.num_routes * params.data.num_vehicles * 4; % 解空间大小
end

function validate_params(params)
    % 验证参数的合理性
    
    % 检查基本参数范围
    assert(params.data.total_passengers > 0, '总客流量必须大于0');
    assert(params.data.time_window > 0, '时间窗口必须大于0');
    assert(params.clustering.k >= 2 && params.clustering.k <= 10, '聚类数量应在2-10之间');
    
    % 检查权重参数
    weight_sum = params.objective.w_efficiency + params.objective.w_cost + params.objective.w_satisfaction;
    assert(abs(weight_sum - 1.0) < 1e-6, '目标权重之和必须等于1');
    
    sub_weight_sum = params.objective.w_transfer_time + params.objective.w_waiting_time + params.objective.w_travel_time;
    assert(abs(sub_weight_sum - 1.0) < 1e-6, '子目标权重之和必须等于1');
    
    % 检查约束合理性
    assert(params.constraints.max_waiting_time > 0, '最大等待时间必须大于0');
    assert(params.constraints.min_service_interval < params.constraints.max_service_interval, ...
           '最小发车间隔必须小于最大发车间隔');
    
    % 检查算法参数
    assert(params.ga.crossover_rate >= 0 && params.ga.crossover_rate <= 1, '交叉概率必须在[0,1]范围内');
    assert(params.ga.mutation_rate >= 0 && params.ga.mutation_rate <= 1, '变异概率必须在[0,1]范围内');
    assert(params.sa.initial_temp > params.sa.final_temp, '初始温度必须大于终止温度');
    
    fprintf('参数验证通过\n');
end