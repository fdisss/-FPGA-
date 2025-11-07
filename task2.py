import cv2
import numpy as np
import os
import tkinter as tk
from tkinter import messagebox, ttk, filedialog
from PIL import Image, ImageTk
import threading
import time

class CameraProcessingApp:
    def __init__(self, root):
        self.root = root
        self.root.title("实时摄像头图像处理工具")
        self.root.config(bg="white")
        self.root.geometry("900x700")
        
        # 初始化摄像头
        self.cap = cv2.VideoCapture(0)
        if not self.cap.isOpened():
            messagebox.showerror("错误", "无法访问摄像头")
            self.root.destroy()
            return
        
        # 获取摄像头默认分辨率
        self.default_width = int(self.cap.get(cv2.CAP_PROP_FRAME_WIDTH))
        self.default_height = int(self.cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
        self.original_size = (self.default_width, self.default_height)
        
        # 当前帧
        self.current_frame = None
        self.processed_frame = None
        self.is_running = False
        
        # 插值方法映射表
        self.interpolation_methods = {
            "最近邻插值": cv2.INTER_NEAREST,
            "双线性插值": cv2.INTER_LINEAR,
            "双三次插值": cv2.INTER_CUBIC,
            "兰索斯插值": cv2.INTER_LANCZOS4
        }
        self.current_interpolation = "双线性插值"
        
        # 缩放比例变量
        self.scale_x = 100
        self.scale_y = 100
        
        # 透明度变量
        self.transparency = 0  # 0-100，0为不透明，100为完全透明
        
        # 创建界面
        self.create_widgets()
        
        # 开始摄像头捕获
        self.start_camera()
    
    def create_widgets(self):
        """创建界面组件"""
        # 控制面板
        control_frame = tk.Frame(self.root, bg="white", padx=10, pady=10)
        control_frame.pack(fill=tk.X)
        
        # 插值方法选择
        method_label = tk.Label(control_frame, text="插值方法:", bg="white")
        method_label.pack(side=tk.LEFT, padx=5)
        
        self.method_var = tk.StringVar(value=self.current_interpolation)
        method_combobox = ttk.Combobox(
            control_frame, 
            textvariable=self.method_var,
            values=list(self.interpolation_methods.keys()),
            state="readonly",
            width=12
        )
        method_combobox.pack(side=tk.LEFT, padx=5)
        method_combobox.bind("<<ComboboxSelected>>", self.on_method_change)
        
        # 横向缩放滑块
        self.scale_x_frame = tk.Frame(self.root, bg="white")
        self.scale_x_frame.pack(fill=tk.X, padx=20, pady=5)
        
        self.scale_x_label = tk.Label(
            self.scale_x_frame, 
            text="横向缩放: 100%", 
            bg="white",
            width=15,
            anchor=tk.W
        )
        self.scale_x_label.pack(side=tk.LEFT, padx=10)
        
        self.scale_x_slider = tk.Scale(
            self.scale_x_frame, 
            from_=10, to=500,
            orient=tk.HORIZONTAL, 
            command=self.update_scale_x,
            bg="white",
            length=400
        )
        self.scale_x_slider.set(100)
        self.scale_x_slider.pack(side=tk.LEFT, fill=tk.X, expand=True, padx=10)
        
        # 纵向缩放滑块
        self.scale_y_frame = tk.Frame(self.root, bg="white")
        self.scale_y_frame.pack(fill=tk.X, padx=20, pady=5)
        
        self.scale_y_label = tk.Label(
            self.scale_y_frame, 
            text="纵向缩放: 100%", 
            bg="white",
            width=15,
            anchor=tk.W
        )
        self.scale_y_label.pack(side=tk.LEFT, padx=10)
        
        self.scale_y_slider = tk.Scale(
            self.scale_y_frame, 
            from_=10, to=500,
            orient=tk.HORIZONTAL, 
            command=self.update_scale_y,
            bg="white",
            length=400
        )
        self.scale_y_slider.set(100)
        self.scale_y_slider.pack(side=tk.LEFT, fill=tk.X, expand=True, padx=10)
        
        # 透明度滑块
        self.transparency_frame = tk.Frame(self.root, bg="white")
        self.transparency_frame.pack(fill=tk.X, padx=20, pady=5)
        
        self.transparency_label = tk.Label(
            self.transparency_frame, 
            text="透明度: 0%（正常）", 
            bg="white",
            width=15,
            anchor=tk.W
        )
        self.transparency_label.pack(side=tk.LEFT, padx=10)
        
        self.transparency_slider = tk.Scale(
            self.transparency_frame, 
            from_=0, to=100,
            orient=tk.HORIZONTAL, 
            command=self.update_transparency,
            bg="white",
            length=400
        )
        self.transparency_slider.set(0)
        self.transparency_slider.pack(side=tk.LEFT, fill=tk.X, expand=True, padx=10)
        
        # 按钮区域
        button_frame = tk.Frame(self.root, bg="white")
        button_frame.pack(fill=tk.X, padx=20, pady=10)
        
        # 保存按钮
        self.save_button = tk.Button(
            button_frame,
            text="保存当前帧",
            command=self.save_image,
            bg="#4CAF50",
            fg="white",
            font=("Arial", 10, "bold"),
            padx=15,
            pady=5
        )
        self.save_button.pack(side=tk.RIGHT, padx=10)
        
        # 摄像头控制按钮
        self.camera_button = tk.Button(
            button_frame,
            text="停止摄像头",
            command=self.toggle_camera,
            bg="#f44336",
            fg="white",
            font=("Arial", 10, "bold"),
            padx=15,
            pady=5
        )
        self.camera_button.pack(side=tk.LEFT, padx=10)
        
        # 状态信息显示
        self.status_label = tk.Label(
            self.root, 
            text=f"摄像头状态: 运行中 | 原始分辨率: {self.default_width}x{self.default_height}", 
            bg="white",
            anchor=tk.W,
            padx=20,
            font=("Arial", 9)
        )
        self.status_label.pack(fill=tk.X, pady=2)
        
        # 图片显示区域（带滚动条）
        img_frame = tk.Frame(self.root, bg="white")
        img_frame.pack(padx=10, pady=10, fill=tk.BOTH, expand=True)
        
        # 滚动条
        scrollbar_x = tk.Scrollbar(img_frame, orient=tk.HORIZONTAL)
        scrollbar_y = tk.Scrollbar(img_frame, orient=tk.VERTICAL)
        
        self.image_canvas = tk.Canvas(
            img_frame, 
            bg="white",
            xscrollcommand=scrollbar_x.set,
            yscrollcommand=scrollbar_y.set
        )
        
        scrollbar_x.config(command=self.image_canvas.xview)
        scrollbar_y.config(command=self.image_canvas.yview)
        
        scrollbar_x.pack(side=tk.BOTTOM, fill=tk.X)
        scrollbar_y.pack(side=tk.RIGHT, fill=tk.Y)
        self.image_canvas.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        
        # 图片标签（放在画布上，支持滚动）
        self.image_label = tk.Label(self.image_canvas, bg="white")
        self.image_id = self.image_canvas.create_window((0, 0), window=self.image_label, anchor=tk.NW)
        
        # 绑定滚动事件
        self.image_label.bind("<Configure>", self.on_image_configure)
        self.image_canvas.bind("<Configure>", self.on_canvas_configure)
    
    def on_image_configure(self, event):
        """更新画布滚动范围"""
        self.image_canvas.configure(scrollregion=self.image_canvas.bbox("all"))
    
    def on_canvas_configure(self, event):
        """画布大小改变时，调整图片显示窗口宽度"""
        canvas_width = event.width
        self.image_canvas.itemconfig(self.image_id, width=canvas_width)
    
    def on_method_change(self, event):
        """切换插值方法"""
        self.current_interpolation = self.method_var.get()
    
    def update_scale_x(self, value):
        """横向缩放滑块回调"""
        self.scale_x = int(value)
        self.scale_x_label.config(text=f"横向缩放: {self.scale_x}%")
    
    def update_scale_y(self, value):
        """纵向缩放滑块回调"""
        self.scale_y = int(value)
        self.scale_y_label.config(text=f"纵向缩放: {self.scale_y}%")
    
    def update_transparency(self, value):
        """透明度滑块回调"""
        self.transparency = int(value)
        status_text = "正常" if value == "0" else "完全透明" if value == "100" else "半透明"
        self.transparency_label.config(text=f"透明度: {value}%（{status_text}）")
    
    def process_frame(self, frame):
        """处理帧（缩放+透明度）"""
        if frame is None:
            return None
            
        # 1. 先进行缩放
        current_width = int(frame.shape[1] * self.scale_x / 100)
        current_height = int(frame.shape[0] * self.scale_y / 100)
        new_size = (current_width, current_height)
        
        # 获取当前选择的插值方法并执行缩放
        interpolation = self.interpolation_methods[self.current_interpolation]
        scaled_frame = cv2.resize(frame, new_size, interpolation=interpolation)
        
        # 2. 然后应用透明度效果
        alpha = 1.0 - (self.transparency / 100.0)
        background = np.ones_like(scaled_frame) * 255  # 白色背景
        processed_frame = cv2.addWeighted(scaled_frame, alpha, background, 1 - alpha, 0)
        
        return processed_frame
    
    def update_frame(self):
        """更新显示帧"""
        if self.current_frame is not None and self.is_running:
            # 处理当前帧
            self.processed_frame = self.process_frame(self.current_frame)
            
            # 转换颜色通道并显示
            rgb_img = cv2.cvtColor(self.processed_frame, cv2.COLOR_BGR2RGB)
            pil_img = Image.fromarray(rgb_img)
            
            # 转换为Tkinter格式
            tk_img = ImageTk.PhotoImage(image=pil_img)
            self.image_label.config(image=tk_img)
            self.image_label.image = tk_img
            
            # 更新画布滚动区域
            self.image_label.update_idletasks()
            self.image_canvas.configure(scrollregion=self.image_canvas.bbox("all"))
        
        # 继续更新
        if self.is_running:
            self.root.after(30, self.update_frame)  # 约30FPS
    
    def capture_frames(self):
        """捕获摄像头帧的线程函数"""
        while self.is_running:
            ret, frame = self.cap.read()
            if ret:
                self.current_frame = frame
            time.sleep(0.03)  # 约30FPS
    
    def start_camera(self):
        """启动摄像头"""
        self.is_running = True
        self.camera_button.config(text="停止摄像头", bg="#f44336")
        
        # 启动捕获线程
        self.capture_thread = threading.Thread(target=self.capture_frames)
        self.capture_thread.daemon = True
        self.capture_thread.start()
        
        # 开始更新显示
        self.update_frame()
    
    def stop_camera(self):
        """停止摄像头"""
        self.is_running = False
        self.camera_button.config(text="启动摄像头", bg="#4CAF50")
    
    def toggle_camera(self):
        """切换摄像头状态"""
        if self.is_running:
            self.stop_camera()
        else:
            self.start_camera()
    
    def save_image(self):
        """保存当前处理后的图像"""
        if self.processed_frame is None:
            messagebox.showerror("错误", "没有可保存的图像")
            return
        
        # 弹出文件保存对话框
        file_path = filedialog.asksaveasfilename(
            defaultextension=".png",
            filetypes=[
                ("PNG 图像", "*.png"),
                ("JPEG 图像", "*.jpg"),
                ("所有文件", "*.*")
            ],
            title="保存当前帧"
        )
        
        if not file_path:
            return  # 用户取消了保存
        
        try:
            # 保存图片
            success = cv2.imwrite(file_path, self.processed_frame)
            if success:
                messagebox.showinfo("成功", f"图片已保存到: {file_path}")
            else:
                messagebox.showerror("错误", "保存图片失败")
        except Exception as e:
            messagebox.showerror("错误", f"保存图片时发生错误: {str(e)}")
    
    def __del__(self):
        """清理资源"""
        if hasattr(self, 'cap'):
            self.cap.release()

if __name__ == "__main__":
    try:
        root = tk.Tk()
        app = CameraProcessingApp(root)
        
        # 设置窗口关闭事件
        def on_closing():
            app.is_running = False
            if hasattr(app, 'cap'):
                app.cap.release()
            root.destroy()
        
        root.protocol("WM_DELETE_WINDOW", on_closing)
        root.mainloop()
    except Exception as e:
        print(f"程序错误: {e}")
        messagebox.showerror("错误", str(e))