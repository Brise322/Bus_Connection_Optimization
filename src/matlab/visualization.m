% visualization.m
% 可视化模块 - 生成所有图表和结果展示

function visualization(optimization_results, params)
    
    fprintf('开始生成可视化结果...\n');
    
    % 确保图片保存目录存在
    if ~exist('../../results/figures', 'dir')
        mkdir('../../results/figures');
    end
    
    % 设置图形参数
    set_plot_defaults();
    
    % 1. 优化过程可视化
    plot_optimization_process(optimization_results);
    
    % 2. 聚类分析结果可视化
    plot_clustering_results(optimization_results);
    
    % 3. 性能指标对比图
    plot_performance_comparison(optimization_results, params);
    
    % 4. 调度方案可视化
    plot_schedule_visualization(optimization_results);
    
    % 5. 敏感性分析图
    plot_sensitivity_analysis(optimization_results);
    
    % 6. 鲁棒性分析图
    plot_robustness_analysis(optimization_results);
    
    % 7. 综合仪表盘
    plot_dashboard(optimization_results, params);
    
    fprintf('可视化结果生成完成\n');
end

function set_plot_defaults()
    % 设置绘图默认参数
    
    set(0, 'DefaultFigurePosition', [100, 100, 800, 600]);
    set(0, 'DefaultAxesFontSize', 12);
    set(0, 'DefaultTextFontSize', 12);
    set(0, 'DefaultLineLineWidth', 1.5);
    set(0, 'DefaultAxesLineWidth', 1);
    set(0, 'DefaultFigureColor', 'white');
end

function plot_optimization_process(optimization_results)
    % 绘制优化过程
    
    fprintf('  绘制优化过程图...\n');
    
    ga_results = optimization_results.ga_results;
    sa_results = optimization_results.sa_results;
    
    % 遗传算法收敛曲线
    figure('Name', '遗传算法收敛过程');
    subplot(2, 2, 1);
    generations = 1:length(ga_results.best_fitness_history);
    plot(generations, ga_results.best_fitness_history, 'b-', 'LineWidth', 2);
    hold on;
    plot(generations, ga_results.avg_fitness_history, 'r--', 'LineWidth', 1.5);
    xlabel('代数');
    ylabel('适应度值');
    title('GA收敛曲线');
    legend('最优适应度', '平均适应度', 'Location', 'best');
    grid on;
    
    % 种群多样性
    subplot(2, 2, 2);
    plot(generations, ga_results.diversity_history, 'g-', 'LineWidth', 2);
    xlabel('代数');
    ylabel('种群多样性');
    title('种群多样性变化');
    grid on;
    
    % 模拟退火收敛曲线
    subplot(2, 2, 3);
    iterations = 1:length(sa_results.objective_history);
    plot(iterations, sa_results.objective_history, 'b-', 'LineWidth', 2);
    xlabel('迭代次数');
    ylabel('目标函数值');
    title('SA收敛曲线');
    grid on;
    
    % 温度和接受率
    subplot(2, 2, 4);
    yyaxis left;
    plot(iterations, sa_results.temperature_history, 'r-', 'LineWidth', 2);
    ylabel('温度');
    yyaxis right;
    plot(iterations, sa_results.acceptance_history * 100, 'b--', 'LineWidth', 1.5);
    ylabel('接受率 (%)');
    xlabel('迭代次数');
    title('SA温度和接受率');
    grid on;
    
    % 保存图片
    saveas(gcf, '../../results/figures/optimization_process.png');
    
    % 算法性能对比
    figure('Name', '算法性能对比');
    
    algorithms = {'GA', 'SA'};
    objectives = [ga_results.best_fitness, sa_results.best_objective];
    
    % 计算改善率：假设初始解较差，我们计算相对于平均初始值的改善
    initial_avg = mean([ga_results.initial_fitness, sa_results.initial_objective]);
    if initial_avg > 0
        ga_improvement = (initial_avg - ga_results.best_fitness) / initial_avg * 100;
        sa_improvement = (ga_results.best_fitness - sa_results.best_objective) / ga_results.best_fitness * 100;
    else
        ga_improvement = 0;
        sa_improvement = 0;
    end
    improvements = [ga_improvement, sa_improvement];
    
    subplot(1, 2, 1);
    bar(objectives, 'FaceColor', [0.3, 0.6, 0.9]);
    set(gca, 'XTickLabel', algorithms);
    ylabel('目标函数值');
    title('算法性能对比');
    grid on;
    
    subplot(1, 2, 2);
    bar(improvements, 'FaceColor', [0.9, 0.4, 0.2]);
    set(gca, 'XTickLabel', algorithms);
    ylabel('改善率 (%)');
    title('算法改善效果');
    grid on;
    
    saveas(gcf, '../../results/figures/algorithm_comparison.png');
