# 大型活动聚集区多模式公交接驳优化系统

## 项目概述

本项目是一个完整的交通优化系统，采用多源数据融合、聚类分析、选择建模和智能优化算法，解决大型活动期间的公交接驳优化问题。系统分为Python数据生成和MATLAB核心算法两个模块，实现了从数据模拟到最终优化方案的全流程自动化处理。

## 项目架构

```
Bus_Connection_Optimization/
├── data/
│   └── raw/                    # 原始模拟数据存储
├── src/
│   ├── python/
│   │   └── data_generator.py   # 多源交通数据生成器
│   └── matlab/
│       ├── main.m              # 主程序入口，控制整个优化流程
│       ├── config.m            # 全局参数配置文件
│       ├── data_processor.m    # 数据预处理和特征工程
│       ├── clustering.m        # K-means客流聚类分析
│       ├── logit_model.m       # 多项Logit选择模型构建
│       ├── optimization.m      # 优化问题定义和求解控制
│       ├── genetic_algorithm.m # 遗传算法核心实现
│       ├── simulated_annealing.m # 模拟退火算法实现
│       ├── visualization.m     # 结果可视化和图表生成
│       └── utils.m             # 通用工具函数库
├── results/
│   ├── figures/                # 生成的可视化图表
│   └── outputs/                # 数值结果和数据导出
└── README.md
```

## 使用方法

### 环境要求

**Python环境：**
- Python 3.7+
- numpy, pandas, matplotlib, scipy

**MATLAB环境：**
- MATLAB R2019b或更高版本
- Statistics and Machine Learning Toolbox
- Optimization Toolbox  
- Global Optimization Toolbox

### 完整运行流程

#### 1. 数据生成阶段
```bash
cd src/python
python data_generator.py
```

执行后将在 `data/raw/` 目录生成7个CSV数据文件：
- `passenger_flow.csv` - 时空客流分布数据（360条记录）
- `od_matrix.csv` - 起讫点需求矩阵（120条记录）
- `ic_card_data.csv` - IC卡刷卡交易记录（26000条记录）
- `gps_trajectory.csv` - 车辆GPS轨迹数据（2600条记录）
- `station_info.csv` - 站点基础信息（15个站点）
- `route_info.csv` - 公交线路信息（8条线路）
- `passenger_survey.csv` - 乘客偏好调查数据（2000份问卷）

#### 2. 优化系统执行
```matlab
cd src/matlab
main
```

或使用命令行方式：
```bash
/Applications/MATLAB_R2025a.app/bin/matlab -batch "run('main.m'); exit"
```

程序将按以下6个阶段自动执行：
1. **配置加载** - 读取和验证参数设置
2. **数据预处理** - 清洗、融合和特征工程
3. **聚类分析** - 识别乘客群体特征
4. **选择建模** - 构建Logit模型
5. **优化求解** - GA+SA混合算法优化
6. **结果可视化** - 生成图表和报告

## 核心算法详解

### 1. 数据预处理模块 (data_processor.m)

**主要功能：**
- **数据加载验证**：检查7个数据文件完整性
- **异常值处理**：使用IQR方法识别和移除离群值
- **时空特征工程**：提取22维特征包括时间模式、空间分布、出行行为等
- **数据融合**：将多源异构数据统一到标准格式

**核心函数：**
```matlab
function processed_data = data_processor(params)
    raw_data = load_raw_data();              % 加载原始数据
    cleaned_data = clean_data(raw_data);     % 数据清洗
    fused_data = fuse_data(cleaned_data);    % 数据融合
    processed_data = feature_engineering(fused_data); % 特征工程
end
```

### 2. 聚类分析模块 (clustering.m)

**算法实现：**
- **特征构建**：8维聚类特征矩阵（时间偏好、距离容忍度、成本敏感度、换乘意愿、舒适度需求、出行灵活性、服务期望、出行频率）
- **最优k值确定**：使用肘部法则计算二阶差分确定最优聚类数
- **K-means执行**：多次重复实验取最优结果
- **聚类验证**：计算轮廓系数和Davies-Bouldin指数评估质量

**核心算法流程：**
```matlab
function cluster_results = clustering(processed_data, params)
    feature_matrix = build_feature_matrix();      % 构建8维特征矩阵
    normalized_features = normalize_features();    % Z-score标准化
    optimal_k = determine_optimal_k();            % 肘部法则确定k值
    [labels, centroids] = perform_kmeans();       % 执行聚类
    cluster_analysis = analyze_clusters();        % 结果分析
    cluster_profiles = generate_profiles();       % 生成群体画像
end
```

### 3. 选择建模模块 (logit_model.m)

**模型架构：**
- **多项Logit模型**：5种交通方式（地铁、公交、出租车、自行车、步行）
- **分群建模策略**：为每个聚类群体独立估计模型参数
- **效用函数设计**：V = β₁×时间 + β₂×费用 + β₃×舒适度 + β₄×换乘次数 + ε
- **参数估计**：最大似然估计法

**算法流程：**
```matlab
function logit_results = logit_model(cluster_results, params)
    model_data = prepare_model_data();           % 准备建模数据
    choice_set = build_choice_set();             % 构建选择集合
    utility_functions = build_utility();         % 构建效用函数
    group_models = estimate_group_models();      % 分群体估计模型
    validation = validate_models();              % 模型验证
    predictions = generate_predictions();        % 生成预测
end
```

### 4. 优化算法模块 (optimization.m + genetic_algorithm.m + simulated_annealing.m)

