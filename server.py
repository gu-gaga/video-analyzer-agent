#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
AI视频分析系统 - Python Web服务器
使用Flask提供Web界面，调用仓颉程序处理核心逻辑
"""

import os
import json
import tempfile
import subprocess
from flask import Flask, request, jsonify

# 设置DLL搜索路径 - 所有DLL都在lib目录中
lib_path = os.path.join(os.path.dirname(__file__), "lib")
if os.path.exists(lib_path):
    os.environ['PATH'] = lib_path + os.pathsep + os.environ.get('PATH', '')

app = Flask(__name__)
app.config['MAX_CONTENT_LENGTH'] = 500 * 1024 * 1024  # 500MB
app.config['UPLOAD_FOLDER'] = tempfile.gettempdir()

# 仓颉程序路径
AGENT_PATH = os.path.join(os.path.dirname(__file__), 'agent.exe')
if not os.path.exists(AGENT_PATH):
    AGENT_PATH = os.path.join(os.path.dirname(__file__), 'agent')

# 全局状态
current_video_id = None

# HTML模板（内嵌）
HTML_TEMPLATE = """<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>🚁 AI视频分析系统</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            display: flex;
            justify-content: center;
            align-items: center;
            padding: 20px;
        }
        .container {
            background: white;
            border-radius: 20px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.3);
            max-width: 800px;
            width: 100%;
            padding: 40px;
        }
        h1 {
            text-align: center;
            color: #667eea;
            margin-bottom: 10px;
            font-size: 2em;
        }
        .subtitle {
            text-align: center;
            color: #666;
            margin-bottom: 30px;
            font-size: 0.9em;
        }
        .upload-section {
            border: 2px dashed #667eea;
            border-radius: 10px;
            padding: 30px;
            text-align: center;
            margin-bottom: 30px;
            transition: all 0.3s;
        }
        .upload-section:hover {
            border-color: #764ba2;
            background: #f8f9ff;
        }
        input[type="file"] { display: none; }
        .upload-btn {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 12px 30px;
            border: none;
            border-radius: 25px;
            cursor: pointer;
            font-size: 16px;
            transition: transform 0.2s;
        }
        .upload-btn:hover { transform: scale(1.05); }
        .chat-section { margin-top: 30px; }
        .chat-box {
            border: 1px solid #ddd;
            border-radius: 10px;
            height: 400px;
            overflow-y: auto;
            padding: 20px;
            margin-bottom: 20px;
            background: #f8f9ff;
        }
        .message {
            margin-bottom: 15px;
            padding: 10px 15px;
            border-radius: 10px;
            max-width: 80%;
            word-wrap: break-word;
        }
        .user-message {
            background: #667eea;
            color: white;
            margin-left: auto;
            text-align: right;
        }
        .assistant-message {
            background: white;
            border: 1px solid #ddd;
        }
        .system-message {
            background: #ffeaa7;
            border: 1px solid #fdcb6e;
            text-align: center;
            margin: 10px auto;
            max-width: 100%;
        }
        .input-group {
            display: flex;
            gap: 10px;
        }
        input[type="text"] {
            flex: 1;
            padding: 12px;
            border: 1px solid #ddd;
            border-radius: 25px;
            font-size: 14px;
        }
        .send-btn, .search-btn {
            background: #667eea;
            color: white;
            padding: 12px 30px;
            border: none;
            border-radius: 25px;
            cursor: pointer;
            transition: background 0.3s;
            font-size: 14px;
        }
        .send-btn:hover, .search-btn:hover { background: #764ba2; }
        .search-btn { background: #28a745; }
        .search-btn:hover { background: #218838; }
        .status {
            text-align: center;
            margin: 10px 0;
            color: #666;
            min-height: 20px;
        }
        .loading { color: #667eea; font-weight: bold; }
        .success { color: #28a745; }
        .error { color: #dc3545; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚁 AI视频分析系统</h1>
        <div class="subtitle">Powered by Gemini 1.5 Flash & DuckDuckGo | 仓颉语言实现</div>

        <div class="upload-section">
            <p style="margin-bottom: 20px; color: #666;">上传视频文件进行AI分析</p>
            <input type="file" id="videoInput" accept="video/*">
            <button class="upload-btn" onclick="document.getElementById('videoInput').click()">
                📁 选择视频文件
            </button>
            <div class="status" id="uploadStatus"></div>
        </div>

        <div class="chat-section">
            <div class="chat-box" id="chatBox">
                <div class="message system-message">
                    👋 欢迎使用AI视频分析系统！
                </div>
            </div>
            <div class="input-group">
                <input type="text" id="messageInput" placeholder="输入您的问题..." onkeypress="handleKeyPress(event)">
                <button class="search-btn" onclick="performSearch()">🔍 搜索</button>
                <button class="send-btn" onclick="sendMessage()">发送</button>
            </div>
        </div>
    </div>

    <script>
        let videoFileId = null;

        document.getElementById('videoInput').addEventListener('change', async (e) => {
            const file = e.target.files[0];
            if (!file) return;

            const status = document.getElementById('uploadStatus');
            status.className = 'status loading';
            status.textContent = '⏳ 正在上传视频...';

            const formData = new FormData();
            formData.append('video', file);

            try {
                const response = await fetch('/api/upload-video', {
                    method: 'POST',
                    body: formData
                });

                const result = await response.json();

                if (result.success) {
                    videoFileId = result.file_id;
                    status.className = 'status success';
                    status.textContent = '✅ 视频上传成功！';
                    addMessage('system', '视频已上传并处理完成，您可以开始提问了。');
                } else {
                    status.className = 'status error';
                    status.textContent = '❌ ' + (result.error || '上传失败');
                }
            } catch (error) {
                status.className = 'status error';
                status.textContent = '❌ 上传出错: ' + error.message;
            }
        });

        async function sendMessage() {
            const input = document.getElementById('messageInput');
            const message = input.value.trim();

            if (!message) return;

            addMessage('user', message);
            input.value = '';

            const loadingId = addMessage('assistant', '🤔 思考中...');

            try {
                const response = await fetch('/api/chat', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ message })
                });

                const result = await response.json();

                removeMessage(loadingId);

                if (result.success) {
                    addMessage('assistant', result.message);
                } else {
                    addMessage('assistant', '❌ ' + (result.error || '处理失败'));
                }
            } catch (error) {
                removeMessage(loadingId);
                addMessage('assistant', '❌ 请求出错: ' + error.message);
            }
        }

        async function performSearch() {
            const input = document.getElementById('messageInput');
            const query = input.value.trim();

            if (!query) {
                alert('请输入搜索关键词');
                return;
            }

            addMessage('user', '🔍 搜索: ' + query);
            input.value = '';

            const loadingId = addMessage('assistant', '🔍 搜索中...');

            try {
                const response = await fetch('/api/search', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ message: query })
                });

                const result = await response.json();

                removeMessage(loadingId);

                if (result.success) {
                    addMessage('assistant', result.message);
                } else {
                    addMessage('assistant', '❌ ' + (result.error || '搜索失败'));
                }
            } catch (error) {
                removeMessage(loadingId);
                addMessage('assistant', '❌ 搜索出错: ' + error.message);
            }
        }

        function addMessage(role, content) {
            const chatBox = document.getElementById('chatBox');
            const messageDiv = document.createElement('div');
            const messageId = 'msg-' + Date.now();
            messageDiv.id = messageId;
            messageDiv.className = 'message ' + (role === 'user' ? 'user-message' :
                                                 role === 'system' ? 'system-message' :
                                                 'assistant-message');
            messageDiv.textContent = content;
            chatBox.appendChild(messageDiv);
            chatBox.scrollTop = chatBox.scrollHeight;
            return messageId;
        }

        function removeMessage(messageId) {
            const msg = document.getElementById(messageId);
            if (msg) msg.remove();
        }

        function handleKeyPress(event) {
            if (event.key === 'Enter') {
                sendMessage();
            }
        }
    </script>
