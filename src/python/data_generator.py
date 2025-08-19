# data_generator.py
# 多源数据模拟生成器 - 生成大型活动聚集区公交接驳相关数据

import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from scipy import stats
from datetime import datetime, timedelta
import os

class MultiSourceDataGenerator:
    def __init__(self):
        # 基础参数设置
        self.total_passengers = 65000  # 总客流量
        self.time_window = 120  # 时间窗口(分钟)
        self.num_stations = 15  # 站点数量
        self.num_routes = 8    # 线路数量
        self.num_vehicles = 45 # 车辆数量
        
        # 确保输出目录存在
        os.makedirs('../data/raw', exist_ok=True)
        
    def generate_passenger_flow_data(self):
        """生成客流时空分布数据"""
        print("正在生成客流数据...")
        
        # 时间分布：活动结束后客流集中(正态分布)
        time_points = np.arange(0, self.time_window, 5)  # 5分钟间隔
        peak_time = 20  # 散场后20分钟达到峰值
        
        # 基础客流分布(正态分布)
        base_flow = stats.norm.pdf(time_points, peak_time, 8) * self.total_passengers * 0.7
        
        # 添加随机波动
        noise = np.random.normal(0, base_flow * 0.1)
        passenger_flow = np.maximum(base_flow + noise, 0)
        
        # 空间分布：不同站点的客流分配
        station_weights = np.random.exponential(1, self.num_stations)
        station_weights = station_weights / np.sum(station_weights)
        
        # 生成每个站点每个时段的客流量
        flow_data = []
        for i, time_point in enumerate(time_points):
            total_flow = passenger_flow[i]
            for j in range(self.num_stations):
                station_flow = total_flow * station_weights[j] * np.random.normal(1, 0.2)
                station_flow = max(0, station_flow)
                
                flow_data.append({
                    'time_point': time_point,
                    'station_id': j + 1,
                    'passenger_count': int(station_flow),
                    'density': station_flow / 200,  # 假设站点容量200人
                    'waiting_time': np.random.exponential(8)  # 等待时间(分钟)
                })
        
        df_flow = pd.DataFrame(flow_data)
        df_flow.to_csv('../data/raw/passenger_flow.csv', index=False)
        print(f"客流数据已保存: {len(df_flow)} 条记录")
        
        return df_flow
    
    def generate_od_matrix(self):
        """生成OD起讫点矩阵"""
        print("正在生成OD矩阵...")
        
        # 模拟15个区域到活动中心的出行需求
        regions = [f'Region_{i+1}' for i in range(15)]
        venue = 'Sports_Center'
        
        od_data = []
        
        # 生成不同时段的OD需求
        for time_slot in range(0, self.time_window, 15):  # 15分钟时间片
            for region in regions:
                # 使用重力模型概念：距离越远需求越小
                distance = np.random.uniform(1, 25)  # 1-25公里
                base_demand = 1000 / (distance ** 0.5)  # 重力模型简化
                
                # 时间分布影响
                time_factor = stats.norm.pdf(time_slot, 20, 10)
                demand = base_demand * time_factor * np.random.normal(1, 0.3)
                demand = max(0, demand)
                
                od_data.append({
                    'time_slot': time_slot,
                    'origin': region,
                    'destination': venue,
                    'demand': int(demand),
                    'distance': round(distance, 2),
                    'travel_time': distance * np.random.uniform(1.5, 2.5)  # 出行时间
                })
        
        df_od = pd.DataFrame(od_data)
        df_od.to_csv('../data/raw/od_matrix.csv', index=False)
        print(f"OD矩阵已保存: {len(df_od)} 条记录")
        
        return df_od
    
    def generate_ic_card_data(self):
        """生成公交IC卡刷卡数据"""
        print("正在生成IC卡数据...")
        
        ic_data = []
        card_id = 100000
        
        # 模拟乘客刷卡记录
        for _ in range(int(self.total_passengers * 0.4)):  # 40%使用公交
            # 随机选择上车和下车站点
            board_station = np.random.randint(1, self.num_stations)
            alight_station = np.random.randint(1, self.num_stations)
            
            # 确保上下车站点不同
            while alight_station == board_station:
                alight_station = np.random.randint(1, self.num_stations)
            
            # 出行时间在散场高峰期集中
            board_time = np.random.normal(25, 15)  # 散场后平均25分钟上车
            board_time = max(0, min(board_time, self.time_window))
            
            travel_time = abs(alight_station - board_station) * np.random.uniform(3, 6)
            alight_time = board_time + travel_time
            
            ic_data.append({
                'card_id': card_id,
                'board_time': round(board_time, 2),
                'alight_time': round(alight_time, 2),
                'board_station': board_station,
                'alight_station': alight_station,
                'route_id': np.random.randint(1, self.num_routes + 1),
                'fare': np.random.choice([2.0, 3.0, 4.0], p=[0.6, 0.3, 0.1])
            })
            card_id += 1
        
        df_ic = pd.DataFrame(ic_data)
        df_ic.to_csv('../data/raw/ic_card_data.csv', index=False)
        print(f"IC卡数据已保存: {len(df_ic)} 条记录")
        
        return df_ic
    
    def generate_gps_trajectory(self):
        """生成车辆GPS轨迹数据"""
        print("正在生成GPS轨迹数据...")
        
        gps_data = []
        
        for vehicle_id in range(1, self.num_vehicles + 1):
            # 每辆车的运行时间
            start_time = np.random.uniform(0, 10)
            current_time = start_time
            
            # 模拟车辆在线路上的运行
            route_id = np.random.randint(1, self.num_routes + 1)
            
            while current_time < self.time_window:
                # 随机位置(简化为坐标)
                longitude = 117.2 + np.random.uniform(-0.05, 0.05)
                latitude = 31.8 + np.random.uniform(-0.05, 0.05)
                
                # 车速受拥堵影响
                if 15 <= current_time <= 45:  # 散场高峰期
                    speed = np.random.normal(15, 5)  # 拥堵时速度慢
                else:
                    speed = np.random.normal(25, 8)  # 正常速度
                
                speed = max(5, speed)  # 最低速度5km/h
                
                # 载客量
                if 20 <= current_time <= 40:  # 高峰期
                    occupancy = np.random.uniform(0.7, 1.0)  # 高载客率
                else:
                    occupancy = np.random.uniform(0.2, 0.6)  # 低载客率
                
                gps_data.append({
                    'vehicle_id': vehicle_id,
                    'time': round(current_time, 2),
                    'longitude': round(longitude, 6),
                    'latitude': round(latitude, 6),
                    'speed': round(speed, 2),
                    'occupancy_rate': round(occupancy, 3),
                    'route_id': route_id,
                    'status': 'running' if speed > 10 else 'congested'
                })
                
                # 下一个时间点
                current_time += np.random.uniform(1, 3)  # 1-3分钟间隔
        
        df_gps = pd.DataFrame(gps_data)
        df_gps.to_csv('../data/raw/gps_trajectory.csv', index=False)
        print(f"GPS轨迹数据已保存: {len(df_gps)} 条记录")
        
        return df_gps
    
    def generate_station_info(self):
        """生成站点信息数据"""
        print("正在生成站点信息...")
        
        station_data = []
        
        for station_id in range(1, self.num_stations + 1):
            station_data.append({
                'station_id': station_id,
                'station_name': f'Station_{station_id}',
                'longitude': 117.2 + np.random.uniform(-0.03, 0.03),
                'latitude': 31.8 + np.random.uniform(-0.03, 0.03),
                'capacity': np.random.randint(150, 300),  # 站点容量
                'platform_count': np.random.randint(2, 6),  # 站台数量
                'accessibility': np.random.choice(['high', 'medium', 'low'], p=[0.3, 0.5, 0.2]),
                'connection_metro': np.random.choice([0, 1], p=[0.7, 0.3]),  # 是否接地铁
                'distance_to_venue': np.random.uniform(0.5, 5.0)  # 到活动场馆距离(km)
            })
        
        df_station = pd.DataFrame(station_data)
        df_station.to_csv('../data/raw/station_info.csv', index=False)
        print(f"站点信息已保存: {len(df_station)} 条记录")
        
        return df_station
    
    def generate_route_info(self):
        """生成线路信息数据"""
        print("正在生成线路信息...")
        
        route_data = []
        
        for route_id in range(1, self.num_routes + 1):
            # 线路类型
            route_types = ['metro', 'bus', 'brt', 'shuttle']
            route_type = np.random.choice(route_types, p=[0.2, 0.5, 0.2, 0.1])
            
            # 根据线路类型设定运力参数
            if route_type == 'metro':
                capacity = np.random.randint(800, 1200)
                frequency = np.random.uniform(3, 6)  # 发车间隔(分钟)
            elif route_type == 'brt':
                capacity = np.random.randint(150, 200)
                frequency = np.random.uniform(5, 10)
            elif route_type == 'bus':
                capacity = np.random.randint(60, 90)
                frequency = np.random.uniform(8, 15)
            else:  # shuttle
                capacity = np.random.randint(20, 40)
                frequency = np.random.uniform(10, 20)
            
            route_data.append({
                'route_id': route_id,
                'route_name': f'{route_type.upper()}_{route_id}',
                'route_type': route_type,
                'capacity': capacity,
                'frequency': round(frequency, 2),
                'operating_speed': np.random.uniform(15, 35),  # 运营速度
                'length': np.random.uniform(8, 25),  # 线路长度(km)
                'stations_count': np.random.randint(8, 20),  # 站点数
                'fare': np.random.uniform(2.0, 5.0)  # 票价
            })
        
        df_route = pd.DataFrame(route_data)
        df_route.to_csv('../data/raw/route_info.csv', index=False)
        print(f"线路信息已保存: {len(df_route)} 条记录")
        
        return df_route
    
    def generate_passenger_survey(self):
        """生成乘客调查数据(用于Logit模型)"""
        print("正在生成乘客调查数据...")
        
        survey_data = []
        
        for passenger_id in range(1, 2001):  # 2000份调查
            # 乘客基本属性
            age = np.random.choice(['young', 'middle', 'elderly'], p=[0.4, 0.4, 0.2])
            income = np.random.choice(['low', 'medium', 'high'], p=[0.3, 0.5, 0.2])
            
            # 出行偏好打分(1-5分)
            time_sensitivity = np.random.randint(1, 6)  # 时间敏感度
            cost_sensitivity = np.random.randint(1, 6)  # 成本敏感度
            comfort_preference = np.random.randint(1, 6)  # 舒适度偏好
            transfer_tolerance = np.random.randint(1, 6)  # 换乘容忍度
            
            # 出行选择(基于偏好生成合理的选择)
            if time_sensitivity >= 4:
                preferred_mode = np.random.choice(['metro', 'taxi'], p=[0.7, 0.3])
            elif cost_sensitivity >= 4:
                preferred_mode = np.random.choice(['bus', 'metro'], p=[0.6, 0.4])
            else:
                preferred_mode = np.random.choice(['metro', 'bus', 'taxi', 'bike'], p=[0.4, 0.3, 0.2, 0.1])
            
            survey_data.append({
                'passenger_id': passenger_id,
                'age_group': age,
                'income_level': income,
                'time_sensitivity': time_sensitivity,
                'cost_sensitivity': cost_sensitivity,
                'comfort_preference': comfort_preference,
                'transfer_tolerance': transfer_tolerance,
                'preferred_mode': preferred_mode,
                'max_waiting_time': np.random.uniform(5, 20),  # 最大可接受等待时间
                'max_walking_distance': np.random.uniform(300, 800),  # 最大步行距离(米)
                'satisfaction_score': np.random.uniform(3, 5)  # 满意度评分
            })
        
        df_survey = pd.DataFrame(survey_data)
        df_survey.to_csv('../data/raw/passenger_survey.csv', index=False)
        print(f"乘客调查数据已保存: {len(df_survey)} 条记录")
        
        return df_survey
    
    def generate_all_data(self):
        """生成所有模拟数据"""
        print("开始生成多源数据集...")
        print("="*50)
        
        # 生成各类数据
        self.generate_passenger_flow_data()
        self.generate_od_matrix()
        self.generate_ic_card_data()
        self.generate_gps_trajectory()
        self.generate_station_info()
        self.generate_route_info()
        self.generate_passenger_survey()
        
        print("="*50)
        print("所有数据生成完成！")
        print("数据文件保存在: ../data/raw/ 目录")
        
        # 生成数据概览
        self.generate_data_summary()
    
    def generate_data_summary(self):
        """生成数据概览报告"""
        summary = {
            'generation_time': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
            'total_passengers': self.total_passengers,
            'time_window': self.time_window,
            'num_stations': self.num_stations,
            'num_routes': self.num_routes,
            'num_vehicles': self.num_vehicles,
            'data_files': [
                'passenger_flow.csv',
                'od_matrix.csv', 
                'ic_card_data.csv',
                'gps_trajectory.csv',
                'station_info.csv',
                'route_info.csv',
                'passenger_survey.csv'
            ]
        }
        
        # 保存概览
        import json
        with open('../data/raw/data_summary.json', 'w', encoding='utf-8') as f:
            json.dump(summary, f, indent=2, ensure_ascii=False)
        
        print(f"数据概览已保存: data_summary.json")

if __name__ == "__main__":
    generator = MultiSourceDataGenerator()
    generator.generate_all_data()