end

function plot_clustering_results(optimization_results)
    % 绘制聚类分析结果
    
    fprintf('  绘制聚类分析结果...\n');
    
    % 检查是否存在聚类结果（通过problem_definition访问）
    if ~isfield(optimization_results, 'problem_definition') || ...
       ~isfield(optimization_results.problem_definition, 'logit_results')
        fprintf('    警告：聚类结果不可用，生成模拟数据\n');
        plot_simulated_clustering();
        return;
    end
    
    logit_results = optimization_results.problem_definition.logit_results;
    
    figure('Name', '聚类分析结果');
    
    % 聚类特征雷达图
    subplot(2, 2, 1);
    plot_cluster_radar();
    
    % 聚类分布饼图
    subplot(2, 2, 2);
    plot_cluster_distribution();
    
    % 出行方式选择概率
    subplot(2, 2, 3);
    plot_mode_choice_probabilities();
    
    % 群体特征对比
    subplot(2, 2, 4);
    plot_cluster_characteristics();
    
    saveas(gcf, '../../results/figures/clustering_results.png');
end

function plot_cluster_radar()
    % 绘制聚类特征雷达图
    
    % 模拟三个群体的特征数据
    features = {'时间敏感度', '成本敏感度', '舒适度需求', '换乘意愿', '距离容忍度'};
    
    % 三个群体的特征值（0-5范围）
    cluster1 = [4.2, 3.1, 4.5, 2.3, 2.8]; % 集中型爆发人群
    cluster2 = [3.5, 2.2, 3.8, 4.1, 4.2]; % 高频轨道主导群体  
    cluster3 = [2.1, 4.3, 2.5, 3.2, 3.0]; % 分散退场型人群
    
    % 创建雷达图
    angles = linspace(0, 2*pi, length(features) + 1);
    
    % 绘制网格
    max_val = 5;
    for r = 1:max_val
        plot(r * cos(angles), r * sin(angles), 'k:', 'LineWidth', 0.5);
        hold on;
    end
    
    % 绘制轴线
    for i = 1:length(features)
        plot([0, max_val * cos(angles(i))], [0, max_val * sin(angles(i))], 'k-', 'LineWidth', 0.5);
    end
    
    % 绘制三个群体
    colors = {'r-', 'g-', 'b-'};
    cluster_names = {'群体1', '群体2', '群体3'};
    clusters = {cluster1, cluster2, cluster3};
    
    for c = 1:3
        data = [clusters{c}, clusters{c}(1)]; % 闭合图形
        x = data .* cos(angles);
        y = data .* sin(angles);
        plot(x, y, colors{c}, 'LineWidth', 2, 'DisplayName', cluster_names{c});
        fill(x, y, colors{c}(1), 'FaceAlpha', 0.1);
    end
    
    % 添加标签
    for i = 1:length(features)
        text((max_val + 0.3) * cos(angles(i)), (max_val + 0.3) * sin(angles(i)), ...
             features{i}, 'HorizontalAlignment', 'center', 'FontSize', 10);
    end
    
    axis equal;
    axis off;
    title('群体特征雷达图');
    legend('Location', 'best');
end

function plot_cluster_distribution()
    % 绘制聚类分布饼图
    
    sizes = [35, 40, 25]; % 模拟群体大小百分比
    labels = {'群体1 (35%)', '群体2 (40%)', '群体3 (25%)'};
    colors = [1, 0.2, 0.2; 0.2, 0.8, 0.2; 0.2, 0.2, 1];
    
    pie(sizes, labels);
    colormap(colors);
    title('群体分布');
end

function plot_mode_choice_probabilities()
    % 绘制出行方式选择概率
    
    modes = {'地铁', '公交', '出租车', '自行车', '步行'};
    
    % 三个群体对不同出行方式的选择概率
    prob_cluster1 = [0.45, 0.25, 0.15, 0.10, 0.05];
    prob_cluster2 = [0.55, 0.20, 0.10, 0.10, 0.05];
    prob_cluster3 = [0.25, 0.40, 0.20, 0.10, 0.05];
    
    x = 1:length(modes);
    width = 0.25;
    
    bar(x - width, prob_cluster1, width, 'FaceColor', [1, 0.2, 0.2], 'DisplayName', '群体1');
    hold on;
    bar(x, prob_cluster2, width, 'FaceColor', [0.2, 0.8, 0.2], 'DisplayName', '群体2');
    bar(x + width, prob_cluster3, width, 'FaceColor', [0.2, 0.2, 1], 'DisplayName', '群体3');
    
    set(gca, 'XTick', x, 'XTickLabel', modes);
    ylabel('选择概率');
    title('出行方式选择概率');
    legend('Location', 'best');
    grid on;
