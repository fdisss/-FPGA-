import cv2
import numpy as np
import matplotlib.pyplot as plt
from matplotlib import cm
from mpl_toolkits.mplot3d import Axes3D
from scipy import ndimage
import os

def load_videos(left_video_path, right_video_path):
    """加载左右眼视频"""
    left_cap = cv2.VideoCapture(left_video_path)
    right_cap = cv2.VideoCapture(right_video_path)
    
    if not left_cap.isOpened() or not right_cap.isOpened():
        raise ValueError("无法加载视频，请检查文件路径")
    
    # 获取视频信息
    fps = left_cap.get(cv2.CAP_PROP_FPS)
    width = int(left_cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    height = int(left_cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    total_frames = min(int(left_cap.get(cv2.CAP_PROP_FRAME_COUNT)), 
                      int(right_cap.get(cv2.CAP_PROP_FRAME_COUNT)))
    
    return left_cap, right_cap, fps, width, height, total_frames

def preprocess_images(left_gray, right_gray):
    """图像预处理以提高匹配质量"""
    # 使用CLAHE（对比度受限的自适应直方图均衡化）增强对比度
    clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8))
    left_eq = clahe.apply(left_gray)
    right_eq = clahe.apply(right_gray)
    
    # 使用双边滤波减少噪声同时保留边缘
    left_blur = cv2.bilateralFilter(left_eq, 9, 75, 75)
    right_blur = cv2.bilateralFilter(right_eq, 9, 75, 75)
    
    # 使用锐化滤波器增强边缘
    kernel = np.array([[-1,-1,-1], [-1,9,-1], [-1,-1,-1]])
    left_sharp = cv2.filter2D(left_blur, -1, kernel)
    right_sharp = cv2.filter2D(right_blur, -1, kernel)
    
    return left_sharp, right_sharp

def compute_disparity(left_gray, right_gray):
    """使用半全局立体匹配计算视差图 - 优化版本"""
    # 调整参数以获得更好的效果
    window_size = 5
    min_disp = 0
    num_disp = 16 * 8  # 增加视差范围以提高深度分辨率
    
    # 创建左右匹配器 - 优化参数
    left_matcher = cv2.StereoSGBM_create(
        minDisparity=min_disp,
        numDisparities=num_disp,
        blockSize=window_size,
        P1=8 * 3 * window_size ** 2,
        P2=32 * 3 * window_size ** 2,
        disp12MaxDiff=3,  # 减少最大差异
        uniquenessRatio=10,  # 降低唯一性比率
        speckleWindowSize=50,  # 减小斑点窗口
        speckleRange=1,  # 减小斑点范围
        preFilterCap=63,
        mode=cv2.STEREO_SGBM_MODE_HH  # 使用全动态规划
    )
    
    # 计算左视差图
    print("计算左视差图...")
    left_disp = left_matcher.compute(left_gray, right_gray).astype(np.float32) / 16.0
    
    # 创建右匹配器用于左右一致性检查
    right_matcher = cv2.ximgproc.createRightMatcher(left_matcher)
    print("计算右视差图...")
    right_disp = right_matcher.compute(right_gray, left_gray).astype(np.float32) / 16.0
    
    # 使用WLS滤波器优化视差图
    print("应用WLS滤波器...")
    lmbda = 8000  # 减少lambda值
    sigma = 1.0   # 减少sigma值
    wls_filter = cv2.ximgproc.createDisparityWLSFilter(left_matcher)
    wls_filter.setLambda(lmbda)
    wls_filter.setSigmaColor(sigma)
    
    # 设置置信度参数
    wls_filter.setDepthDiscontinuityRadius(3)
    
    filtered_disp = wls_filter.filter(left_disp, left_gray, disparity_map_right=right_disp)
    
    return filtered_disp

