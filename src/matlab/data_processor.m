% data_processor.m
% 多源数据预处理模块 - 数据清洗、融合与特征提取

function processed_data = data_processor(params)
    
    fprintf('开始数据预处理...\n');
    
    % 1. 加载原始数据
    raw_data = load_raw_data();
    
    % 2. 数据清洗
    cleaned_data = data_cleaning(raw_data, params);
    
    % 3. 数据融合
    fused_data = data_fusion(cleaned_data, params);
    
    % 4. 特征工程
    processed_data = feature_engineering(fused_data, params);
    
    % 5. 数据质量报告
    generate_quality_report(processed_data);
    
    fprintf('数据预处理完成\n');
end

function raw_data = load_raw_data()
    % 加载所有原始数据文件
    
    data_dir = '../../data/raw/';
    
    fprintf('  正在加载原始数据...\n');
    
    % 检查数据文件是否存在
    required_files = {'passenger_flow.csv', 'od_matrix.csv', 'ic_card_data.csv', ...
                     'gps_trajectory.csv', 'station_info.csv', 'route_info.csv', ...
                     'passenger_survey.csv'};
    
    for i = 1:length(required_files)
        file_path = [data_dir, required_files{i}];
        if ~exist(file_path, 'file')
            error('数据文件不存在: %s', file_path);
        end
    end
    
    % 加载数据
    try
        raw_data.passenger_flow = readtable([data_dir, 'passenger_flow.csv']);
        raw_data.od_matrix = readtable([data_dir, 'od_matrix.csv']);
        raw_data.ic_card = readtable([data_dir, 'ic_card_data.csv']);
        raw_data.gps_trajectory = readtable([data_dir, 'gps_trajectory.csv']);
        raw_data.station_info = readtable([data_dir, 'station_info.csv']);
        raw_data.route_info = readtable([data_dir, 'route_info.csv']);
        raw_data.passenger_survey = readtable([data_dir, 'passenger_survey.csv']);
        
        fprintf('  原始数据加载完成: %d个数据表\n', length(fieldnames(raw_data)));
        
    catch ME
        error('数据加载失败: %s', ME.message);
    end
end

function cleaned_data = data_cleaning(raw_data, params)
    % 数据清洗：处理异常值、缺失值等
    
    fprintf('  正在进行数据清洗...\n');
    
    cleaned_data = raw_data;
    total_removed = 0;
    
    % 1. 清洗客流数据
    [cleaned_data.passenger_flow, removed1] = clean_passenger_flow(raw_data.passenger_flow, params);
    
    % 2. 清洗IC卡数据
    [cleaned_data.ic_card, removed2] = clean_ic_card_data(raw_data.ic_card, params);
    
    % 3. 清洗GPS轨迹数据
    [cleaned_data.gps_trajectory, removed3] = clean_gps_data(raw_data.gps_trajectory, params);
    
    % 4. 清洗调查数据
    [cleaned_data.passenger_survey, removed4] = clean_survey_data(raw_data.passenger_survey, params);
    
    total_removed = removed1 + removed2 + removed3 + removed4;
    
    fprintf('  数据清洗完成，移除异常记录: %d条\n', total_removed);
end

function [cleaned_flow, removed_count] = clean_passenger_flow(flow_data, params)
    % 清洗客流数据
    
    original_count = height(flow_data);
    
    % 移除异常值
    valid_idx = flow_data.time_point >= 0 & flow_data.time_point <= params.data.time_window & ...
                flow_data.passenger_count >= 0 & flow_data.passenger_count <= 5000 & ...
                flow_data.station_id >= 1 & flow_data.station_id <= params.data.num_stations;
    
    cleaned_flow = flow_data(valid_idx, :);
    
    % 处理缺失值 - 用相邻时间点的平均值填充
    for i = 1:height(cleaned_flow)
        if isnan(cleaned_flow.passenger_count(i))
            % 查找前后时间点的值进行插值
            same_station = cleaned_flow.station_id == cleaned_flow.station_id(i);
            nearby_times = abs(cleaned_flow.time_point - cleaned_flow.time_point(i)) <= 10;
            valid_nearby = same_station & nearby_times & ~isnan(cleaned_flow.passenger_count);
            
            if any(valid_nearby)
                cleaned_flow.passenger_count(i) = mean(cleaned_flow.passenger_count(valid_nearby));
            else
                cleaned_flow.passenger_count(i) = 0; % 默认为0
            end
        end
    end
    
    removed_count = original_count - height(cleaned_flow);