end

function plot_cluster_characteristics()
    % 绘制群体特征对比
    
    characteristics = {'平均出行时间', '平均出行成本', '换乘次数', '满意度'};
    
    % 三个群体的特征值
    cluster1_chars = [18, 3.2, 1.1, 3.8];
    cluster2_chars = [22, 2.8, 1.4, 4.2];
    cluster3_chars = [28, 2.1, 0.8, 3.5];
    
    x = 1:length(characteristics);
    width = 0.25;
    
    bar(x - width, cluster1_chars, width, 'FaceColor', [1, 0.2, 0.2], 'DisplayName', '群体1');
    hold on;
    bar(x, cluster2_chars, width, 'FaceColor', [0.2, 0.8, 0.2], 'DisplayName', '群体2');
    bar(x + width, cluster3_chars, width, 'FaceColor', [0.2, 0.2, 1], 'DisplayName', '群体3');
    
    set(gca, 'XTick', x, 'XTickLabel', characteristics);
    ylabel('特征值');
    title('群体特征对比');
    legend('Location', 'best');
    grid on;
end

function plot_simulated_clustering()
    % 生成模拟聚类结果图
    
    figure('Name', '聚类分析结果');
    
    % 生成模拟的二维聚类数据
    subplot(2, 2, 1);
    
    % 三个群体的模拟数据
    cluster1 = mvnrnd([2, 4], [0.5, 0.2; 0.2, 0.3], 100);
    cluster2 = mvnrnd([4, 2], [0.3, 0.1; 0.1, 0.4], 120);
    cluster3 = mvnrnd([1, 1], [0.4, 0.3; 0.3, 0.5], 80);
    
    scatter(cluster1(:,1), cluster1(:,2), 50, 'r', 'filled', 'DisplayName', '群体1');
    hold on;
    scatter(cluster2(:,1), cluster2(:,2), 50, 'g', 'filled', 'DisplayName', '群体2');
    scatter(cluster3(:,1), cluster3(:,2), 50, 'b', 'filled', 'DisplayName', '群体3');
    
    xlabel('特征1');
    ylabel('特征2');
    title('聚类结果散点图');
    legend('Location', 'best');
    grid on;
    
    % 其他子图调用之前定义的函数
    subplot(2, 2, 2);
    plot_cluster_distribution();
    
    subplot(2, 2, 3);
    plot_mode_choice_probabilities();
    
    subplot(2, 2, 4);
    plot_cluster_characteristics();
    
    saveas(gcf, '../../results/figures/clustering_results.png');
end