def postprocess_disparity(disparity):
    """对视差图进行后处理 - 优化版本"""
    # 将无效视差值设为0
    disparity[disparity <= 0] = 0
    
    # 使用更有效的噪声过滤
    # 首先应用中值滤波
    disparity_filtered = cv2.medianBlur(disparity, 5)
    
    # 使用双边滤波保留边缘
    disparity_filtered = cv2.bilateralFilter(disparity_filtered.astype(np.float32), 5, 50, 50)
    
    # 使用形态学操作填充小洞
    kernel_close = np.ones((3, 3), np.uint8)
    kernel_open = np.ones((2, 2), np.uint8)
    
    # 先开运算去除噪声点，再闭运算填充小洞
    disparity_filtered = cv2.morphologyEx(disparity_filtered, cv2.MORPH_OPEN, kernel_open)
    disparity_filtered = cv2.morphologyEx(disparity_filtered, cv2.MORPH_CLOSE, kernel_close)
    
    # 应用导向滤波器进一步平滑
    if disparity_filtered.max() > 0:
        guided_filter = cv2.ximgproc.createGuidedFilter(disparity_filtered.astype(np.uint8), 10, 0.1)
        disparity_filtered = guided_filter.filter(disparity_filtered)
    
    # 归一化视差图用于显示
    if disparity_filtered.max() > disparity_filtered.min():
        disparity_normalized = cv2.normalize(disparity_filtered, None, 0, 255, cv2.NORM_MINMAX)
        disparity_normalized = np.uint8(disparity_normalized)
    else:
        disparity_normalized = np.zeros_like(disparity_filtered, dtype=np.uint8)
    
    return disparity_filtered, disparity_normalized

def create_colored_depth(disparity_normalized):
    """创建彩色深度图 - 优化版本"""
    # 应用更好的颜色映射
    colored_depth = cv2.applyColorMap(disparity_normalized, cv2.COLORMAP_MAGMA)
    
    # 增强颜色对比度
    colored_depth = cv2.convertScaleAbs(colored_depth, alpha=1.2, beta=10)
    
    return colored_depth

def create_comparison_display(left_frame, right_frame, disparity_colored, disparity_processed):
    """创建左右视频和视差图的对比显示 - 优化版本"""
    # 调整大小为相同高度
    h, w = left_frame.shape[:2]
    target_height = h
    target_width = w
    
    left_resized = cv2.resize(left_frame, (target_width, target_height))
    right_resized = cv2.resize(right_frame, (target_width, target_height))
    disparity_resized = cv2.resize(disparity_colored, (target_width, target_height))
    
    # 创建灰度视差图用于显示
    if len(disparity_processed.shape) == 2:
        disparity_gray = cv2.normalize(disparity_processed, None, 0, 255, cv2.NORM_MINMAX)
        disparity_gray = np.uint8(disparity_gray)
        disparity_gray_colored = cv2.cvtColor(disparity_gray, cv2.COLOR_GRAY2BGR)
    else:
        disparity_gray_colored = disparity_processed
    
    disparity_gray_resized = cv2.resize(disparity_gray_colored, (target_width, target_height))
    
    # 创建顶部显示：左右视频
    top_display = np.hstack([left_resized, right_resized])
    
    # 创建底部显示：彩色视差图和灰度视差图
    bottom_display = np.hstack([disparity_resized, disparity_gray_resized])
    
    # 合并显示
    comparison_display = np.vstack([top_display, bottom_display])
    
    # 添加文字说明
    cv2.putText(comparison_display, "Left Video", (10, 30), 
                cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 255), 2)
    cv2.putText(comparison_display, "Right Video", (target_width + 10, 30), 
                cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 255), 2)
    cv2.putText(comparison_display, "Color Disparity", (10, target_height + 30), 
                cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 255), 2)
    cv2.putText(comparison_display, "Gray Disparity", (target_width + 10, target_height + 30), 
                cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 255), 2)
    
    return comparison_display