end

function [cleaned_ic, removed_count] = clean_ic_card_data(ic_data, params)
    % 清洗IC卡数据
    
    original_count = height(ic_data);
    
    % 数据有效性检查
    valid_idx = ic_data.board_time >= 0 & ic_data.alight_time <= params.data.time_window & ...
                ic_data.board_time < ic_data.alight_time & ... % 上车时间早于下车时间
                ic_data.board_station ~= ic_data.alight_station & ... % 上下车站点不同
                ic_data.route_id >= 1 & ic_data.route_id <= params.data.num_routes;
    
    cleaned_ic = ic_data(valid_idx, :);
    
    % 检测和处理行程时间异常
    travel_time = cleaned_ic.alight_time - cleaned_ic.board_time;
    
    % 移除行程时间过短或过长的记录
    reasonable_time_idx = travel_time >= 2 & travel_time <= 60; % 2-60分钟
    cleaned_ic = cleaned_ic(reasonable_time_idx, :);
    
    removed_count = original_count - height(cleaned_ic);
end

function [cleaned_gps, removed_count] = clean_gps_data(gps_data, params)
    % 清洗GPS数据
    
    original_count = height(gps_data);
    
    % 移除异常GPS点
    valid_idx = gps_data.speed >= 0 & gps_data.speed <= 80 & ... % 合理速度范围
                gps_data.occupancy_rate >= 0 & gps_data.occupancy_rate <= 1 & ... % 合理载客率
                gps_data.longitude > 117 & gps_data.longitude < 118 & ... % 合肥市经度范围
                gps_data.latitude > 31.5 & gps_data.latitude < 32.5; % 合肥市纬度范围
    
    cleaned_gps = gps_data(valid_idx, :);
    
    % 平滑处理速度数据（移动平均）
    unique_vehicles = unique(cleaned_gps.vehicle_id);
    for i = 1:length(unique_vehicles)
        vehicle_idx = cleaned_gps.vehicle_id == unique_vehicles(i);
        vehicle_data = cleaned_gps(vehicle_idx, :);
        
        if height(vehicle_data) > 5
            % 对速度进行5点移动平均
            vehicle_data = sortrows(vehicle_data, 'time');
            smoothed_speed = movmean(vehicle_data.speed, 5);
            cleaned_gps.speed(vehicle_idx) = smoothed_speed;
        end
    end
    
    removed_count = original_count - height(cleaned_gps);
end

function [cleaned_survey, removed_count] = clean_survey_data(survey_data, params)
    % 清洗调查数据
    
    original_count = height(survey_data);
    
    % 检查评分范围
    valid_idx = survey_data.time_sensitivity >= 1 & survey_data.time_sensitivity <= 5 & ...
                survey_data.cost_sensitivity >= 1 & survey_data.cost_sensitivity <= 5 & ...
                survey_data.comfort_preference >= 1 & survey_data.comfort_preference <= 5 & ...
                survey_data.transfer_tolerance >= 1 & survey_data.transfer_tolerance <= 5 & ...
                survey_data.max_waiting_time > 0 & survey_data.max_waiting_time <= 30 & ...
                survey_data.max_walking_distance > 0 & survey_data.max_walking_distance <= 1000;
    
    cleaned_survey = survey_data(valid_idx, :);
    
    removed_count = original_count - height(cleaned_survey);