</body>
</html>
"""


def call_agent(command, *args):
    """调用仓颉程序"""
    try:
        cmd = [AGENT_PATH, command] + list(args)
        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=300,
            encoding='utf-8'
        )

        if result.returncode != 0:
            return {"success": False, "error": result.stderr or "执行失败"}

        output = result.stdout.strip()
        return json.loads(output)
    except subprocess.TimeoutExpired:
        return {"success": False, "error": "处理超时"}
    except json.JSONDecodeError as e:
        return {"success": False, "error": f"JSON解析失败: {str(e)}"}
    except Exception as e:
        return {"success": False, "error": str(e)}


@app.route('/')
def index():
    """主页"""
    return HTML_TEMPLATE


@app.route('/api/upload-video', methods=['POST'])
def upload_video():
    """处理视频上传"""
    global current_video_id

    try:
        if 'video' not in request.files:
            return jsonify({"success": False, "error": "没有上传文件"}), 400

        video = request.files['video']
        if video.filename == '':
            return jsonify({"success": False, "error": "文件名为空"}), 400

        # 保存临时文件
        temp_path = os.path.join(app.config['UPLOAD_FOLDER'], f"video_{os.getpid()}_{video.filename}")
        video.save(temp_path)

        # 调用仓颉程序上传
        result = call_agent('upload', temp_path)

        # 删除临时文件
        try:
            os.remove(temp_path)
        except:
            pass

        if result.get('success'):
            current_video_id = result.get('file_id')
            return jsonify(result)
        else:
            return jsonify(result), 500

    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


@app.route('/api/chat', methods=['POST'])
def chat():
    """处理聊天请求"""
    try:
        data = request.json
        message = data.get('message', '').strip()

        if not message:
            return jsonify({"success": False, "error": "消息不能为空"}), 400

        # 调用仓颉程序
        result = call_agent('chat', message, current_video_id)

        return jsonify(result)

    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


@app.route('/api/search', methods=['POST'])
def search():
    """处理搜索请求"""
    try:
        data = request.json
        query = data.get('message', '').strip()

        if not query:
            return jsonify({"success": False, "error": "搜索关键词不能为空"}), 400

        # 调用仓颉程序
        result = call_agent('search', query)

        return jsonify(result)

    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


if __name__ == '__main__':
    # 设置标准输出编码为UTF-8，解决Windows下emoji和中文显示问题
    import sys
    if sys.platform == 'win32' or 'win64':
        import io
        sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
        sys.stderr = io.TextIOWrapper(sys.stderr.buffer, encoding='utf-8')

    print("=" * 60)
    print("🚁 AI视频分析系统启动中...")
    print("=" * 60)
    print(f"📍 访问地址: http://localhost:5000")
    print(f"🔧 仓颉程序: {AGENT_PATH}")
    print("=" * 60)
    print()

    # 检查仓颉程序是否存在
    if not os.path.exists(AGENT_PATH):
        print("⚠️  警告: 未找到仓颉程序，请先编译:")
        print("   cjpm build")
        print("   copy target\\release\\bin\\main.exe agent.exe")
        print()

    # 生产环境使用 0.0.0.0，开发环境使用 127.0.0.1
    host = os.environ.get('HOST', '0.0.0.0')
    port = int(os.environ.get('PORT', 5000))

    app.run(host=host, port=port, debug=True)
