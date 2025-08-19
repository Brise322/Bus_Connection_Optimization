% main.m
% 大型活动聚集区多模式公交接驳优化系统主程序
% 一键运行整个项目

function main()
    clc; close all; clear;
    
    fprintf('========================================\n');
    fprintf('大型活动聚集区多模式公交接驳优化系统\n');
    fprintf('========================================\n');
    
    % 记录开始时间
    start_time = tic;
    
    try
        % 1. 初始化配置参数
        fprintf('\n[1/6] 正在加载配置参数...\n');
        params = config();
        fprintf('配置加载完成！\n');
        
        % 2. 数据预处理
        fprintf('\n[2/6] 正在进行数据预处理...\n');
        processed_data = data_processor(params);
        fprintf('数据预处理完成！共处理 %d 条记录\n', size(processed_data.passenger_flow, 1));
        
        % 3. 客流聚类分析
        fprintf('\n[3/6] 正在进行客流聚类分析...\n');
        cluster_results = clustering(processed_data, params);
        fprintf('聚类分析完成！识别出 %d 类出行群体\n', params.clustering.k);
        
        % 4. 出行选择建模(Logit模型)
        fprintf('\n[4/6] 正在构建出行选择模型...\n');
        logit_results = logit_model(cluster_results, params);
        fprintf('Logit模型构建完成！模型拟合优度: %.3f\n', logit_results.goodness_of_fit);
        
        % 5. 多目标优化求解
        fprintf('\n[5/6] 正在进行多目标优化求解...\n');
        optimization_results = optimization(logit_results, params);
        fprintf('优化求解完成！目标函数值: %.4f\n', optimization_results.best_objective);
        
        % 6. 结果可视化和输出
        fprintf('\n[6/6] 正在生成结果可视化...\n');
        visualization(optimization_results, params);
        fprintf('可视化完成！\n');
        
        % 保存完整结果
        save_results(optimization_results, params);
        
        % 计算总耗时
        total_time = toc(start_time);
        
        fprintf('\n========================================\n');
        fprintf('项目运行完成！\n');
        fprintf('总耗时: %.2f 秒\n', total_time);
        fprintf('结果已保存至 results/ 目录\n');
        fprintf('========================================\n');
        
        % 显示关键结果
        display_key_results(optimization_results);
        
    catch ME
        fprintf('\n错误发生: %s\n', ME.message);
        fprintf('错误位置: %s (第 %d 行)\n', ME.stack(1).name, ME.stack(1).line);
        rethrow(ME);
    end
end

function save_results(optimization_results, params)
    % 保存优化结果到文件
    
    % 确保结果目录存在
    if ~exist('../../results/outputs', 'dir')
        mkdir('../../results/outputs');
    end
    
    % 保存主要结果
    results_file = '../../results/outputs/optimization_results.mat';
    save(results_file, 'optimization_results', 'params');
    
    % 保存CSV格式的关键指标
    key_metrics = table(...
        optimization_results.best_objective, ...
        optimization_results.avg_transfer_time, ...
        optimization_results.avg_waiting_time, ...
        optimization_results.passenger_satisfaction, ...
        optimization_results.vehicle_utilization, ...
        optimization_results.total_cost, ...
        'VariableNames', {'Objective_Value', 'Avg_Transfer_Time', 'Avg_Waiting_Time', ...
                         'Passenger_Satisfaction', 'Vehicle_Utilization', 'Total_Cost'});
    
    writetable(key_metrics, '../../results/outputs/key_metrics.csv');
    
    fprintf('结果已保存至: %s\n', results_file);
end

function display_key_results(results)
    % 显示关键优化结果
    
    fprintf('\n========== 关键优化结果 ==========\n');
    fprintf('目标函数值: %.4f\n', results.best_objective);
    fprintf('平均换乘时间: %.2f 分钟\n', results.avg_transfer_time);
    fprintf('平均等待时间: %.2f 分钟\n', results.avg_waiting_time);
    fprintf('乘客满意度: %.1f%%\n', results.passenger_satisfaction * 100);
    fprintf('车辆利用率: %.1f%%\n', results.vehicle_utilization * 100);
    fprintf('总运营成本: %.0f 元\n', results.total_cost);
    
    % 显示改善效果
    if isfield(results, 'improvement')
        fprintf('\n========== 改善效果 ==========\n');
        fprintf('换乘时间改善: %.1f%%\n', results.improvement.transfer_time * 100);
        fprintf('等待时间改善: %.1f%%\n', results.improvement.waiting_time * 100);
        fprintf('满意度提升: %.1f%%\n', results.improvement.satisfaction * 100);
        fprintf('成本节约: %.1f%%\n', results.improvement.cost_reduction * 100);
    end
    
    fprintf('================================\n');
end

% 辅助函数：检查必要文件是否存在
function check_dependencies()
    required_files = {'config.m', 'data_processor.m', 'clustering.m', ...
                     'logit_model.m', 'optimization.m', 'visualization.m', 'utils.m'};
    
    missing_files = {};
    for i = 1:length(required_files)
        if ~exist(required_files{i}, 'file')
            missing_files{end+1} = required_files{i};
        end
    end
    
    if ~isempty(missing_files)
        error('缺少必要文件: %s', strjoin(missing_files, ', '));
    end
end

% 检查数据文件是否存在
function check_data_files()
    data_dir = '../../data/raw/';
    required_data = {'passenger_flow.csv', 'od_matrix.csv', 'ic_card_data.csv', ...
                    'gps_trajectory.csv', 'station_info.csv', 'route_info.csv', ...
                    'passenger_survey.csv'};
    
    missing_data = {};
    for i = 1:length(required_data)
        if ~exist([data_dir, required_data{i}], 'file')
            missing_data{end+1} = required_data{i};
        end
    end
    
    if ~isempty(missing_data)
        fprintf('警告: 缺少数据文件: %s\n', strjoin(missing_data, ', '));
        fprintf('请先运行 Python 数据生成器: python data_generator.py\n');
        error('数据文件不完整');
    end
end