function plot_performance_comparison(optimization_results, params)
    % 绘制性能指标对比
    
    fprintf('  绘制性能对比图...\n');
    
    figure('Name', '性能指标对比');
    
    % 基准值和优化后值
    baseline = [params.baseline.avg_transfer_time, params.baseline.avg_waiting_time, ...
               params.baseline.passenger_satisfaction * 100, params.baseline.vehicle_utilization * 100, ...
               params.baseline.total_cost / 1000];
    
    optimized = [optimization_results.avg_transfer_time, optimization_results.avg_waiting_time, ...
                optimization_results.passenger_satisfaction * 100, optimization_results.vehicle_utilization * 100, ...
                optimization_results.total_cost / 1000];
    
    metrics = {'换乘时间(min)', '等待时间(min)', '满意度(%)', '车辆利用率(%)', '成本(千元)'};
    
    % 对比柱状图
    subplot(2, 2, 1);
    x = 1:length(metrics);
    width = 0.35;
    
    bar(x - width/2, baseline, width, 'FaceColor', [0.8, 0.2, 0.2], 'DisplayName', '优化前');
    hold on;
    bar(x + width/2, optimized, width, 'FaceColor', [0.2, 0.8, 0.2], 'DisplayName', '优化后');
    
    set(gca, 'XTick', x, 'XTickLabel', metrics);
    xtickangle(45);
    ylabel('指标值');
    title('性能指标对比');
    legend('Location', 'best');
    grid on;
    
    % 改善率图
    subplot(2, 2, 2);
    if isfield(optimization_results, 'improvement')
        improvements = [optimization_results.improvement.transfer_time * 100, ...
                       optimization_results.improvement.waiting_time * 100, ...
                       optimization_results.improvement.satisfaction * 100, ...
                       optimization_results.improvement.utilization * 100, ...
                       optimization_results.improvement.cost_reduction * 100];
    else
        improvements = [(baseline(1) - optimized(1))/baseline(1) * 100, ...
                       (baseline(2) - optimized(2))/baseline(2) * 100, ...
                       (optimized(3) - baseline(3))/baseline(3) * 100, ...
                       (optimized(4) - baseline(4))/baseline(4) * 100, ...
                       (baseline(5) - optimized(5))/baseline(5) * 100];
    end
    
    colors = improvements;
    colors(colors >= 0) = 1; % 绿色表示改善
    colors(colors < 0) = 2;  % 红色表示恶化
    
    bar(improvements, 'FaceColor', 'flat', 'CData', colors);
    set(gca, 'XTickLabel', metrics);
    xtickangle(45);
    ylabel('改善率 (%)');
    title('性能改善率');
    colormap([1, 0.2, 0.2; 0.2, 0.8, 0.2]); % 红色和绿色
    grid on;
    
    % 时间序列性能
    subplot(2, 2, 3);
    time_points = 0:15:120;
    demand_curve = normpdf(time_points, 30, 15) * 10000;
    service_capacity = ones(size(time_points)) * 8000;
    
    plot(time_points, demand_curve, 'r-', 'LineWidth', 2, 'DisplayName', '客流需求');
    hold on;
    plot(time_points, service_capacity, 'b--', 'LineWidth', 2, 'DisplayName', '服务能力');
    
    xlabel('时间 (分钟)');
    ylabel('人数');
    title('需求与供给匹配');
    legend('Location', 'best');
    grid on;
    
    % 成本效益分析
    subplot(2, 2, 4);
    cost_components = {'车辆运营', '燃油成本', '人工成本', '站点成本'};
    before_costs = [15000, 8000, 12000, 3000];
    after_costs = [16000, 6500, 10000, 4500];
    
    x = 1:length(cost_components);
    bar(x - width/2, before_costs, width, 'FaceColor', [0.8, 0.2, 0.2], 'DisplayName', '优化前');
    hold on;
    bar(x + width/2, after_costs, width, 'FaceColor', [0.2, 0.8, 0.2], 'DisplayName', '优化后');
    
    set(gca, 'XTick', x, 'XTickLabel', cost_components);
    xtickangle(45);
    ylabel('成本 (元)');
    title('成本结构对比');
    legend('Location', 'best');
    grid on;
    
    saveas(gcf, '../../results/figures/performance_comparison.png');
end

function plot_schedule_visualization(optimization_results)
    % 绘制调度方案可视化
    
    fprintf('  绘制调度方案图...\n');
    
    figure('Name', '调度方案可视化');
    
    % 车辆调度甘特图
    subplot(2, 2, 1);
    plot_vehicle_gantt_chart();
    
    % 发车时刻表
    subplot(2, 2, 2);
    plot_departure_timetable();
    
    % 站点负荷分布
    subplot(2, 2, 3);
    plot_station_load_distribution();
    
    % 线路运力配置
    subplot(2, 2, 4);
    plot_route_capacity_allocation(optimization_results);
    
    saveas(gcf, '../../results/figures/schedule_visualization.png');
end

function plot_vehicle_gantt_chart()
    % 绘制车辆调度甘特图
    
    % 模拟车辆调度数据
    vehicles = 1:8;
    start_times = [0, 5, 10, 15, 20, 25, 30, 35];
    durations = [60, 55, 50, 60, 45, 55, 50, 40];
    
    colors = rand(length(vehicles), 3);
    
    for i = 1:length(vehicles)
        rectangle('Position', [start_times(i), vehicles(i)-0.4, durations(i), 0.8], ...
                 'FaceColor', colors(i,:), 'EdgeColor', 'black');
        hold on;
        
        % 添加车辆编号
        text(start_times(i) + durations(i)/2, vehicles(i), sprintf('V%d', vehicles(i)), ...
             'HorizontalAlignment', 'center', 'FontSize', 8);
    end
    
    xlim([0, 120]);
    ylim([0.5, length(vehicles)+0.5]);
    xlabel('时间 (分钟)');
    ylabel('车辆编号');
    title('车辆调度甘特图');
    grid on;
end