**优化问题定义：**
- **决策变量**：29维向量包括发车间隔(8维)、车辆分配(8维)、站点激活(5维)、运力调配(8维)
- **目标函数**：min f(x) = 0.4×效率 + 0.3×成本 + 0.3×满意度
- **约束条件**：车辆总数≤120、发车间隔∈[3,15]分钟、站点容量限制

**遗传算法实现：**
```matlab
function ga_results = genetic_algorithm(problem_def, initial_solutions, params, obj_func)
    population = initialize_population(200);     % 初始化种群
    for generation = 1:max_generations
        fitness = evaluate_population();         % 适应度评估
        parents = selection(fitness);           % 锦标赛选择
        offspring = crossover(parents);         % 均匀交叉
        offspring = mutation(offspring);        % 自适应高斯变异
        population = environmental_selection(); % 精英保留
        if check_convergence() break; end      % 收敛检查
    end
end
```

**模拟退火实现：**
```matlab
function sa_results = simulated_annealing(initial_solution, problem_def, params, obj_func)
    current = initial_solution;
    temperature = initial_temp;
    while temperature > final_temp
        neighbor = generate_neighbor(current);   % 邻域生成
        delta = obj_func(neighbor) - obj_func(current);
        if delta < 0 || rand() < exp(-delta/temperature)
            current = neighbor;                 % 接受解
        end
        temperature = temperature * cooling_rate; % 降温
    end
end
```

### 5. 可视化模块 (visualization.m)

**生成图表类型：**
- `optimization_process.png` - GA/SA收敛曲线对比
- `algorithm_comparison.png` - 算法性能和改善效果对比
- `clustering_results.png` - 聚类结果散点图和质心分布
- `performance_comparison.png` - 优化前后关键指标对比
- `schedule_visualization.png` - 最优调度方案可视化
- `sensitivity_analysis.png` - 参数敏感性分析
- `robustness_analysis.png` - 鲁棒性测试结果
- `dashboard.png` - 综合性能仪表盘

## 运行结果

### 系统性能指标

**最终优化结果：**
- **目标函数值**：0.2543（越小越好）
- **平均换乘时间**：1.78分钟（改善85.7%）
- **平均等待时间**：3.60分钟（改善83.7%）
- **乘客满意度**：100.0%（提升47.1%）
- **车辆利用率**：100.0%
- **总运营成本**：41,600元（节约7.6%）

### 算法性能分析

**遗传算法表现：**
- 初始适应度：0.3449
- 最终适应度：0.2543
- 改善幅度：26.2%
- 收敛代数：56代

**模拟退火表现：**
- 在GA基础上改善：0.00%
- 说明GA已找到高质量解，SA无法进一步优化
- 这种情况表明GA的全局搜索能力强，已接近最优解

### 聚类分析结果

**识别出3类乘客群体：**
1. **群体1**（28.4%）：高时间偏好、距离容忍度、换乘意愿、舒适度需求、服务期望，低出行灵活性
2. **群体2**（29.5%）：高时间偏好、距离容忍度、换乘意愿、服务期望，低舒适度需求、出行灵活性  
3. **群体3**（42.2%）：高时间偏好、距离容忍度、服务期望，低换乘意愿、出行灵活性

**聚类质量指标：**
- 轮廓系数：0.207
- Davies-Bouldin指数：2.395

### Logit模型结果

**整体模型性能：**
- 拟合优度：-1.244
- 预测准确率：44.6%

**交通方式市场分额：**
- 地铁：42.0%（主要接驳方式，容量大速度快）
- 公交：4.8%（辅助接驳，特定线路）
- 出租车：6.8%（高端需求，快速直达）
- 自行车：7.5%（短距离环保选择）
- 步行：38.9%（近距离或配合其他方式）

## 参数配置

### 主要可调参数 (config.m)

**基础数据参数：**
```matlab
params.data.total_passengers = 65000;     % 总客流量
params.data.time_window = 120;            % 时间窗口(分钟)
params.data.num_stations = 15;            % 站点数量
params.data.num_routes = 8;               % 线路数量
params.data.num_vehicles = 120;           % 总车辆数
```

**优化算法参数：**
```matlab
% 遗传算法
params.ga.population_size = 200;          % 种群大小
params.ga.generations = 500;              % 最大代数
params.ga.crossover_rate = 0.8;           % 交叉概率
params.ga.mutation_rate = 0.05;           % 变异概率

% 模拟退火
params.sa.initial_temp = 100;             % 初始温度
params.sa.final_temp = 0.01;              % 终止温度
params.sa.cooling_rate = 0.93;            % 降温系数
params.sa.markov_length = 200;            % 马尔可夫链长度
```

**目标函数权重：**
```matlab
params.objective.w_efficiency = 0.4;      % 接驳效率权重
params.objective.w_cost = 0.3;            % 运营成本权重
params.objective.w_satisfaction = 0.3;    % 乘客满意度权重
```

## 系统特点

### 技术优势
1. **完整的优化流程**：从数据生成到结果输出的全自动化处理
2. **多算法融合**：GA全局搜索 + SA局部精调的混合策略
3. **个性化建模**：基于聚类的分群体Logit模型
4. **丰富的可视化**：8类专业图表全面展示结果

### 代码特点
1. **高度模块化**：每个算法独立实现，便于维护和扩展
2. **详细的过程输出**：实时显示运行状态和中间结果
3. **完善的错误处理**：数据验证和算法收敛性检查
4. **参数化设计**：所有关键参数可通过config.m调整