end

function fused_data = data_fusion(cleaned_data, params)
    % 多源数据融合
    
    fprintf('  正在进行数据融合...\n');
    
    fused_data = cleaned_data;
    
    % 1. 时空网格统一
    fused_data.time_grid = create_time_grid(params);
    fused_data.spatial_grid = create_spatial_grid(cleaned_data.station_info);
    
    % 2. 客流与GPS数据时空匹配
    fused_data.flow_gps_matched = match_flow_gps(cleaned_data.passenger_flow, ...
                                                  cleaned_data.gps_trajectory, params);
    
    % 3. IC卡与客流数据关联
    fused_data.ic_flow_integrated = integrate_ic_flow(cleaned_data.ic_card, ...
                                                      cleaned_data.passenger_flow, params);
    
    fprintf('  数据融合完成\n');
end

function time_grid = create_time_grid(params)
    % 创建统一时间网格
    
    time_grid.intervals = 0:params.data.sampling_interval:params.data.time_window;
    time_grid.num_intervals = length(time_grid.intervals) - 1;
    time_grid.peak_intervals = find(time_grid.intervals >= 15 & time_grid.intervals <= 45);
end

function spatial_grid = create_spatial_grid(station_info)
    % 创建空间网格
    
    % 基于站点位置创建Voronoi图
    points = [station_info.longitude, station_info.latitude];
    
    spatial_grid.stations = station_info;
    spatial_grid.coordinates = points;
    spatial_grid.num_zones = height(station_info);
    
    % 计算站点间距离矩阵
    spatial_grid.distance_matrix = pdist2(points, points, 'euclidean');
end

function matched_data = match_flow_gps(flow_data, gps_data, params)
    % 客流与GPS数据时空匹配
    
    matched_data = [];
    
    % 为每个时间间隔匹配客流和车辆状态
    for t = 0:params.data.sampling_interval:params.data.time_window-params.data.sampling_interval
        time_window = [t, t + params.data.sampling_interval];
        
        % 该时间窗口内的客流
        flow_in_window = flow_data(flow_data.time_point >= time_window(1) & ...
                                  flow_data.time_point < time_window(2), :);
        
        % 该时间窗口内的GPS数据
        gps_in_window = gps_data(gps_data.time >= time_window(1) & ...
                                gps_data.time < time_window(2), :);
        
        if ~isempty(flow_in_window) && ~isempty(gps_in_window)
            % 计算该时间窗口的综合指标
            avg_demand = mean(flow_in_window.passenger_count);
            avg_speed = mean(gps_in_window.speed);
            avg_occupancy = mean(gps_in_window.occupancy_rate);
            
            matched_record = struct();
            matched_record.time_window = time_window;
            matched_record.avg_demand = avg_demand;
            matched_record.avg_speed = avg_speed;
            matched_record.avg_occupancy = avg_occupancy;
            matched_record.num_vehicles = length(unique(gps_in_window.vehicle_id));
            
            matched_data = [matched_data; matched_record];
        end
    end
end

function integrated_data = integrate_ic_flow(ic_data, flow_data, params)
    % IC卡与客流数据集成
    
    integrated_data = struct();
    
    % 按站点统计IC卡上下车人数
    station_boarding = groupsummary(ic_data, 'board_station', 'sum', 'card_id');
    station_alighting = groupsummary(ic_data, 'alight_station', 'sum', 'card_id');
    
    % 与客流密度数据关联
    integrated_data.station_flow = flow_data;
    integrated_data.ic_boarding = station_boarding;
    integrated_data.ic_alighting = station_alighting;
    
    % 计算站点负荷指数
    integrated_data.station_load_index = calculate_station_load(station_boarding, ...
                                                               station_alighting, flow_data);
end