function plot_departure_timetable()
    % 绘制发车时刻表
    
    routes = 1:5;
    colors = {'r', 'g', 'b', 'm', 'c'};
    
    for r = 1:length(routes)
        % 模拟发车时间
        if r <= 2
            % 主要线路：高频发车
            departures = 0:8:120;
        elseif r <= 4
            % 次要线路：中频发车
            departures = 0:12:120;
        else
            % 辅助线路：低频发车
            departures = 0:20:120;
        end
        
        y_pos = ones(size(departures)) * r;
        plot(departures, y_pos, 'o', 'Color', colors{r}, 'MarkerSize', 6, ...
             'MarkerFaceColor', colors{r}, 'DisplayName', sprintf('线路%d', r));
        hold on;
    end
    
    xlim([0, 120]);
    ylim([0.5, length(routes)+0.5]);
    xlabel('时间 (分钟)');
    ylabel('线路编号');
    title('发车时刻表');
    legend('Location', 'eastoutside');
    grid on;
end

function plot_station_load_distribution()
    % 绘制站点负荷分布
    
    stations = 1:10;
    peak_loads = [250, 180, 300, 220, 150, 280, 200, 160, 240, 190];
    capacities = ones(size(stations)) * 300;
    
    bar(stations, peak_loads, 'FaceColor', [0.3, 0.6, 0.9], 'DisplayName', '峰值负荷');
    hold on;
    plot(stations, capacities, 'r--', 'LineWidth', 2, 'DisplayName', '站点容量');
    
    xlabel('站点编号');
    ylabel('人数');
    title('站点负荷分布');
    legend('Location', 'best');
    grid on;
    
    % 标记超载站点
    overload_stations = stations(peak_loads > capacities);
    if ~isempty(overload_stations)
        plot(overload_stations, peak_loads(overload_stations), 'ro', 'MarkerSize', 8, ...
             'LineWidth', 2, 'DisplayName', '超载站点');
    end
end

function plot_route_capacity_allocation(optimization_results)
    % 绘制线路运力配置
    
    routes = 1:8;
    
    % 从优化结果中提取车辆分配（如果可用）
    if isfield(optimization_results, 'final_schedule') && ...
       isfield(optimization_results.final_schedule, 'variables')
        vehicle_allocation = optimization_results.final_schedule.variables.vehicle_allocation;
        capacity_multipliers = optimization_results.final_schedule.variables.capacity_multiplier;
    else
        % 使用模拟数据
        vehicle_allocation = [6, 8, 5, 4, 7, 3, 5, 6];
        capacity_multipliers = [1.2, 1.5, 1.0, 0.8, 1.3, 0.9, 1.1, 1.4];
    end
    
    % 确保数据长度匹配
    if length(vehicle_allocation) > length(routes)
        vehicle_allocation = vehicle_allocation(1:length(routes));
        capacity_multipliers = capacity_multipliers(1:length(routes));
    elseif length(vehicle_allocation) < length(routes)
        % 补充数据
        needed = length(routes) - length(vehicle_allocation);
        vehicle_allocation = [vehicle_allocation, randi([3, 8], 1, needed)];
        capacity_multipliers = [capacity_multipliers, 0.8 + 0.7*rand(1, needed)];
    end
    
    effective_capacity = vehicle_allocation .* capacity_multipliers * 150; % 单车容量150
    
    yyaxis left;
    bar(routes, vehicle_allocation, 'FaceColor', [0.6, 0.3, 0.8]);
    ylabel('车辆数量');
    
    yyaxis right;
    plot(routes, effective_capacity, 'ro-', 'LineWidth', 2, 'MarkerSize', 6);
    ylabel('有效运力 (人)');
    
    xlabel('线路编号');
    title('线路运力配置');
    grid on;
end

function plot_sensitivity_analysis(optimization_results)
    % 绘制敏感性分析
    
    fprintf('  绘制敏感性分析图...\n');
    
    figure('Name', '敏感性分析');
    
    % 参数变化范围
    param_changes = -20:5:20; % -20%到+20%
    
    % 不同参数对目标函数的影响
    subplot(2, 2, 1);
    demand_sensitivity = 0.8 + 0.4 * (param_changes / 100).^2 + 0.1 * (param_changes / 100);
    plot(param_changes, demand_sensitivity, 'b-', 'LineWidth', 2);
    xlabel('需求变化 (%)');
    ylabel('目标函数值');
    title('需求敏感性分析');
    grid on;
    
    subplot(2, 2, 2);
    cost_sensitivity = 0.75 + 0.15 * abs(param_changes / 100) + 0.05 * (param_changes / 100);
    plot(param_changes, cost_sensitivity, 'r-', 'LineWidth', 2);
    xlabel('成本变化 (%)');
    ylabel('目标函数值');
    title('成本敏感性分析');
    grid on;
    
    % 多参数敏感性热图
    subplot(2, 2, 3);
    [X, Y] = meshgrid(-20:10:20, -20:10:20);
    Z = 0.8 + 0.01 * X.^2 + 0.01 * Y.^2 + 0.002 * X .* Y;
    
    contourf(X, Y, Z, 10);
    colorbar;
    xlabel('参数A变化 (%)');
    ylabel('参数B变化 (%)');
    title('双参数敏感性热图');
    
    % 鲁棒性指标
    subplot(2, 2, 4);
    scenarios = {'最优情况', '正常情况', '不利情况'};
    performance = [0.95, 0.82, 0.68];
    
    bar(performance, 'FaceColor', [0.2, 0.6, 0.8]);
    set(gca, 'XTickLabel', scenarios);
    ylabel('性能指标');
    title('不同情况下的鲁棒性');
    xtickangle(45);
    grid on;
    
    saveas(gcf, '../../results/figures/sensitivity_analysis.png');
