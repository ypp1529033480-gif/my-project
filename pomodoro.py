"""
番茄钟 - Pomodoro Timer
简单实用的番茄钟工具
"""

import tkinter as tk
from tkinter import messagebox
import threading
import time

class PomodoroApp:
    def __init__(self, root):
        self.root = root
        self.root.title("番茄钟")
        self.root.geometry("400x350")
        self.root.resizable(True, True)  # 允许调整大小

        # 状态变量
        self.mode = "work"  # work 或 break
        self.time_left = 25 * 60  # 默认25分钟
        self.is_running = False
        self.timer_thread = None

        # 设置窗口图标和颜色
        self.setup_ui()

    def setup_ui(self):
        # 标题
        title_frame = tk.Frame(self.root)
        title_frame.pack(pady=20)

        title_label = tk.Label(
            title_frame,
            text="🍅 番茄钟",
            font=("Microsoft YaHei UI", 24, "bold"),
            fg="#E74C3C"
        )
        title_label.pack()

        subtitle_label = tk.Label(
            title_frame,
            text="专注高效，事半功倍",
            font=("Microsoft YaHei UI", 12),
            fg="#7F8C8D"
        )
        subtitle_label.pack()

        # 时间显示区域
        time_frame = tk.Frame(self.root)
        time_frame.pack(pady=20)

        self.time_label = tk.Label(
            time_frame,
            text="25:00",
            font=("Consolas", 48, "bold"),
            fg="#2C3E50",
            bg="#ECF0F1"
        )
        self.time_label.pack()

        # 模式标签
        self.mode_label = tk.Label(
            self.root,
            text="工作中...",
            font=("Microsoft YaHei UI", 14, "bold"),
            fg="#27AE60"
        )
        self.mode_label.pack(pady=5)

        # 进度条背景
        self.progress_bg = tk.Canvas(
            self.root,
            height=8,
            width=320,
            bg="#BDC3C7",
            state="disabled"
        )
        self.progress_bg.pack(pady=10)

        # 进度条
        self.progress = tk.Canvas(
            self.root,
            height=8,
            width=0,
            bg="#27AE60",
            state="disabled"
        )
        self.progress.pack()

        # 按钮区域
        btn_frame = tk.Frame(self.root)
        btn_frame.pack(pady=30)

        self.start_btn = tk.Button(
            btn_frame,
            text="开始",
            font=("Microsoft YaHei UI", 14, "bold"),
            bg="#27AE60",
            fg="white",
            width=10,
            height=2,
            command=self.toggle_timer
        )
        self.start_btn.pack(side=tk.LEFT, padx=10)

        self.reset_btn = tk.Button(
            btn_frame,
            text="重置",
            font=("Microsoft YaHei UI", 14, "bold"),
            bg="#95A5A6",
            fg="white",
            width=10,
            height=2,
            command=self.reset_timer
        )
        self.reset_btn.pack(side=tk.LEFT, padx=10)

        # 统计信息
        stats_frame = tk.Frame(self.root)
        stats_frame.pack(pady=10)

        self.stats_label = tk.Label(
            stats_frame,
            text="已完成番茄数: 0",
            font=("Microsoft YaHei UI", 11),
            fg="#7F8C8D"
        )
        self.stats_label.pack()

        # 模式切换按钮
        mode_frame = tk.Frame(self.root)
        mode_frame.pack(pady=10)

        self.switch_btn = tk.Button(
            mode_frame,
            text="切换到休息",
            font=("Microsoft YaHei UI", 11),
            bg="#3498DB",
            fg="white",
            command=self.switch_mode,
            cursor="hand2"
        )
        self.switch_btn.pack()

    def update_display(self):
        """更新时间显示"""
        minutes = self.time_left // 60
        seconds = self.time_left % 60
        self.time_label.config(text=f"{minutes:02d}:{seconds:02d}")

        # 更新进度条
        total_seconds = 25 * 60
        progress_width = int((self.time_left / total_seconds) * 320)
        self.progress.config(width=progress_width)

    def start_timer(self):
        """启动计时器"""
        if self.is_running:
            return

        self.is_running = True
        self.update_display()

        def timer_loop():
            while self.is_running and self.time_left > 0:
                self.time_left -= 1
                # 使用 after() 更新UI（Tkinter要求）
                self.root.after(0, self.update_display)
                time.sleep(1)

            if self.time_left <= 0:
                self.on_timer_complete()

        self.timer_thread = threading.Thread(target=timer_loop, daemon=True)
        self.timer_thread.start()

    def pause_timer(self):
        """暂停计时器"""
        self.is_running = False

    def toggle_timer(self):
        """切换开始/暂停"""
        if self.is_running:
            self.pause_timer()
            self.start_btn.config(text="继续", bg="#F39C12")
        else:
            self.start_timer()
            self.start_btn.config(text="暂停", bg="#E74C3C")

    def reset_timer(self):
        """重置计时器"""
        self.pause_timer()
        self.time_left = 25 * 60
        self.update_display()
        self.start_btn.config(text="开始", bg="#27AE60")

    def switch_mode(self):
        """切换工作/休息模式"""
        if self.mode == "work":
            self.time_left = 5 * 60  # 休息5分钟
            self.mode = "break"
            self.mode_label.config(text="休息中...", fg="#E74C3C")
            self.switch_btn.config(text="切换到工作", bg="#E74C3C")
        else:
            self.time_left = 25 * 60  # 工作25分钟
            self.mode = "work"
            self.mode_label.config(text="工作中...", fg="#27AE60")
            self.switch_btn.config(text="切换到休息", bg="#3498DB")

        self.update_display()

    def on_timer_complete(self):
        """计时完成回调"""
        self.pause_timer()
        self.start_btn.config(text="开始", bg="#27AE60")
        messagebox.showinfo(
            "⏰ 时间到！",
            "休息一下吧，喝杯水或者看看远方~"
        )

    def run(self):
        """运行主循环"""
        self.root.mainloop()


if __name__ == "__main__":
    root = tk.Tk()
    app = PomodoroApp(root)
    app.run()