function load_index = calculate_station_load(boarding, alighting, flow_data)
    % 计算站点负荷指数
    
    unique_stations = unique(flow_data.station_id);
    load_index = table();
    
    for i = 1:length(unique_stations)
        station_id = unique_stations(i);
        
        % 该站点的总客流
        station_flow = flow_data(flow_data.station_id == station_id, :);
        total_flow = sum(station_flow.passenger_count);
        
        % IC卡上下车人数
        board_idx = boarding.board_station == station_id;
        alight_idx = alighting.alight_station == station_id;
        
        board_count = 0; alight_count = 0;
        if any(board_idx), board_count = boarding.sum_card_id(board_idx); end
        if any(alight_idx), alight_count = alighting.sum_card_id(alight_idx); end
        
        % 负荷指数
        load_value = (board_count + alight_count) / max(total_flow, 1);
        
        load_index = [load_index; table(station_id, total_flow, board_count, ...
                                       alight_count, load_value)];
    end
end

function processed_data = feature_engineering(fused_data, params)
    % 特征工程：提取关键特征
    
    fprintf('  正在进行特征工程...\n');
    
    processed_data = fused_data;
    
    % 1. 时间特征
    processed_data.time_features = extract_time_features(fused_data, params);
    
    % 2. 空间特征  
    processed_data.spatial_features = extract_spatial_features(fused_data, params);
    
    % 3. 出行行为特征
    processed_data.behavior_features = extract_behavior_features(fused_data, params);
    
    % 4. 系统运行特征
    processed_data.system_features = extract_system_features(fused_data, params);
    
    fprintf('  特征工程完成，提取特征维度: %d\n', ...
            length(fieldnames(processed_data.time_features)) + ...
            length(fieldnames(processed_data.spatial_features)) + ...
            length(fieldnames(processed_data.behavior_features)) + ...
            length(fieldnames(processed_data.system_features)));
end

function time_features = extract_time_features(data, params)
    % 提取时间相关特征
    
    flow = data.passenger_flow;
    
    % 客流时间分布特征
    time_features.peak_hour_flow = max(grpstats(flow.passenger_count, ...
                                              discretize(flow.time_point, 8), @sum));
    time_features.total_flow = sum(flow.passenger_count);
    time_features.flow_variance = var(grpstats(flow.passenger_count, flow.time_point, @sum));
    
    % 客流时间集中度
    time_bins = discretize(flow.time_point, 12);
    bin_flows = accumarray(time_bins, flow.passenger_count, [], @sum);
    time_features.concentration_index = gini_coefficient(bin_flows);
    
    % 散场高峰特征
    peak_period = flow.time_point >= 15 & flow.time_point <= 45;
    time_features.peak_ratio = sum(flow.passenger_count(peak_period)) / ...
                              time_features.total_flow;
end

function spatial_features = extract_spatial_features(data, params)
    % 提取空间相关特征
    
    flow = data.passenger_flow;
    stations = data.station_info;
    
    % 空间分布不均匀度
    station_flows = grpstats(flow.passenger_count, flow.station_id, @sum);
    spatial_features.spatial_imbalance = std(station_flows) / mean(station_flows);
    
    % 站点服务半径覆盖
    spatial_features.coverage_ratio = calculate_coverage_ratio(stations);
    
    % 中心化程度
    spatial_features.centralization = calculate_centralization(flow, stations);
    
    % 热点站点识别
    [~, hot_stations] = maxk(station_flows, 3);
    spatial_features.hot_stations = hot_stations;
end