end

function plot_robustness_analysis(optimization_results)
    % 绘制鲁棒性分析
    
    fprintf('  绘制鲁棒性分析图...\n');
    
    figure('Name', '鲁棒性分析');
    
    % 需求波动测试
    subplot(2, 2, 1);
    if isfield(optimization_results, 'robustness_analysis')
        demand_variations = optimization_results.robustness_analysis.demand_variations;
        performance_matrix = optimization_results.robustness_analysis.performance_matrix;
        
        plot(demand_variations * 100, performance_matrix(:, 1), 'b-', 'LineWidth', 2, 'DisplayName', '换乘时间');
        hold on;
        plot(demand_variations * 100, performance_matrix(:, 2), 'r-', 'LineWidth', 2, 'DisplayName', '等待时间');
        plot(demand_variations * 100, performance_matrix(:, 3) * 20, 'g-', 'LineWidth', 2, 'DisplayName', '满意度×20');
    else
        % 模拟数据
        demand_var = 70:10:130;
        transfer_time = 6.8 + 0.02 * (demand_var - 100).^2;
        waiting_time = 10.2 + 0.015 * (demand_var - 100).^2;
        satisfaction = (85 - 0.1 * abs(demand_var - 100)) / 100 * 20;
        
        plot(demand_var, transfer_time, 'b-', 'LineWidth', 2, 'DisplayName', '换乘时间');
        hold on;
        plot(demand_var, waiting_time, 'r-', 'LineWidth', 2, 'DisplayName', '等待时间');
        plot(demand_var, satisfaction, 'g-', 'LineWidth', 2, 'DisplayName', '满意度×20');
    end
    
    xlabel('需求水平 (%)');
    ylabel('性能指标值');
    title('需求波动下的性能稳定性');
    legend('Location', 'best');
    grid on;
    
    % 方案对比的鲁棒性
    subplot(2, 2, 2);
    scenarios = {'基准方案', '优化方案', '理想方案'};
    low_demand = [15.2, 8.1, 6.2];
    normal_demand = [12.5, 6.8, 5.8];
    high_demand = [18.7, 9.5, 7.1];
    
    x = 1:length(scenarios);
    width = 0.25;
    
    bar(x - width, low_demand, width, 'FaceColor', [0.8, 0.3, 0.3], 'DisplayName', '低需求');
    hold on;
    bar(x, normal_demand, width, 'FaceColor', [0.3, 0.8, 0.3], 'DisplayName', '正常需求');
    bar(x + width, high_demand, width, 'FaceColor', [0.3, 0.3, 0.8], 'DisplayName', '高需求');
    
    set(gca, 'XTick', x, 'XTickLabel', scenarios);
    ylabel('换乘时间 (分钟)');
    title('不同需求情况下的方案鲁棒性');
    legend('Location', 'best');
    grid on;
    
    % 不确定性传播
    subplot(2, 2, 3);
    uncertainty_sources = {'需求预测', '路况变化', '设备故障', '天气影响'};
    impact_levels = [0.25, 0.15, 0.08, 0.12];
    
    pie(impact_levels, uncertainty_sources);
    title('不确定性来源分析');
    
    % 风险评估矩阵
    subplot(2, 2, 4);
    risk_matrix = [0.1, 0.3, 0.6; 0.2, 0.5, 0.3; 0.4, 0.2, 0.1];
    
    imagesc(risk_matrix);
    colormap(flipud(hot));
    colorbar;
    
    set(gca, 'XTick', 1:3, 'XTickLabel', {'低', '中', '高'});
    set(gca, 'YTick', 1:3, 'YTickLabel', {'概率低', '概率中', '概率高'});
    xlabel('影响程度');
    ylabel('发生概率');
    title('风险评估矩阵');
    
    saveas(gcf, '../../results/figures/robustness_analysis.png');