def process_video_frame(left_frame, right_frame):
    """处理单帧视频 - 优化版本"""
    # 转换为灰度图用于立体匹配
    left_gray = cv2.cvtColor(left_frame, cv2.COLOR_BGR2GRAY)
    right_gray = cv2.cvtColor(right_frame, cv2.COLOR_BGR2GRAY)
    
    # 检查图像是否有效
    if left_gray is None or right_gray is None:
        print("警告: 灰度转换失败")
        # 创建空的视差图
        h, w = left_frame.shape[:2]
        empty_disp = np.zeros((h, w), dtype=np.float32)
        empty_colored = np.zeros((h, w, 3), dtype=np.uint8)
        return empty_colored, empty_disp
    
    # 预处理
    left_preprocessed, right_preprocessed = preprocess_images(left_gray, right_gray)
    
    # 计算视差图
    disparity = compute_disparity(left_preprocessed, right_preprocessed)
    
    # 后处理
    disparity_processed, disparity_normalized = postprocess_disparity(disparity)
    
    # 创建彩色深度图
    colored_depth = create_colored_depth(disparity_normalized)
    
    return colored_depth, disparity_processed

def calibrate_stereo_camera(left_cap, right_cap, num_calibration_frames=10):
    """简单的立体相机校准（如果视频已经校准过可以跳过）"""
    print("执行简单的立体校准...")
    # 这里可以添加实际的相机校准代码
    # 目前返回单位矩阵作为占位符
    return np.eye(3), np.zeros((1,5))

def main(left_video_path, right_video_path, output_video_path="disparity_video.mp4"):
    """主函数 - 处理视频并生成视差图视频 - 优化版本"""
    # 1. 加载视频
    print("加载视频中...")
    left_cap, right_cap, fps, width, height, total_frames = load_videos(left_video_path, right_video_path)
    
    # 2. 设置输出视频
    output_width = width * 2
    output_height = height * 2
    fourcc = cv2.VideoWriter_fourcc(*'mp4v')
    out = cv2.VideoWriter(output_video_path, fourcc, fps, (output_width, output_height))
    
    # 3. 处理每一帧
    frame_count = 0
    print(f"开始处理视频，总帧数: {total_frames}")
    
    # 跳过前几帧（如果有黑帧）
    skip_frames = 5
    for _ in range(skip_frames):
        left_cap.read()
        right_cap.read()
        frame_count += 1
    
    while True:
        ret_left, left_frame = left_cap.read()
        ret_right, right_frame = right_cap.read()
        
        if not ret_left or not ret_right:
            break
        
        # 处理当前帧
        try:
            colored_depth, disparity_processed = process_video_frame(left_frame, right_frame)
            
            # 创建对比显示
            comparison_display = create_comparison_display(left_frame, right_frame, colored_depth, disparity_processed)
            
            # 写入输出视频
            out.write(comparison_display)
            
            # 显示进度
            frame_count += 1
            if frame_count % 10 == 0:  # 更频繁地显示进度
                print(f"处理进度: {frame_count}/{total_frames} ({frame_count/total_frames*100:.1f}%)")
            
            # 实时显示（可选）
            cv2.imshow('Stereo Video Processing', comparison_display)
            if cv2.waitKey(1) & 0xFF == ord('q'):
                break
                
        except Exception as e:
            print(f"处理帧 {frame_count} 时出错: {e}")
            continue
    
    # 4. 释放资源
    left_cap.release()
    right_cap.release()
    out.release()
    cv2.destroyAllWindows()
    
    print(f"处理完成！输出视频已保存为: {output_video_path}")
    print(f"总共处理了 {frame_count} 帧")