function behavior_features = extract_behavior_features(data, params)
    % 提取出行行为特征
    
    ic_data = data.ic_card;
    survey = data.passenger_survey;
    
    % 出行距离分布
    if ~isempty(ic_data)
        travel_times = ic_data.alight_time - ic_data.board_time;
        behavior_features.avg_travel_time = mean(travel_times);
        behavior_features.travel_time_std = std(travel_times);
    else
        behavior_features.avg_travel_time = 20; % 默认值
        behavior_features.travel_time_std = 8;
    end
    
    % 换乘行为分析
    transfer_count = count_transfers(ic_data);
    behavior_features.avg_transfers = mean(transfer_count);
    behavior_features.transfer_ratio = sum(transfer_count > 0) / length(transfer_count);
    
    % 偏好特征
    if ~isempty(survey)
        behavior_features.time_sensitivity = mean(survey.time_sensitivity);
        behavior_features.cost_sensitivity = mean(survey.cost_sensitivity);
        behavior_features.comfort_preference = mean(survey.comfort_preference);
    else
        % 默认值
        behavior_features.time_sensitivity = 3.2;
        behavior_features.cost_sensitivity = 3.5;
        behavior_features.comfort_preference = 3.8;
    end
end

function system_features = extract_system_features(data, params)
    % 提取系统运行特征
    
    gps = data.gps_trajectory;
    routes = data.route_info;
    
    % 系统运行效率
    if ~isempty(gps)
        system_features.avg_speed = mean(gps.speed);
        system_features.speed_variance = var(gps.speed);
        system_features.avg_occupancy = mean(gps.occupancy_rate);
    else
        system_features.avg_speed = 22;
        system_features.speed_variance = 25;
        system_features.avg_occupancy = 0.65;
    end
    
    % 线路特征
    if ~isempty(routes)
        system_features.avg_route_capacity = mean(routes.capacity);
        system_features.avg_frequency = mean(routes.frequency);
        system_features.system_coverage = sum(routes.length);
    else
        system_features.avg_route_capacity = 150;
        system_features.avg_frequency = 8;
        system_features.system_coverage = 120;
    end
end

% 辅助函数
function gini = gini_coefficient(values)
    % 计算基尼系数
    values = sort(values);
    n = length(values);
    index = (1:n)';
    gini = 2 * sum(index .* values) / (n * sum(values)) - (n + 1) / n;
end

function ratio = calculate_coverage_ratio(stations)
    % 计算覆盖率
    total_area = 100; % 简化假设总面积100平方公里
    covered_area = height(stations) * 3; % 每个站点覆盖3平方公里
    ratio = min(covered_area / total_area, 1);
end

function centralization = calculate_centralization(flow, stations)
    % 计算中心化程度
    station_flows = grpstats(flow.passenger_count, flow.station_id, @sum);
    max_flow = max(station_flows);
    total_flow = sum(station_flows);
    centralization = max_flow / total_flow;
end

function transfer_counts = count_transfers(ic_data)
    % 统计每个乘客的换乘次数
    if isempty(ic_data)
        transfer_counts = [];
        return;
    end
    
    % 按卡号分组，计算每张卡的刷卡次数
    card_trips = groupcounts(ic_data, 'card_id');
    transfer_counts = max(card_trips.GroupCount - 1, 0); % 换乘次数=刷卡次数-1
end

function generate_quality_report(processed_data)
    % 生成数据质量报告
    
    fprintf('\n  === 数据质量报告 ===\n');
    
    % 数据完整性
    fields = fieldnames(processed_data);
    fprintf('  数据表数量: %d\n', length(fields));
    
    % 关键指标
    if isfield(processed_data, 'passenger_flow')
        fprintf('  客流记录数: %d\n', height(processed_data.passenger_flow));
    end
    
    if isfield(processed_data, 'ic_card')
        fprintf('  IC卡记录数: %d\n', height(processed_data.ic_card));
    end
    
    if isfield(processed_data, 'gps_trajectory')
        fprintf('  GPS记录数: %d\n', height(processed_data.gps_trajectory));
    end
    
    % 特征统计
    if isfield(processed_data, 'time_features')
        fprintf('  时间特征数: %d\n', length(fieldnames(processed_data.time_features)));
    end
    
    fprintf('  ==================\n\n');
end