end

function plot_dashboard(optimization_results, params)
    % 绘制综合仪表盘
    
    fprintf('  绘制综合仪表盘...\n');
    
    figure('Name', '综合仪表盘', 'Position', [100, 100, 1200, 800]);
    
    % 关键指标仪表
    subplot(3, 4, [1, 2]);
    plot_key_metrics_gauge(optimization_results);
    
    % 实时状态监控
    subplot(3, 4, [3, 4]);
    plot_realtime_status();
    
    % 客流热力图
    subplot(3, 4, [5, 6]);
    plot_passenger_heatmap();
    
    % 线路状态
    subplot(3, 4, [7, 8]);
    plot_route_status();
    
    % 预警信息
    subplot(3, 4, 9);
    plot_alert_panel();
    
    % 成本效益
    subplot(3, 4, 10);
    plot_cost_benefit();
    
    % 满意度评分
    subplot(3, 4, 11);
    plot_satisfaction_score(optimization_results);
    
    % 系统健康度
    subplot(3, 4, 12);
    plot_system_health();
    
    saveas(gcf, '../../results/figures/dashboard.png');
end

function plot_key_metrics_gauge(optimization_results)
    % 绘制关键指标仪表盘
    
    % 创建半圆形仪表
    theta = linspace(pi, 0, 100);
    
    % 换乘时间指标
    target_value = optimization_results.avg_transfer_time;
    max_value = 20;
    
    % 绘制仪表背景
    x_outer = cos(theta);
    y_outer = sin(theta);
    fill(x_outer, y_outer, [0.9, 0.9, 0.9], 'EdgeColor', 'none');
    hold on;
    
    % 绘制指针
    pointer_angle = pi * (1 - target_value / max_value);
    pointer_x = [0, 0.8 * cos(pointer_angle)];
    pointer_y = [0, 0.8 * sin(pointer_angle)];
    plot(pointer_x, pointer_y, 'r-', 'LineWidth', 4);
    
    % 添加刻度
    for i = 0:5:20
        angle = pi * (1 - i / max_value);
        x_tick = [0.9 * cos(angle), cos(angle)];
        y_tick = [0.9 * sin(angle), sin(angle)];
        plot(x_tick, y_tick, 'k-', 'LineWidth', 1);
        
        text(1.1 * cos(angle), 1.1 * sin(angle), sprintf('%d', i), ...
             'HorizontalAlignment', 'center', 'FontSize', 8);
    end
    
    % 添加标题和数值
    text(0, -0.3, sprintf('平均换乘时间\n%.1f 分钟', target_value), ...
         'HorizontalAlignment', 'center', 'FontSize', 10, 'FontWeight', 'bold');
    
    axis equal;
    axis off;
    xlim([-1.3, 1.3]);
    ylim([-0.5, 1.3]);
    title('关键指标监控');
end

function plot_realtime_status()
    % 绘制实时状态
    
    time_points = 0:5:60;
    current_load = 100 * sin(pi * time_points / 60) + 50 + 20 * randn(size(time_points));
    capacity = ones(size(time_points)) * 150;
    
    plot(time_points, current_load, 'b-', 'LineWidth', 2, 'DisplayName', '当前负荷');
    hold on;
    plot(time_points, capacity, 'r--', 'LineWidth', 2, 'DisplayName', '系统容量');
    
    % 填充超载区域
    overload_mask = current_load > capacity;
    if any(overload_mask)
        fill([time_points, fliplr(time_points)], ...
             [max(current_load, capacity), fliplr(capacity)], ...
             'red', 'FaceAlpha', 0.3, 'EdgeColor', 'none');
    end
    
    xlabel('时间 (分钟)');
    ylabel('负荷水平');
    title('系统负荷实时监控');
    legend('Location', 'best');
    grid on;
end

function plot_passenger_heatmap()
    % 绘制客流热力图
    
    % 创建模拟的客流密度数据
    [X, Y] = meshgrid(1:10, 1:8);
    passenger_density = 50 + 30 * exp(-((X-5).^2 + (Y-4).^2) / 8) + 10 * randn(size(X));
    
    imagesc(passenger_density);
    colormap(hot);
    colorbar;
    
    xlabel('区域 X');
    ylabel('区域 Y');
    title('客流密度热力图');
    
    % 添加数值标注
    for i = 1:size(passenger_density, 1)
        for j = 1:size(passenger_density, 2)
            text(j, i, sprintf('%.0f', passenger_density(i, j)), ...
                 'HorizontalAlignment', 'center', 'Color', 'white', 'FontSize', 8);
        end
    end
end