def generate_sample_frames(left_video_path, right_video_path, num_frames=5):
    """生成样本帧用于分析和调试 - 优化版本"""
    left_cap = cv2.VideoCapture(left_video_path)
    right_cap = cv2.VideoCapture(right_video_path)
    
    total_frames = min(int(left_cap.get(cv2.CAP_PROP_FRAME_COUNT)), 
                      int(right_cap.get(cv2.CAP_PROP_FRAME_COUNT)))
    
    # 选择均匀分布的帧（跳过开头）
    start_frame = min(10, total_frames // 10)
    sample_indices = np.linspace(start_frame, total_frames-1, num_frames, dtype=int)
    
    sample_results = []
    
    for i, frame_idx in enumerate(sample_indices):
        left_cap.set(cv2.CAP_PROP_POS_FRAMES, frame_idx)
        right_cap.set(cv2.CAP_PROP_POS_FRAMES, frame_idx)
        
        ret_left, left_frame = left_cap.read()
        ret_right, right_frame = right_cap.read()
        
        if ret_left and ret_right:
            print(f"处理样本帧 {i+1}/{num_frames} (索引: {frame_idx})")
            colored_depth, disparity_processed = process_video_frame(left_frame, right_frame)
            sample_results.append({
                'left_frame': left_frame,
                'right_frame': right_frame,
                'disparity_colored': colored_depth,
                'disparity_raw': disparity_processed,
                'frame_index': frame_idx
            })
    
    left_cap.release()
    right_cap.release()
    
    return sample_results

def visualize_sample_frames(sample_results):
    """可视化样本帧结果 - 优化版本"""
    num_samples = len(sample_results)
    fig, axes = plt.subplots(num_samples, 4, figsize=(20, 5*num_samples))
    
    if num_samples == 1:
        axes = [axes]
    
    for i, result in enumerate(sample_results):
        # 左眼图像
        axes[i][0].imshow(cv2.cvtColor(result['left_frame'], cv2.COLOR_BGR2RGB))
        axes[i][0].set_title(f'左眼图像 - 帧 {result["frame_index"]}')
        axes[i][0].axis('off')
        
        # 右眼图像
        axes[i][1].imshow(cv2.cvtColor(result['right_frame'], cv2.COLOR_BGR2RGB))
        axes[i][1].set_title(f'右眼图像 - 帧 {result["frame_index"]}')
        axes[i][1].axis('off')
        
        # 彩色视差图
        axes[i][2].imshow(cv2.cvtColor(result['disparity_colored'], cv2.COLOR_BGR2RGB))
        axes[i][2].set_title(f'彩色视差图 - 帧 {result["frame_index"]}')
        axes[i][2].axis('off')
        
        # 原始视差图
        disp_normalized = cv2.normalize(result['disparity_raw'], None, 0, 255, cv2.NORM_MINMAX)
        axes[i][3].imshow(disp_normalized, cmap='jet')
        axes[i][3].set_title(f'原始视差图 - 帧 {result["frame_index"]}')
        axes[i][3].axis('off')
    
    plt.tight_layout()
    plt.show()

def analyze_disparity_quality(disparity_map):
    """分析视差图质量"""
    valid_pixels = disparity_map[disparity_map > 0]
    
    if len(valid_pixels) > 0:
        quality_metrics = {
            'valid_pixels_ratio': len(valid_pixels) / disparity_map.size,
            'mean_disparity': np.mean(valid_pixels),
            'std_disparity': np.std(valid_pixels),
            'min_disparity': np.min(valid_pixels),
            'max_disparity': np.max(valid_pixels)
        }
        return quality_metrics
    else:
        return None

# 使用示例
if __name__ == "__main__":
    # 您的左右眼视频路径
    left_video_path = r"C:\Users\35734\Desktop\Stereo_Videos_Split\left_7_2025-09-29_17-03-41.avi"
    right_video_path = r"C:\Users\35734\Desktop\Stereo_Videos_Split\right_7_2025-09-29_17-03-41.avi"
    output_video_path = r"C:\Users\35734\Desktop\disparity_video_optimized.mp4"
    
    try:
        # 选项1: 直接处理整个视频
        print("开始处理立体视频...")
        main(left_video_path, right_video_path, output_video_path)
        
        # 选项2: 生成样本帧用于分析（取消注释以下行）
        # print("生成样本帧用于分析...")
        # sample_results = generate_sample_frames(left_video_path, right_video_path, num_frames=3)
        # visualize_sample_frames(sample_results)
        
        # 分析第一帧的质量
        # if sample_results:
        #     quality = analyze_disparity_quality(sample_results[0]['disparity_raw'])
        #     if quality:
        #         print("视差图质量分析:")
        #         for metric, value in quality.items():
        #             print(f"  {metric}: {value:.4f}")
        
    except Exception as e:
        print(f"错误: {e}")
        print("请确保提供了正确的视频路径，并安装了所有必要的库")
        import traceback
        traceback.print_exc()