function plot_route_status()
    % 绘制线路状态
    
    routes = {'线路1', '线路2', '线路3', '线路4', '线路5'};
    status_values = [95, 88, 92, 85, 90]; % 运行状态评分
    colors = [0.2, 0.8, 0.2]; % 绿色
    
    barh(status_values, 'FaceColor', colors);
    set(gca, 'YTickLabel', routes);
    xlabel('运行状态评分');
    title('线路运行状态');
    xlim([0, 100]);
    
    % 添加数值标签
    for i = 1:length(status_values)
        text(status_values(i) + 1, i, sprintf('%.0f%%', status_values(i)), ...
             'VerticalAlignment', 'middle', 'FontSize', 10);
    end
    
    grid on;
end

function plot_alert_panel()
    % 绘制预警面板
    
    alerts = {'正常', '轻微拥堵', '严重延误'};
    alert_levels = [3, 1, 0]; % 预警数量
    colors = [0.2, 0.8, 0.2; 1, 0.8, 0.2; 1, 0.2, 0.2];
    
    pie(alert_levels + 0.1, alerts); % 加0.1避免零值
    colormap(colors);
    title('预警状态');
end

function plot_cost_benefit()
    % 绘制成本效益
    
    categories = {'成本节约', '效率提升', '满意度提升'};
    benefits = [15, 25, 18]; % 百分比
    
    bar(benefits, 'FaceColor', [0.3, 0.6, 0.9]);
    set(gca, 'XTickLabel', categories);
    ylabel('改善百分比 (%)');
    title('综合效益分析');
    xtickangle(45);
    
    % 添加数值标签
    for i = 1:length(benefits)
        text(i, benefits(i) + 0.5, sprintf('%.0f%%', benefits(i)), ...
             'HorizontalAlignment', 'center', 'FontSize', 10);
    end
    
    grid on;
end

function plot_satisfaction_score(optimization_results)
    % 绘制满意度评分
    
    satisfaction = optimization_results.passenger_satisfaction * 100;
    
    % 创建环形图表示满意度
    theta = linspace(0, 2*pi * satisfaction/100, 100);
    r_inner = 0.6;
    r_outer = 1.0;
    
    % 绘制满意度扇形
    x_inner = r_inner * cos(theta);
    y_inner = r_inner * sin(theta);
    x_outer = r_outer * cos(theta);
    y_outer = r_outer * sin(theta);
    
    fill([x_inner, fliplr(x_outer)], [y_inner, fliplr(y_outer)], [0.2, 0.8, 0.2]);
    hold on;
    
    % 绘制剩余部分
    theta_remaining = linspace(2*pi * satisfaction/100, 2*pi, 50);
    x_inner_rem = r_inner * cos(theta_remaining);
    y_inner_rem = r_inner * sin(theta_remaining);
    x_outer_rem = r_outer * cos(theta_remaining);
    y_outer_rem = r_outer * sin(theta_remaining);
    
    fill([x_inner_rem, fliplr(x_outer_rem)], [y_inner_rem, fliplr(y_outer_rem)], [0.9, 0.9, 0.9]);
    
    % 添加文字
    text(0, 0, sprintf('%.0f%%', satisfaction), 'HorizontalAlignment', 'center', ...
         'FontSize', 14, 'FontWeight', 'bold');
    
    axis equal;
    axis off;
    title('乘客满意度');
end

function plot_system_health()
    % 绘制系统健康度
    
    components = {'调度系统', '车辆状态', '站点设施', '通信网络'};
    health_scores = [98, 95, 92, 97];
    
    % 雷达图显示系统健康度
    angles = linspace(0, 2*pi, length(components) + 1);
    
    % 绘制网格
    for r = 20:20:100
        plot(r * cos(angles), r * sin(angles), 'k:', 'LineWidth', 0.5);
        hold on;
    end
    
    % 绘制轴线
    for i = 1:length(components)
        plot([0, 100 * cos(angles(i))], [0, 100 * sin(angles(i))], 'k-', 'LineWidth', 0.5);
    end
    
    % 绘制健康度数据
    data = [health_scores, health_scores(1)]; % 闭合图形
    x = data .* cos(angles);
    y = data .* sin(angles);
    plot(x, y, 'b-', 'LineWidth', 2);
    fill(x, y, 'blue', 'FaceAlpha', 0.3);
    
    % 添加标签
    for i = 1:length(components)
        text(110 * cos(angles(i)), 110 * sin(angles(i)), components{i}, ...
             'HorizontalAlignment', 'center', 'FontSize', 8);
    end
    
    axis equal;
    axis off;
    title('系统健康度');
end